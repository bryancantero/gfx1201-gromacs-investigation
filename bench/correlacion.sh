#!/usr/bin/env bash
# Correlacionar los hallazgos A/B/D con GROMACS real (build fixed, 9070 XT).
# Parte 1 (rocprofv3 kernel + HIP runtime trace): agua 3k, 12k, 48k con HWQ default y 2.
#   Para cada kernel: ¿cuándo lo pidió el host (fin de hipLaunchKernel) y cuándo empezó en la GPU?
#   Si la GPU estuvo ociosa con el kernel YA pedido -> retraso de despacho en la GPU (A/B).
#   Si el host lo pidió tarde -> el cuello es el CPU/GROMACS.
# Parte 2 (sin profiler, ns/día): agua 3k, 12k, 48k, 384k con energía auto / memoria fija / COMPUTE,
#   HWQ=2, para medir cuánto pesa el hallazgo D (mclk en 96 MHz) en GROMACS.
# Uso: bash correlacion.sh      (~25 min; pide sudo para fijar la memoria)
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GMXRC="${GMXRC:-$HOME/gromacs-hip-fixed/bin/GMXRC}"
log() { printf '\033[1;36m[%s]\033[0m %s\n' "$(date +%H:%M:%S)" "$*"; }
for p in "sk2_run.sh" "sk_run.sh" "hw-bench.sh" "lat_relojes.sh" "run_gromacs_bench.sh run"; do
  while pgrep -f "$p" >/dev/null; do log "esperando a que termine $p..."; sleep 20; done
done
set +u; source "$GMXRC"; set -u
CARD=""
for c in /sys/class/drm/card[0-9]*; do
  [[ -f $c/device/vendor && $(cat "$c/device/vendor") == 0x1002 && -f $c/device/pp_dpm_sclk ]] && { CARD=$c/device; break; }
done
GFX=$(/opt/rocm/bin/rocminfo 2>/dev/null | awk '/Name: *gfx1/ {print $2; exit}') || true
OUT="$HERE/correlacion_${GFX}_$(date +%Y%m%d_%H%M)"; mkdir -p "$OUT"
sudo -v || exit 1
( while :; do sudo -n true 2>/dev/null; sleep 50; done ) & KEEP=$!
LVL0=$(cat "$CARD/power_dpm_force_performance_level"); PROF0=$(awk '/\*/ {print $1; exit}' "$CARD/pp_power_profile_mode")
MTOP=$(awk -F: '{print $1}' "$CARD/pp_dpm_mclk" | tail -1)
w() { echo "$2" | sudo tee "$CARD/$1" >/dev/null || echo "  (falló $1 <- $2)"; }
restore() { w power_dpm_force_performance_level manual; w pp_power_profile_mode "$PROF0"; w power_dpm_force_performance_level "$LVL0"; kill $KEEP 2>/dev/null; log "energía restaurada ($LVL0)"; }
trap restore EXIT
energia() {
  w power_dpm_force_performance_level auto
  case $1 in
    mem_fija) w power_dpm_force_performance_level manual; w pp_dpm_mclk "$MTOP" ;;
    compute)  w power_dpm_force_performance_level manual
              w pp_power_profile_mode "$(awk '$2 ~ /^COMPUTE/ {print $1; exit}' "$CARD/pp_power_profile_mode")" ;;
  esac
  sleep 2
}
mdrun() {  # $1 = sistema, $2 = carpeta, resto = prefijo (env/rocprof)
  local sys=$1 wd=$2; shift 2
  mkdir -p "$wd"
  ( cd "$wd" && "$@" gmx mdrun -s "$HERE/tprs/$sys.tpr" -ntmpi 1 -ntomp 8 -pin on \
      -nb gpu -pme gpu -bonded auto -update gpu -notunepme -nsteps "${NSTEPS:-3000}" -noconfout -cpt -1 -g md.log ) > "$wd/stdout.txt" 2>&1
  awk '/^Performance:/{print $2}' "$wd/md.log" 2>/dev/null
}

# ---------------- Parte 1: trazas
energia auto
for sys in water_pme_0003 water_pme_0012 water_pme_0048; do
  for hwq in default 2; do
    if [[ $hwq == default ]]; then E=(env -u GPU_MAX_HW_QUEUES OMP_NUM_THREADS=8); else E=(env GPU_MAX_HW_QUEUES=2 OMP_NUM_THREADS=8); fi
    wd="$OUT/traza_${sys}_hwq$hwq"
    log "traza $sys HWQ=$hwq"
    ns=$(mdrun "$sys" "$wd" "${E[@]}" rocprofv3 --kernel-trace --hip-runtime-trace --memory-copy-trace \
          --output-format csv -d "$wd/trace" -o run -- )
    log "   ns/día (con profiler): ${ns:-FALLÓ}"
  done
done

# ---------------- Parte 2: energía vs ns/día (sin profiler)
echo "sistema,energia,ns_dia,mclk_mediana" > "$OUT/energia_nsdia.csv"
for sys in water_pme_0003 water_pme_0012 water_pme_0048 water_pme_0384; do
  for en in auto mem_fija compute; do
    energia "$en"
    wd="$OUT/energia_${sys}_$en"; mkdir -p "$wd"
    ( while :; do echo $(( $(cat "$CARD"/hwmon/hwmon*/freq2_input) / 1000000 )); sleep 0.2; done ) > "$wd/mclk.txt" & T=$!
    ns=$(env GPU_MAX_HW_QUEUES=2 OMP_NUM_THREADS=8 bash -c "cd '$wd' && gmx mdrun -s '$HERE/tprs/$sys.tpr' -ntmpi 1 -ntomp 8 -pin on \
          -nb gpu -pme gpu -bonded auto -update gpu -notunepme -nsteps -1 -maxh 0.0125 -resethway -noconfout -cpt -1 -g md.log > stdout.txt 2>&1; \
          awk '/^Performance:/{print \$2}' md.log")
    kill $T 2>/dev/null; wait $T 2>/dev/null
    mm=$(sort -n "$wd/mclk.txt" | awk '{a[NR]=$1} END{print a[int((NR+1)/2)]}')
    log "$sys $en: ${ns:-FALLÓ} ns/día (mclk mediana $mm MHz)"
    echo "$sys,$en,${ns:-},$mm" >> "$OUT/energia_nsdia.csv"
  done
done
energia auto
log "Análisis de las trazas"
python3 "$HERE/correlacion_analisis.py" "$OUT" | tee "$OUT/resumen.md"
log "Listo: $OUT"
