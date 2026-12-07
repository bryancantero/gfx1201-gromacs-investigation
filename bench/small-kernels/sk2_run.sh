#!/usr/bin/env bash
# Hallazgo B: hueco entre kernels en un stream vs duración, bloques y "keepalive",
# en auto y en el perfil COMPUTE. ~15 min.  Uso: bash sk2_run.sh
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
log() { printf '\033[1;36m[%s]\033[0m %s\n' "$(date +%H:%M:%S)" "$*"; }
for p in "hw-bench.sh" "sk_run.sh" "run_gromacs_bench.sh run"; do
  while pgrep -f "$p" >/dev/null; do log "esperando a que termine $p..."; sleep 30; done
done
CARD=""; for c in /sys/class/drm/card[0-9]*; do
  [[ -f $c/device/vendor && $(cat "$c/device/vendor") == 0x1002 && -f $c/device/pp_dpm_sclk ]] && { CARD=$c/device; break; }; done
GFX=$(/opt/rocm/bin/rocminfo 2>/dev/null | awk '/Name: *gfx1/ {print $2; exit}') || true
case ${GFX:-x} in gfx1201|gfx1200) GPU=9070XT ;; gfx1101) GPU=7800XT ;; *) GPU=${GFX:-x} ;; esac
OUT="$PWD/sk2_${GPU}_$(date +%Y%m%d_%H%M)"; mkdir -p "$OUT"
log "Compilando sk2"
/opt/rocm/bin/hipcc -O3 --offload-arch=gfx1201 --offload-arch=gfx1101 sk2.hip -o sk2 2>&1 | grep -v warning | tee "$OUT/build.log" | tail -5
[[ -x ./sk2 ]] || { echo "No compiló sk2"; exit 1; }
sudo -v || exit 1
LVL0=$(cat "$CARD/power_dpm_force_performance_level"); PROF0=$(awk '/\*/ {print $1; exit}' "$CARD/pp_power_profile_mode")
restore() { echo manual | sudo tee "$CARD/power_dpm_force_performance_level" >/dev/null
  echo "$PROF0" | sudo tee "$CARD/pp_power_profile_mode" >/dev/null
  echo "$LVL0" | sudo tee "$CARD/power_dpm_force_performance_level" >/dev/null; log "energía restaurada ($LVL0, perfil $PROF0)"; }
trap restore EXIT
for lvl in auto compute; do
  if [[ $lvl == compute ]]; then
    echo manual | sudo tee "$CARD/power_dpm_force_performance_level" >/dev/null
    awk '$2 ~ /^COMPUTE/ {print $1; exit}' "$CARD/pp_power_profile_mode" | sudo tee "$CARD/pp_power_profile_mode" >/dev/null
  else
    echo auto | sudo tee "$CARD/power_dpm_force_performance_level" >/dev/null
  fi
  sleep 2; log "sk2 $lvl"
  ./sk2 "$lvl" | tee "$OUT/gap_$lvl.txt" | grep -v '^GAP'
done
log "Listo: $OUT"
