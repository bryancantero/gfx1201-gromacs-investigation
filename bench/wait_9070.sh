#!/usr/bin/env bash
# Prueba decisiva: atómica NATIVA en las 3 sumas de fuerza i, pero con una espera justo después.
#   Build nbiwait = stock + `s_wait_storecnt 0x0` tras las 3 atomicAdd de reduceForceIAtomics (solo gfx12).
#   Si deja de fallar: el problema es que el registro de datos de la atómica se reescribe (ds_swizzle)
#   antes de que la atómica lo lea/termine -> peligro WAR en gfx1201 sin protección del compilador.
# (~25 min: build ~5 min, ISA ~1 min, 16 corridas ~13 min)
# Uso: bash ~/Documents/gromacs-bench/wait_9070.sh
set -uo pipefail
B=$HOME/Documents/gromacs-bench
STOCK_SRC="$HOME/Downloads/gromacs-4947-hip-feature-enablement"
DST="$HOME/Downloads/gromacs-4947-nbiwait"; PREFIX="$HOME/gromacs-hip-nbiwait"
UTILS=src/gromacs/nbnxm/hip/nbnxm_hip_kernel_utils.h
OUT="$B/wait_9070_$(date +%Y%m%d_%H%M)"; mkdir -p "$OUT"
log()  { printf '\n\033[1;36m[%s] === %s ===\033[0m\n' "$(date +%H:%M:%S)" "$*" | tee -a "$OUT/resumen.txt"; }
nota() { echo "   $*" | tee -a "$OUT/resumen.txt"; }
GFX=$(/opt/rocm/bin/rocminfo 2>/dev/null | awk '/Name: *gfx1/ {print $2; exit}') || true
[[ $GFX == gfx1201 ]] || { echo "La GPU detectada es '$GFX', no gfx1201."; exit 1; }

log "1) Build nbiwait (atómica nativa + s_wait_storecnt después de las 3 sumas de fuerza i)"
if [[ -x $PREFIX/bin/gmx ]]; then nota "ya existe"; else
  if [[ ! -d $DST ]]; then
    mkdir -p "$DST" && tar -C "$STOCK_SRC" --exclude=./build -cf - . | tar -C "$DST" -xf -
    cd "$DST"
    awk '{print} /atomicAdd\(&\(result\[aidx\]\.z\), input\[2\]\);/ {
           print "#if defined(__gfx1200__) || defined(__gfx1201__)"
           print "        // gfx12: esperar a que las 3 atomicas terminen antes de reutilizar sus registros de datos"
           print "        asm volatile(\"s_wait_storecnt 0x0\" ::: \"memory\");"
           print "#endif" }' "$UTILS" >"$UTILS.tmp" && mv "$UTILS.tmp" "$UTILS"
    nota "Cambio aplicado:"; grep -n -A4 'atomicAdd(&(result\[aidx\].z)' "$UTILS" | sed 's/^/      /' | tee -a "$OUT/resumen.txt"
  fi
  mkdir -p "$DST/build" && cd "$DST/build"
  { cmake .. -G Ninja -DGMX_GPU=HIP -DGMX_HIP_TARGET_ARCH="gfx1201" -DGMX_ENABLE_AMD_RDNA_SUPPORT=ON \
      -DCMAKE_HIP_COMPILER=/opt/rocm/bin/amdclang++ -DCMAKE_PREFIX_PATH=/opt/rocm -Dhip_DIR=/opt/rocm/lib/cmake/hip \
      -DGMX_FFT_LIBRARY=fftw3 -DGMX_GPU_FFT_LIBRARY=VkFFT -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$PREFIX" \
      && ninja && ninja install; } >"$OUT/build.log" 2>&1
  [[ -x $PREFIX/bin/gmx ]] && nota "OK: $PREFIX" || { nota "FALLÓ el build"; tail -n 20 "$OUT/build.log" | sed 's/^/      /'; exit 1; }
fi

log "2) Comprobar en el ensamblador que la espera quedó tras las 3 atómicas"
BD="$DST/build"; o=$(cd "$BD" && ninja -t targets all 2>/dev/null | grep -oE '^[^:]*nbnxm_hip_kernel_body_f_noprune[^:]*\.o' | head -1)
if [[ -n $o ]]; then
  cmd=$(cd "$BD" && ninja -t commands "$o" | tail -n1 | sed -E 's/ --offload-arch=[^ ]+//g; s/ -c / /; s/ -o [^ ]+/ -o '"${OUT//\//\\/}"'\/f_noprune.s/; s/ -MD -MT [^ ]+ -MF [^ ]+//')
  ( cd "$BD" && eval "$cmd --offload-arch=gfx1201 --cuda-device-only -S" ) >"$OUT/isa.log" 2>&1
  if [[ -f $OUT/f_noprune.s ]]; then
    n3=$(grep -A1 'global_atomic_add_f32 .*offset:8' "$OUT/f_noprune.s" | grep -c 's_wait_storecnt 0x0')
    tot=$(grep -c 'global_atomic_add_f32 .*offset:8' "$OUT/f_noprune.s")
    nota "atómicas z (offset:8): $tot · seguidas de s_wait_storecnt 0x0: $n3"
    grep -m1 -B4 -A3 'global_atomic_add_f32 .*offset:8' "$OUT/f_noprune.s" | sed 's/^/      /' | tee -a "$OUT/resumen.txt"
    rm -f "$OUT/f_noprune.s"
  else nota "no se pudo generar el .s (ver isa.log)"; fi
fi

crash_runs() {  # crash_runs <etiqueta> <N> <GMXRC> ; PME_ARGS
  local tag=$1 n=$2 rc_file=$3
  (
    set +u; source "$rc_file"; set -u
    for i in $(seq "$n"); do
      wd="$OUT/crash_${tag}_r$i"; mkdir -p "$wd"
      ( cd "$wd" && env -u GPU_MAX_HW_QUEUES OMP_NUM_THREADS=8 gmx mdrun -s "$B/tprs/water_pme_0003.tpr" \
          -ntmpi 1 -ntomp 8 -pin on -nb gpu ${PME_ARGS:--pme gpu} -bonded auto -update cpu \
          -nsteps -1 -maxh 0.0125 -resethway -noconfout -cpt -1 -g md.log -e ener.edr ) >"$wd/stdout.txt" 2>&1
      rc=$?
      why=""; grep -q MEMORY_FAULT "$wd/stdout.txt" && why="memory fault"; grep -q "can not be settled" "$wd/stdout.txt" && why="SETTLE"
      ns=$(awk '/^Performance:/{print $2}' "$wd/md.log" 2>/dev/null | tail -n1)
      echo "   $tag r$i: rc=$rc ${ns:+$ns ns/día} $why" | tee -a "$OUT/resumen.txt"
      rm -f "$wd"/gpucore.* "$wd/ener.edr" "$wd"/*.pdb; sleep 2
    done
  )
  echo "   >>> $tag: fallas $(grep -c "^   $tag r.*rc=[1-9]" "$OUT/resumen.txt") de $n" | tee -a "$OUT/resumen.txt"
}
bash "$B/hw-bench/ventilador.sh" >"$OUT/ventilador.txt" 2>&1
log "3a) nbiwait con -pme cpu (stock 8/8 · cas-nbi 0/8)"
PME_ARGS="-pme cpu" crash_runs w_pmecpu 8 "$PREFIX/bin/GMXRC"
log "3b) nbiwait con PME en GPU (stock 1-7/8 · cas-nb 0/8)"
crash_runs w_pmegpu 8 "$PREFIX/bin/GMXRC"
log "Listo. Resumen en $OUT/resumen.txt"
