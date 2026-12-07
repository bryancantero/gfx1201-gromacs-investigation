#!/usr/bin/env bash
# PASO 3 — reproducir el Incidente 1 (cuelgue de gfx + "MES failed to respond") de forma controlada.
# Corre SOLO la prueba que lo disparó (clamchowder instructionrate, OpenCL) mientras guarda el log del
# kernel en vivo y copia el devcoredump si aparece.
#   bash repro_incidente1.sh tty        -> desde una consola de texto SIN escritorio (recomendado primero)
#   bash repro_incidente1.sh escritorio -> con el escritorio abierto (si se cuelga, se cierra la sesión)
# Si la GPU se reinicia: REINICIAR LA PC antes de cualquier otra prueba.
set -uo pipefail
MODO=${1:-tty}
B=$HOME/Documents/gromacs-bench
CC=$HOME/Downloads/hw-bench-src/Microbenchmarks/GpuMemLatency
OUT="$B/incidente1_${MODO}_$(date +%Y%m%d_%H%M)"; mkdir -p "$OUT"
CARD=/sys/class/drm/card1/device
sudo -v || exit 1
echo "Modo: $MODO | resultados en $OUT"
amdgpu_top -d 2>/dev/null | grep -A14 "Firmware info" > "$OUT/firmware.txt"; uname -r >> "$OUT/firmware.txt"
# log del kernel en vivo
sudo journalctl -k -f -o short-precise > "$OUT/kernel.log" 2>&1 & JPID=$!
# vigilante del devcoredump
( while :; do
    if sudo test -e "$CARD/devcoredump/data"; then
      sudo cat "$CARD/devcoredump/data" > "$OUT/devcoredump_$(date +%H%M%S).txt" 2>/dev/null
      echo "[devcoredump guardado]" >> "$OUT/eventos.txt"; sleep 30
    fi; sleep 1
  done ) & DPID=$!
# telemetría (temperaturas, para descartar lo térmico)
HW=$(ls -d $CARD/hwmon/hwmon* | head -1)
( echo "t,borde,union,mem,fan,W"; while :; do
    echo "$(date +%T),$(( $(cat $HW/temp1_input)/1000 )),$(( $(cat $HW/temp2_input)/1000 )),$(( $(cat $HW/temp3_input)/1000 )),$(cat $HW/fan1_input),$(( $(cat $HW/power1_average)/1000000 ))"
    sleep 1; done ) > "$OUT/tele.csv" & TPID=$!
trap 'kill $JPID $DPID $TPID 2>/dev/null; sudo pkill -f "journalctl -k -f" 2>/dev/null' EXIT

for i in 1 2 3; do
  echo "== intento $i ($(date +%T))" | tee -a "$OUT/eventos.txt"
  ( cd "$CC" && timeout 900 ./GpuMemLatency_amd64 -platform 0 -device 0 -test instructionrate ) > "$OUT/irate_$i.txt" 2>&1
  rc=$?
  echo "   rc=$rc | última línea: $(tail -1 "$OUT/irate_$i.txt")" | tee -a "$OUT/eventos.txt"
  if grep -q -i "hang\|exception" "$OUT/irate_$i.txt" || sudo journalctl -k --since "-20min" | grep -q "GPU reset"; then
    echo "   >>> SE REPRODUJO (ver kernel.log). Reinicia la PC antes de seguir." | tee -a "$OUT/eventos.txt"; break
  fi
  sleep 10
done
sleep 5
echo "Listo. Resumen en $OUT/eventos.txt"
