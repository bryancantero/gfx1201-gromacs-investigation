#!/usr/bin/env bash
# Diagnóstico del reproductor (modos 4-8): ¿por qué faltan sumas de forma fija? (~1 min)
set -uo pipefail
B=$HOME/Documents/gromacs-bench; AR="$B/atomic-race"; OUT="$B/repro_debug_$(date +%Y%m%d_%H%M)"; mkdir -p "$OUT"
/opt/rocm/bin/hipcc -O3 --offload-arch=gfx1201 "$AR/war_repro.hip" -o "$AR/war_repro" >"$OUT/build.log" 2>&1 || { tail -25 "$OUT/build.log"; exit 1; }
/opt/rocm/bin/hipcc -O3 --offload-arch=gfx1201 --cuda-device-only -S "$AR/war_repro.hip" -o "$OUT/war_repro.s" >>"$OUT/build.log" 2>&1
for m in 4 8; do
  echo "=== ensamblador del bucle, modo $m ===" | tee -a "$OUT/resumen.txt"
  awk -v k="execKernelILi${m}E" '/^_Z/ && $0 ~ k {f=1} f {print; n++} n>90 {exit}' "$OUT/war_repro.s" | grep -vE '^\s*(\.|;)' | head -60 | sed 's/^/   /' | tee -a "$OUT/resumen.txt"
done
for args in "0 1 1 3 0" "4 1 1 3 0" "4 1 1 0 0" "8 1 1 3 0" "8 1 1 0 0" "2 1 1 3 0"; do
  echo "=== war_repro $args (modo streams rondas lanemask carga) ===" | tee -a "$OUT/resumen.txt"
  WAR_DEBUG=1 "$AR/war_repro" $args 2>&1 | sed 's/^/   /' | tee -a "$OUT/resumen.txt"
done
echo "Resumen en $OUT/resumen.txt"
