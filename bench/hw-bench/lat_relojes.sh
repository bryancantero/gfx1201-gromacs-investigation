#!/usr/bin/env bash
# Hallazgo D: ¿qué reloj explica la latencia alta de VRAM en auto?
# Corre la latencia de puntero encadenado de clamchowder (vectorlatency) con:
#   auto          -> todo automático
#   solo_mclk     -> manual, memoria fija al máximo, el resto automático
#   solo_fclk     -> manual, fabric fijo al máximo, el resto automático
#   mclk_fclk     -> memoria y fabric al máximo
#   compute       -> perfil de energía COMPUTE
#   profile_peak  -> todo fijo
# Registra mclk/fclk/sclk cada 0.2 s. Uso: bash lat_relojes.sh   (~8 min)
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
log() { printf '\033[1;36m[%s]\033[0m %s\n' "$(date +%H:%M:%S)" "$*"; }
for p in "sk2_run.sh" "sk_run.sh" "hw-bench.sh" "run_gromacs_bench.sh run"; do
  while pgrep -f "$p" >/dev/null; do log "esperando a que termine $p..."; sleep 20; done
done
CARD=""
for c in /sys/class/drm/card[0-9]*; do
  [[ -f $c/device/vendor && $(cat "$c/device/vendor") == 0x1002 && -f $c/device/pp_dpm_sclk ]] && { CARD=$c/device; break; }
done
HW=$(ls -d "$CARD"/hwmon/hwmon* | head -1)
CC=$HOME/Downloads/hw-bench-src/Microbenchmarks/GpuMemLatency
OUT="$PWD/lat_relojes_$(date +%Y%m%d_%H%M)"; mkdir -p "$OUT"
sudo -v || exit 1
LVL0=$(cat "$CARD/power_dpm_force_performance_level"); PROF0=$(awk '/\*/ {print $1; exit}' "$CARD/pp_power_profile_mode")
MTOP=$(awk -F: '{print $1}' "$CARD/pp_dpm_mclk" | tail -1); FTOP=$(awk -F: '{print $1}' "$CARD/pp_dpm_fclk" | tail -1)
w() { echo "$2" | sudo tee "$CARD/$1" >/dev/null || echo "  (falló $1 <- $2)"; }
restore() { w power_dpm_force_performance_level manual; w pp_power_profile_mode "$PROF0"; w power_dpm_force_performance_level "$LVL0"; log "energía restaurada ($LVL0)"; }
trap restore EXIT

set_cfg() {
  w power_dpm_force_performance_level auto
  case $1 in
    auto) ;;
    solo_mclk) w power_dpm_force_performance_level manual; w pp_dpm_mclk "$MTOP" ;;
    solo_fclk) w power_dpm_force_performance_level manual; w pp_dpm_fclk "$FTOP" ;;
    mclk_fclk) w power_dpm_force_performance_level manual; w pp_dpm_mclk "$MTOP"; w pp_dpm_fclk "$FTOP" ;;
    compute)   w power_dpm_force_performance_level manual
               w pp_power_profile_mode "$(awk '$2 ~ /^COMPUTE/ {print $1; exit}' "$CARD/pp_power_profile_mode")" ;;
    profile_peak) w power_dpm_force_performance_level profile_peak ;;
  esac
  sleep 2
}

{ echo "== pp_dpm_mclk"; cat "$CARD/pp_dpm_mclk"; echo "== pp_dpm_fclk"; cat "$CARD/pp_dpm_fclk"; } > "$OUT/estados_dpm.txt"
for cfg in auto solo_mclk solo_fclk mclk_fclk compute profile_peak; do
  set_cfg "$cfg"; log "$cfg"
  ( echo "t,sclk,mclk,fclk,power_w"
    while :; do
      printf '%s,%d,%d,%s,%d\n' "$(date +%s.%N)" $(( $(cat "$HW/freq1_input") / 1000000 )) $(( $(cat "$HW/freq2_input") / 1000000 )) \
        "$(awk '/\*/ {gsub(/[^0-9]/,"",$2); print $2; exit}' "$CARD/pp_dpm_fclk")" $(( $(cat "$HW/power1_average") / 1000000 ))
      sleep 0.2
    done ) > "$OUT/tele_$cfg.csv" & T=$!
  ( cd "$CC" && ./GpuMemLatency_amd64 -platform 0 -device 0 -test vectorlatency ) > "$OUT/lat_$cfg.txt" 2>&1
  kill $T 2>/dev/null; wait $T 2>/dev/null
  # resumen: latencia a 4 MB (L2), 32 MB (Infinity Cache), 1 GB (VRAM) y relojes medianos
  l2=$(awk -F, '$1==4096 {print $2}' "$OUT/lat_$cfg.txt"); ic=$(awk -F, '$1==32768 {print $2}' "$OUT/lat_$cfg.txt")
  vr=$(awk -F, '$1==1048576 {print $2}' "$OUT/lat_$cfg.txt")
  med() { awk -F, -v c="$1" 'NR>1 {print $c}' "$OUT/tele_$cfg.csv" | sort -n | awk '{a[NR]=$1} END{print a[int((NR+1)/2)]}'; }
  printf '%-13s L2 %7.1f ns | IC %7.1f ns | VRAM %7.1f ns | sclk %s mclk %s fclk %s MHz\n' "$cfg" "${l2:-0}" "${ic:-0}" "${vr:-0}" \
    "$(med 2)" "$(med 3)" "$(med 4)" | tee -a "$OUT/resumen.txt"
done
log "Listo: $OUT"
