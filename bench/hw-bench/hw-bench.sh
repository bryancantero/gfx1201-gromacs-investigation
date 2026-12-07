#!/usr/bin/env bash
# =============================================================================
#  hw-bench.sh — "huella" del hardware de la GPU, sin GROMACS
#  Objetivo: documentar el issue de la 9070 XT (gfx1201) con pruebas genéricas
#  que cualquiera de AMD/TheRock pueda reproducir.
#
#  Qué corre (en cada nivel de rendimiento: auto y profile_peak):
#    clpeak        picos FP32/FP16/INT, ancho de banda, PCIe, latencia de kernel
#    BabelStream   ancho de banda real de VRAM (HIP)
#    mixbench      roofline (HIP): de limitado por memoria a limitado por cómputo
#    clamchowder   latencia por nivel de caché, ancho de banda, ATÓMICAS globales
#                  y locales (int add y cmpxchg), escalado por CU, enlace PCIe
#  Además guarda: firmware, kernel, ROCm, relojes y telemetría durante cada prueba.
#
#  amdgpu_top (opcional): cd ~/Downloads/amdgpu_top-main && cargo install --locked --path .
#  Corre igual en las dos tarjetas: detecta la GPU y guarda en results_<gpu>_<fecha>/
#  Uso (dentro de tmux, una vez que terminen run_gromacs_bench.sh y despues.sh):
#    sudo apt install -y libdrm-dev cargo git cmake ninja-build clinfo opencl-headers ocl-icd-opencl-dev
#    tmux new -s hw
#    cd ~/Documents/"AMD GPUs"/gromacs-bench/hw-bench && ./hw-bench.sh
#  Variables: LEVELS="auto profile_peak"   SRC=~/Downloads/hw-bench-src
# =============================================================================
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="${SRC:-$HOME/Downloads/hw-bench-src}"
LEVELS="${LEVELS:-auto profile_peak}"
ROCM="${ROCM:-/opt/rocm}"
STAMP=$(date +%Y%m%d_%H%M)

log()  { printf '\033[1;36m[%s]\033[0m %s\n' "$(date +%H:%M:%S)" "$*"; }
warn() { printf '\033[1;33m[AVISO]\033[0m %s\n' "$*"; }

# ---------------------------------------------------------------- 0) esperar a la GPU libre
for p in "run_gromacs_bench.sh run" "despues.sh"; do
  if pgrep -f "$p" >/dev/null; then
    log "Esperando a que termine '$p' (la GPU tiene que estar libre)..."
    while pgrep -f "$p" >/dev/null; do sleep 30; done
  fi
done

# ---------------------------------------------------------------- entorno ROCm/OpenCL
[[ -f $HOME/openmm/env.sh ]] && { set +u; source "$HOME/openmm/env.sh"; set -u; }
export PATH="$ROCM/bin:$HOME/.cargo/bin:$PATH"
AGT=$(command -v amdgpu_top || true)   # opcional, pero muy útil (GRBM/GRBM2, gpu_metrics, fdinfo)
export LD_LIBRARY_PATH="$ROCM/lib:$ROCM/core-10.2/lib:${LD_LIBRARY_PATH:-}"

# ---------------------------------------------------------------- localizar la GPU en sysfs
CARD=""
for c in /sys/class/drm/card[0-9]*; do
  [[ -f $c/device/vendor && $(cat "$c/device/vendor") == 0x1002 && -f $c/device/pp_dpm_sclk ]] && { CARD=$c/device; break; }
done
[[ -n $CARD ]] || { echo "No encuentro una GPU AMD en /sys/class/drm"; exit 1; }
HWMON=$(ls -d "$CARD"/hwmon/hwmon* 2>/dev/null | head -1)
GFX=$("$ROCM/bin/rocminfo" 2>/dev/null | awk '/Name: *gfx1/ {print $2; exit}') || true
GFX=${GFX:-gfxunknown}
case $GFX in gfx1201|gfx1200) GPU=9070XT ;; gfx1101) GPU=7800XT ;; *) GPU=$GFX ;; esac
OUT="$HERE/results_${GPU}_${STAMP}"; mkdir -p "$OUT"
log "GPU: $GPU ($GFX) | sysfs: $CARD | resultados: $OUT"

