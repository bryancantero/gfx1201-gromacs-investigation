#!/usr/bin/env bash
# PASO 4 — todo lo mismo en la RX 7800 XT (gfx1101) como control. ~1 h 15 min.
# Detecta la GPU sola y guarda cada resultado con el nombre de la tarjeta.
# Uso (con la 7800 XT instalada): bash ~/Documents/gromacs-bench/control_7800.sh
#   FULL=1 bash control_7800.sh  -> además, al final, la matriz completa de GROMACS con el build fixed
#                                   (~15-18 h; confirma que el parche no cambia nada en gfx11)
set -uo pipefail
B=$HOME/Documents/gromacs-bench
log() { printf '\n\033[1;36m[%s] === %s ===\033[0m\n' "$(date +%H:%M:%S)" "$*"; }
GFX=$(/opt/rocm/bin/rocminfo 2>/dev/null | awk '/Name: *gfx1/ {print $2; exit}') || true
[[ $GFX == gfx1101 ]] || { echo "La GPU detectada es '$GFX', no gfx1101 (7800 XT). ¿Cambiaste la tarjeta?"; exit 1; }
OUT="$B/control_7800_$(date +%Y%m%d_%H%M)"; mkdir -p "$OUT"
sudo -v || exit 1
( while :; do sudo -n true 2>/dev/null; sleep 50; done ) & KEEP=$!
trap 'kill $KEEP 2>/dev/null' EXIT
log "0) Firmware y sistema"
{ amdgpu_top -d 2>/dev/null | grep -A14 "Firmware info"; uname -r; sudo dmesg | grep -i "hqd_mask"; } | tee "$OUT/firmware.txt"
log "1) HSA directo (A y B)";            ( cd "$B/small-kernels" && bash hsa_run.sh ) 2>&1 | tee "$OUT/hsa.log" | tail -45
log "2) OpenCL (A y B)";                 ( cd "$B/small-kernels" && bash ocl_run.sh ) 2>&1 | tee "$OUT/ocl.log" | tail -30
log "3) sk2 (B en HIP)";                 ( cd "$B/small-kernels" && bash sk2_run.sh ) 2>&1 | tee "$OUT/sk2.log" | tail -5
log "4) sk (A en HIP, auto y COMPUTE)";  ( cd "$B/small-kernels" && LEVELS="auto compute" VARIANTS="default hwq1 hwq2 hwq4" bash sk_run.sh ) 2>&1 | tee "$OUT/sk.log" | tail -30
log "5) Latencia de memoria por reloj"; ( cd "$B/hw-bench" && bash lat_relojes.sh ) 2>&1 | tee "$OUT/lat_relojes.log" | tail -10
log "6) launch-bench y atomic-bench";    ( cd "$B/launch-bench" && bash run.sh ) 2>&1 | tee "$OUT/launch.log" | tail -10
                                         ( cd "$B/atomic-bench" && bash run.sh ) 2>&1 | tee "$OUT/atomic.log" | grep -E "native|cas |int32|int64"
log "7) hw-bench (clpeak, BabelStream, mixbench, clamchowder; SIN instructionrate)"
( cd "$B/hw-bench" && bash hw-bench.sh ) 2>&1 | tee "$OUT/hw-bench.log" | tail -30
if [[ ${FULL:-0} == 1 ]]; then
  log "8) Matriz completa de GROMACS, build fixed (~15-18 h)"
  ( cd "$B" && PROFILE=full THREADS=8 REPS=2 BUILD_LABEL=fixed GMXRC="$HOME/gromacs-hip-fixed/bin/GMXRC" \
      bash run_gromacs_bench.sh run && bash run_gromacs_bench.sh summary ) 2>&1 | tee "$OUT/gromacs_full.log" | tail -20
fi
log "Listo: $OUT"
