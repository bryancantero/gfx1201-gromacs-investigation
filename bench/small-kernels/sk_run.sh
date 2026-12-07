#!/usr/bin/env bash
# =============================================================================
#  sk_run.sh — estudio de kernels pequeños, colas y energía
#  Para cada estado de energía (auto, profile_peak, perfil COMPUTE) y cada variante
#  del runtime (GPU_MAX_HW_QUEUES default/1/2/4, HSA_ENABLE_INTERRUPT=0):
#     ./sk lat   -> tiempo por kernel (host) + huecos reales en la GPU, stream vs hipGraph
#  Y para cada estado de energía:
#     ./sk load  -> potencia, reloj y GFLOPS/W según cuántos bloques ocupan la GPU
#  Telemetría de sysfs cada 0.1 s (sclk, mclk, fclk, potencia, uso) alineada por hora.
#  Uso:  tmux new -s sk ; cd .../gromacs-bench/small-kernels && ./sk_run.sh
#  Opcional: LEVELS="auto profile_peak compute"  VARIANTS="default hwq1 hwq2 hwq4 noint noint_hwq2"
# =============================================================================
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
HERE=$PWD
LEVELS="${LEVELS:-auto profile_peak compute}"
VARIANTS="${VARIANTS:-default hwq1 hwq2 hwq4 noint noint_hwq2}"
log() { printf '\033[1;36m[%s]\033[0m %s\n' "$(date +%H:%M:%S)" "$*"; }

for p in "run_gromacs_bench.sh run" "despues.sh" "hw-bench.sh"; do
  while pgrep -f "$p" >/dev/null; do log "esperando a que termine $p..."; sleep 30; done
done

CARD=""
for c in /sys/class/drm/card[0-9]*; do
  [[ -f $c/device/vendor && $(cat "$c/device/vendor") == 0x1002 && -f $c/device/pp_dpm_sclk ]] && { CARD=$c/device; break; }
done
HWMON=$(ls -d "$CARD"/hwmon/hwmon* | head -1)
GFX=$(/opt/rocm/bin/rocminfo 2>/dev/null | awk '/Name: *gfx1/ {print $2; exit}') || true
case ${GFX:-x} in gfx1201|gfx1200) GPU=9070XT ;; gfx1101) GPU=7800XT ;; *) GPU=${GFX:-desconocida} ;; esac
OUT="$HERE/sk_${GPU}_$(date +%Y%m%d_%H%M)"; mkdir -p "$OUT"
log "GPU $GPU ($GFX) | $CARD | resultados en $OUT"

log "Compilando sk"
/opt/rocm/bin/hipcc -O3 --offload-arch=gfx1201 --offload-arch=gfx1101 sk.hip -o sk 2>&1 | grep -v warning | tee "$OUT/build.log" | tail -5
[[ -x ./sk ]] || { echo "No compiló sk (ver $OUT/build.log)"; exit 1; }

sudo -v || exit 1
( while :; do sudo -n true 2>/dev/null; sleep 50; done ) & KEEP=$!
LVL_ORIG=$(cat "$CARD/power_dpm_force_performance_level")
PROF_ORIG=$(awk '/\*/ {print $1; exit}' "$CARD/pp_power_profile_mode")
cp "$CARD/pp_power_profile_mode" "$OUT/pp_power_profile_mode_inicial.txt"
restore() {
  echo manual | sudo tee "$CARD/power_dpm_force_performance_level" >/dev/null 2>&1
  [[ -n $PROF_ORIG ]] && echo "$PROF_ORIG" | sudo tee "$CARD/pp_power_profile_mode" >/dev/null 2>&1
  echo "$LVL_ORIG" | sudo tee "$CARD/power_dpm_force_performance_level" >/dev/null
  kill $KEEP ${TELE:-} 2>/dev/null
  log "Estado de energía restaurado ($LVL_ORIG, perfil $PROF_ORIG)"
}
trap restore EXIT

set_level() {
  case $1 in
    compute)
      local idx; idx=$(awk '$2 ~ /^COMPUTE/ {print $1; exit}' "$CARD/pp_power_profile_mode")
      echo manual | sudo tee "$CARD/power_dpm_force_performance_level" >/dev/null
      echo "$idx" | sudo tee "$CARD/pp_power_profile_mode" >/dev/null ;;
    *)
      echo manual | sudo tee "$CARD/power_dpm_force_performance_level" >/dev/null
      [[ -n $PROF_ORIG ]] && echo "$PROF_ORIG" | sudo tee "$CARD/pp_power_profile_mode" >/dev/null
      echo "$1" | sudo tee "$CARD/power_dpm_force_performance_level" >/dev/null ;;
  esac
  sleep 2
  { echo "== nivel $1: $(cat "$CARD/power_dpm_force_performance_level")"
    grep '\*' "$CARD/pp_power_profile_mode" | head -1
    echo "sclk: $(grep '\*' "$CARD/pp_dpm_sclk")"; echo "mclk: $(grep '\*' "$CARD/pp_dpm_mclk")"
    echo "fclk: $(grep '\*' "$CARD/pp_dpm_fclk" 2>/dev/null)"; } >> "$OUT/estados.txt"
}

# telemetría: epoch, sclk, mclk(MHz, hwmon), fclk(MHz, pp_dpm), potencia W, uso %
tele_start() {
  ( echo "epoch,sclk,mclk,fclk,power_w,busy"
    while :; do
      printf '%s,%d,%d,%s,%d,%s\n' "$(date +%s.%N)" \
        $(( $(cat "$HWMON/freq1_input") / 1000000 )) $(( $(cat "$HWMON/freq2_input") / 1000000 )) \
        "$(awk '/\*/ {gsub(/[^0-9]/,"",$2); print $2; exit}' "$CARD/pp_dpm_fclk" 2>/dev/null)" \
        $(( $(cat "$HWMON/power1_average") / 1000000 )) "$(cat "$CARD/gpu_busy_percent")"
      sleep 0.1
    done ) > "$1" & TELE=$!
}
tele_stop() { kill "$TELE" 2>/dev/null; wait "$TELE" 2>/dev/null; TELE=""; }

envfor() {
  case $1 in
    default)    echo "env -u GPU_MAX_HW_QUEUES" ;;
    hwq1)       echo "env GPU_MAX_HW_QUEUES=1" ;;
    hwq2)       echo "env GPU_MAX_HW_QUEUES=2" ;;
    hwq4)       echo "env GPU_MAX_HW_QUEUES=4" ;;
    noint)      echo "env -u GPU_MAX_HW_QUEUES HSA_ENABLE_INTERRUPT=0" ;;
    noint_hwq2) echo "env GPU_MAX_HW_QUEUES=2 HSA_ENABLE_INTERRUPT=0" ;;
  esac
}

for lvl in $LEVELS; do
  set_level "$lvl"
  for v in $VARIANTS; do
    tag="${lvl}_${v}"; log "lat  $tag"
    tele_start "$OUT/tele_lat_$tag.csv"
    $(envfor "$v") ./sk lat "$tag" > "$OUT/lat_$tag.txt" 2>&1
    tele_stop
    sleep 2
  done
  tag="${lvl}_default"; log "load $tag"
  tele_start "$OUT/tele_load_$tag.csv"
  env -u GPU_MAX_HW_QUEUES ./sk load "$tag" > "$OUT/load_$tag.txt" 2>&1
  tele_stop
  sleep 2
done

log "Resumen"
python3 "$HERE/sk_resumen.py" "$OUT" | tee "$OUT/resumen.md"
log "Listo: $OUT"