# ---------------------------------------------------------------- 1) metadatos
log "1) Metadatos del sistema"
{
  echo "fecha: $(date -Is)"; echo "kernel: $(uname -r)"
  echo "gpu: $GPU $GFX  pci: $(basename "$(readlink -f "$CARD")")  device_id: $(cat "$CARD/device")"
  echo "vbios: $(cat "$CARD/vbios_version" 2>/dev/null)"
  echo "rocm: $(cat "$ROCM/.info/version" 2>/dev/null)"
  echo "hipcc: $("$ROCM/bin/hipcc" --version 2>/dev/null | grep -m1 -i 'HIP version')"
  echo "pcie: $(cat "$CARD/current_link_speed" 2>/dev/null) x$(cat "$CARD/current_link_width" 2>/dev/null)  (max $(cat "$CARD/max_link_speed" 2>/dev/null) x$(cat "$CARD/max_link_width" 2>/dev/null))"
  echo "vram_total: $(( $(cat "$CARD/mem_info_vram_total") / 1048576 )) MiB"
  echo; echo "--- pp_dpm_sclk"; cat "$CARD/pp_dpm_sclk"
  echo "--- pp_dpm_mclk"; cat "$CARD/pp_dpm_mclk"
  echo "--- power cap: $(( $(cat "$HWMON/power1_cap" 2>/dev/null || echo 0) / 1000000 )) W"
} > "$OUT/meta.txt"
amd-smi static  > "$OUT/amd-smi_static.txt"  2>&1 || rocm-smi --showallinfo > "$OUT/rocm-smi.txt" 2>&1
amd-smi firmware > "$OUT/amd-smi_firmware.txt" 2>&1 || true
clinfo > "$OUT/clinfo.txt" 2>&1 || true
"$ROCM/bin/rocminfo" > "$OUT/rocminfo.txt" 2>&1 || true
if [[ -n $AGT ]]; then
  "$AGT" -d -J      > "$OUT/amdgpu_top_dump.json"   2>&1 || true
  "$AGT" -d         > "$OUT/amdgpu_top_dump.txt"    2>&1 || true
  "$AGT" -gm        > "$OUT/amdgpu_top_gpu_metrics.txt" 2>&1 || true
  "$AGT" --pp-table > "$OUT/amdgpu_top_pp_table.txt" 2>&1 || true   # puede no soportar Navi4x
  "$AGT" --drm-info > "$OUT/amdgpu_top_drm_info.txt" 2>&1 || true
else
  warn "amdgpu_top no está instalado: sigo sin sus contadores GRBM/GRBM2"
