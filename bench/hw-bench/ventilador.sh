#!/usr/bin/env bash
# Reaplica (después de cada reinicio) la protección térmica de la 9070 XT:
#   - sin modo 0 RPM
#   - curva de ventilador por HOTSPOT (unión)
#   - límite de potencia (por defecto 250 W; POWER_W=330 bash ventilador.sh para volver al de fábrica)
# Requiere amdgpu.ppfeaturemask=0xfff7ffff en el arranque (overdrive).
# Uso: bash ventilador.sh        |  bash ventilador.sh reset   (vuelve todo a fábrica)
set -uo pipefail
CARD=""
for c in /sys/class/drm/card[0-9]*; do
  [[ -f $c/device/vendor && $(cat "$c/device/vendor") == 0x1002 && -d $c/device/gpu_od ]] && { CARD=$c/device; break; }
done
[[ -n $CARD ]] || { echo "No encuentro gpu_od/: ¿está amdgpu.ppfeaturemask=0xfff7ffff en el arranque?"; exit 1; }
D=$CARD/gpu_od/fan_ctrl
HW=$(ls -d "$CARD"/hwmon/hwmon* | head -1)
w() { echo "$2" | sudo tee "$D/$1" >/dev/null || echo "  (falló $1 <- $2)"; }

if [[ ${1:-} == reset ]]; then
  echo r | sudo tee "$D/fan_curve" >/dev/null
  w fan_zero_rpm_enable 1; w fan_zero_rpm_enable c
  echo 330000000 | sudo tee "$HW/power1_cap" >/dev/null
  echo "Ventilador y potencia de fábrica."; exit 0
fi

w fan_zero_rpm_enable 0; w fan_zero_rpm_enable c
w fan_curve "0 40 30"; w fan_curve "1 60 45"; w fan_curve "2 75 65"; w fan_curve "3 85 85"; w fan_curve "4 95 100"; w fan_curve c
P=${POWER_W:-250}
echo $(( P * 1000000 )) | sudo tee "$HW/power1_cap" >/dev/null
sleep 3
echo "== zero RPM: $(sed -n 2p "$D/fan_zero_rpm_enable")   límite: $(( $(cat "$HW/power1_cap") / 1000000 )) W"
sed -n '2,6p' "$D/fan_curve"
echo "== ahora: ventilador $(cat "$HW/fan1_input") RPM | borde $(( $(cat "$HW/temp1_input") / 1000 )) °C | unión $(( $(cat "$HW/temp2_input") / 1000 )) °C | memoria $(( $(cat "$HW/temp3_input") / 1000 )) °C"
