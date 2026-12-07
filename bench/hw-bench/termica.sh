#!/usr/bin/env bash
# Prueba térmica controlada: corre la prueba que apagó la PC (clamchowder localbw) con un
# "perro guardián" que la mata si la temperatura de unión pasa de LIMITE (por defecto 100 °C).
# Registra cada 0.25 s: borde, unión, memoria, ventilador, potencia, sclk.
# Uso: bash termica.sh            (LIMITE=95 bash termica.sh para ser más conservador)
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
LIMITE=${LIMITE:-100}
CARD=""
for c in /sys/class/drm/card[0-9]*; do
  [[ -f $c/device/vendor && $(cat "$c/device/vendor") == 0x1002 && -f $c/device/pp_dpm_sclk ]] && { CARD=$c/device; break; }
done
HW=$(ls -d "$CARD"/hwmon/hwmon* | head -1)
CC=$HOME/Downloads/hw-bench-src/Microbenchmarks/GpuMemLatency
OUT="$PWD/termica_$(date +%Y%m%d_%H%M)"; mkdir -p "$OUT"
echo "Límite de unión: $LIMITE °C | potencia máx: $(( $(cat "$HW/power1_cap") / 1000000 )) W | resultados: $OUT"

( cd "$CC" && exec ./GpuMemLatency_amd64 -platform 0 -device 0 -test localbw ) > "$OUT/localbw.txt" 2>&1 &
PID=$!
echo "t_s,borde_c,union_c,mem_c,fan_rpm,power_w,sclk_mhz" > "$OUT/tele.csv"
t0=$(date +%s.%N); maxj=0; motivo="terminó solo"
while kill -0 $PID 2>/dev/null; do
  e=$(( $(cat "$HW/temp1_input") / 1000 )); j=$(( $(cat "$HW/temp2_input") / 1000 )); m=$(( $(cat "$HW/temp3_input") / 1000 ))
  f=$(cat "$HW/fan1_input"); p=$(( $(cat "$HW/power1_average") / 1000000 )); s=$(( $(cat "$HW/freq1_input") / 1000000 ))
  t=$(awk -v a="$(date +%s.%N)" -v b="$t0" 'BEGIN{printf "%.2f", a-b}')
  echo "$t,$e,$j,$m,$f,$p,$s" >> "$OUT/tele.csv"
  (( j > maxj )) && maxj=$j
  printf '\r  t=%6ss  borde %3d °C  unión %3d °C  mem %3d °C  ventilador %4d RPM  %3d W  %4d MHz ' "$t" "$e" "$j" "$m" "$f" "$p" "$s"
  if (( j >= LIMITE )); then kill $PID; motivo="DETENIDO: unión $j °C >= $LIMITE °C"; break; fi
  sleep 0.25
done
wait $PID 2>/dev/null
echo; echo "$motivo | unión máxima $maxj °C"
echo "$motivo | unión máxima $maxj °C" > "$OUT/resultado.txt"
tail -5 "$OUT/localbw.txt"