fi
DRI=$(basename "$(readlink -f "$CARD")")
log "   (sudo) leyendo firmware de debugfs y preparando el control de relojes"
sudo -v || { echo "Necesito sudo para debugfs y profile_peak"; exit 1; }
( while :; do sudo -n true 2>/dev/null; sleep 50; done ) & SUDO_KEEP=$!   # que no vuelva a pedir clave
for d in /sys/kernel/debug/dri/*; do
  if sudo grep -qs "$DRI" "$d/name"; then
    sudo cat "$d/amdgpu_firmware_info" > "$OUT/debugfs_firmware_info.txt" 2>/dev/null
    break
  fi
done
cat "$OUT/meta.txt"

# ---------------------------------------------------------------- 2) bajar y compilar
log "2) Descargando y compilando benchmarks en $SRC"
mkdir -p "$SRC"; BUILDLOG="$OUT/build.log"; : > "$BUILDLOG"
clone() { [[ -d $SRC/$2 ]] || git clone --depth 1 --recursive "https://github.com/$1.git" "$SRC/$2" >>"$BUILDLOG" 2>&1; }
clone krrishnarraj/clpeak        clpeak
clone UoB-HPC/BabelStream        BabelStream
clone ekondis/mixbench           mixbench
clone clamchowder/Microbenchmarks Microbenchmarks

CLPEAK="$SRC/clpeak/build/clpeak"
if [[ ! -x $CLPEAK ]]; then
  cmake -S "$SRC/clpeak" -B "$SRC/clpeak/build" -G Ninja -DCMAKE_BUILD_TYPE=Release \
    -DCLPEAK_ENABLE_GUI=OFF -DCLPEAK_ENABLE_CUDA=OFF -DCLPEAK_ENABLE_METAL=OFF -DCLPEAK_ENABLE_ONEAPI=OFF \
    -DCLPEAK_ENABLE_ONNX=OFF -DCLPEAK_ENABLE_COREML=OFF -DCLPEAK_ENABLE_LITERT=OFF -DCLPEAK_ENABLE_WEBGPU=OFF \
    -DCMAKE_PREFIX_PATH="$ROCM" -DCMAKE_HIP_ARCHITECTURES="$GFX" >>"$BUILDLOG" 2>&1 \
  && cmake --build "$SRC/clpeak/build" -j >>"$BUILDLOG" 2>&1
fi
BABEL="$SRC/BabelStream/build/hip-stream"
if [[ ! -x $BABEL ]]; then
  rm -rf "$SRC/BabelStream/build"
  cmake -S "$SRC/BabelStream" -B "$SRC/BabelStream/build" -DMODEL=hip \
    -DCMAKE_CXX_COMPILER="$ROCM/bin/hipcc" -DCXX_EXTRA_FLAGS="--offload-arch=$GFX" >>"$BUILDLOG" 2>&1 \
  && cmake --build "$SRC/BabelStream/build" -j >>"$BUILDLOG" 2>&1
fi
MIX="$SRC/mixbench/mixbench-hip/build/mixbench-hip"
if [[ ! -x $MIX ]]; then
  rm -rf "$SRC/mixbench/mixbench-hip/build"
  cmake -S "$SRC/mixbench/mixbench-hip" -B "$SRC/mixbench/mixbench-hip/build" \
    -DCMAKE_HIP_COMPILER="$ROCM/bin/amdclang++" -DCMAKE_PREFIX_PATH="$ROCM" -Dhip_DIR="$ROCM/lib/cmake/hip" \
    -DCMAKE_HIP_ARCHITECTURES="$GFX" >>"$BUILDLOG" 2>&1 \
  && cmake --build "$SRC/mixbench/mixbench-hip/build" -j >>"$BUILDLOG" 2>&1
fi
CC_DIR="$SRC/Microbenchmarks/GpuMemLatency"
CCB="$CC_DIR/GpuMemLatency_amd64"
# GCC 15 trata los punteros incompatibles como error: se baja a aviso
[[ -x $CCB ]] || make -C "$CC_DIR" amd64 CC=gcc \
  CFLAGS="-O3 -I ../Common -Wno-error=incompatible-pointer-types -Wno-incompatible-pointer-types" >>"$BUILDLOG" 2>&1

# clamchowder abre los .cl desde la carpeta actual: juntar los de kernels/ con los de la raíz
[[ -d $CC_DIR/kernels ]] && cp -n "$CC_DIR"/kernels/*.cl "$CC_DIR"/ 2>/dev/null
for b in "$CLPEAK" "$BABEL" "$MIX" "$CCB"; do
  if [[ -x $b ]]; then log "   OK  $(basename "$b")"; else warn "no compiló $(basename "$b") (ver $BUILDLOG)"; fi
done

# ---------------------------------------------------------------- telemetría y relojes
tele_start() {  # $1 = archivo csv
  ( echo "t_s,sclk_mhz,mclk_mhz,power_w,busy_pct,edge_c"
    t0=$(date +%s.%N)
    while :; do
      t=$(awk -v a="$(date +%s.%N)" -v b="$t0" 'BEGIN{printf "%.1f", a-b}')
      s=$(( $(cat "$HWMON/freq1_input" 2>/dev/null || echo 0) / 1000000 ))
      m=$(( $(cat "$HWMON/freq2_input" 2>/dev/null || echo 0) / 1000000 ))
      p=$(( $(cat "$HWMON/power1_average" 2>/dev/null || cat "$HWMON/power1_input" 2>/dev/null || echo 0) / 1000000 ))
      u=$(cat "$CARD/gpu_busy_percent" 2>/dev/null || echo 0)
      e=$(( $(cat "$HWMON/temp1_input" 2>/dev/null || echo 0) / 1000 ))
      echo "$t,$s,$m,$p,$u,$e"; sleep 0.5
    done ) > "$1" & TELE_PID=$!
  AGT_PID=""
  if [[ -n $AGT ]]; then "$AGT" -J -s 250 > "${1%.tele.csv}.amdgpu_top.jsonl" 2>/dev/null & AGT_PID=$!; fi
}
tele_stop() {
  kill "$TELE_PID" 2>/dev/null; wait "$TELE_PID" 2>/dev/null
  [[ -n ${AGT_PID:-} ]] && { kill "$AGT_PID" 2>/dev/null; wait "$AGT_PID" 2>/dev/null; }
}
tele_sum() { awk -F, 'NR>1 && $5>50 {n++; s+=$2; p+=$4; if($2>ms)ms=$2} END{if(n) printf "sclk media %d MHz (máx %d), potencia media %d W", s/n, ms, p/n; else print "sin carga registrada"}' "$1"; }

TELE_PID=""
LEVEL_ORIG=$(cat "$CARD/power_dpm_force_performance_level")
set_level() { echo "$1" | sudo tee "$CARD/power_dpm_force_performance_level" >/dev/null; sleep 2; }
trap 'tele_stop 2>/dev/null; set_level "$LEVEL_ORIG"; kill $SUDO_KEEP 2>/dev/null; log "Nivel de rendimiento restaurado a $LEVEL_ORIG"' EXIT

# ONLY="clpeak babel mix cc launch atomic" corre solo esas pruebas (por defecto, todas)
want() { if [[ -z ${ONLY:-} ]]; then [[ $1 != irate ]]; else [[ " $ONLY " == *" $1 "* ]]; fi; }

# corre un test con telemetría: run <nivel> <nombre> <comando...>
run() {
  local lvl=$1 name=$2; shift 2
  local base="$OUT/$lvl/$name"
  log "   [$lvl] $name"
  tele_start "$base.tele.csv"
  ( "$@" ) > "$base.txt" 2>&1; local rc=$?
  tele_stop
  [[ $rc != 0 ]] && warn "$name terminó con rc=$rc (ver $base.txt)"
  echo "$lvl $name rc=$rc | $(tele_sum "$base.tele.csv")" >> "$OUT/resumen.txt"
  sleep 3
}

# ---------------------------------------------------------------- 3) pruebas
for lvl in $LEVELS; do
  mkdir -p "$OUT/$lvl"
  set_level "$lvl"
  log "3) Nivel '$lvl' — sclk actual: $(grep '\*' "$CARD/pp_dpm_sclk" | tr -s ' ')"
  grep '\*' "$CARD/pp_dpm_sclk" > "$OUT/$lvl/sclk_estado.txt"

  want clpeak && [[ -x $CLPEAK ]] && run "$lvl" clpeak "$CLPEAK" -o "$OUT/$lvl/clpeak.json"
  if want babel && [[ -x $BABEL ]]; then
    run "$lvl" babelstream_fp32 "$BABEL" --float -s $((1<<28)) -n 100
    run "$lvl" babelstream_fp64 "$BABEL" -s $((1<<27)) -n 100
  fi
  want mix && [[ -x $MIX ]] && run "$lvl" mixbench "$MIX"

  if want cc && [[ -x $CCB ]]; then
    cd "$CC_DIR"   # carga los .cl desde su carpeta
    P="-platform 0 -device 0"
    run "$lvl" cc_latencia_vector   "$CCB" $P -test vectorlatency
    run "$lvl" cc_latencia_escalar  "$CCB" $P -test scalarlatency
    run "$lvl" cc_latencia_local    "$CCB" $P -test locallatency
    run "$lvl" cc_bw_global         "$CCB" $P -test bw
    run "$lvl" cc_bw_local          "$CCB" $P -test localbw
    run "$lvl" cc_bw_escalado_cu    "$CCB" $P -test scaling
    run "$lvl" cc_atomic_add_global "$CCB" $P -test globalatomicadd
    run "$lvl" cc_atomic_cas_global "$CCB" $P -test globalatomiccmpxchg
    run "$lvl" cc_atomic_add_local  "$CCB" $P -test localatomicadd
    run "$lvl" cc_atomic_cas_local  "$CCB" $P -test localatomiccmpxchg
    run "$lvl" cc_enlace_pcie       "$CCB" $P -test link
    # OJO: instructionrate colgó la GPU (FP64 mad) el 2 de diciembre -> solo con ONLY="irate"
    want irate && run "$lvl" cc_tasa_instrucciones "$CCB" $P -test instructionrate
    cd "$HERE"
  fi

  # pruebas propias del issue (si existen), para tenerlas en el mismo paquete
  # (launch-bench: tabla HWQ default/1/2/4/8; atomic-bench: spread float nativo/CAS/int32/int64)
  want launch && [[ -f $HERE/../launch-bench/run.sh ]] && run "$lvl" launch_bench bash "$HERE/../launch-bench/run.sh"
  want atomic && [[ -f $HERE/../atomic-bench/run.sh ]] && run "$lvl" atomic_bench bash "$HERE/../atomic-bench/run.sh"
done

log "Listo. Resumen:"
cat "$OUT/resumen.txt"
log "Todo en $OUT"
