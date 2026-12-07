#!/usr/bin/env bash
# Pendientes rápidos en la RX 7800 XT (~40 min en total).
#   1) ¿El segfault (rc=139) de agua 3k upd_cpu pasa también en la 7800? (build stock, 8 corridas, ~8 min)
#   2) Build fixed en más tamaños, para confirmar que es no-op en gfx1101 (~25 min)
#   3) Repro del Incidente 1 con escritorio (~10 min; se salta con --sin-repro)
# Uso: bash ~/Documents/gromacs-bench/pendientes_7800.sh            (todo)
#      bash ~/Documents/gromacs-bench/pendientes_7800.sh --sin-repro (solo 1 y 2)
set -uo pipefail
B=$HOME/Documents/gromacs-bench
REPRO=1; [[ ${1:-} == --sin-repro ]] && REPRO=0
GFX=$(/opt/rocm/bin/rocminfo 2>/dev/null | awk '/Name: *gfx1/ {print $2; exit}') || true
[[ $GFX == gfx1101 ]] || { echo "La GPU detectada es '$GFX', no gfx1101 (7800 XT)."; exit 1; }
OUT="$B/pendientes_7800_$(date +%Y%m%d_%H%M)"; mkdir -p "$OUT"
log()  { printf '\n\033[1;36m[%s] === %s ===\033[0m\n' "$(date +%H:%M:%S)" "$*" | tee -a "$OUT/resumen.txt"; }
nota() { echo "   $*" | tee -a "$OUT/resumen.txt"; }
if [[ $REPRO == 1 ]]; then
  sudo -v || exit 1
  ( while :; do sudo -n true 2>/dev/null; sleep 50; done ) & KEEP=$!
  trap 'kill $KEEP 2>/dev/null' EXIT
fi

# ------------------------------------------------------------------ 1) segfault
log "1) Segfault: agua 3k upd_cpu, build stock, 4 corridas x HWQ default/2 (~8 min)"
ulimit -c unlimited
(
  set +u; source "$HOME/gromacs-hip/bin/GMXRC"; set -u
  for hwq in default 2; do
    for i in 1 2 3 4; do
      wd="$OUT/1_seg_hwq${hwq}_r$i"; mkdir -p "$wd"; start=$(date '+%Y-%m-%d %H:%M:%S')
      if [[ $hwq == default ]]; then e=(env -u GPU_MAX_HW_QUEUES); else e=(env GPU_MAX_HW_QUEUES=$hwq); fi
      ( cd "$wd" && "${e[@]}" OMP_NUM_THREADS=8 gmx mdrun -s "$B/tprs/water_pme_0003.tpr" \
          -ntmpi 1 -ntomp 8 -pin on -nb gpu -pme gpu -bonded auto -update cpu \
          -nsteps -1 -maxh 0.0125 -resethway -noconfout -cpt -1 -g md.log -e ener.edr ) >"$wd/stdout.txt" 2>&1
      rc=$?
      ns=$(awk '/^Performance:/{print $2}' "$wd/md.log" 2>/dev/null | tail -n1)
      nota "HWQ=$hwq r$i: rc=$rc  ${ns:-SIN RESULTADO} ns/día"
      if [[ $rc -ne 0 ]] && command -v coredumpctl >/dev/null; then
        coredumpctl info --since "$start" gmx >"$wd/coredump_info.txt" 2>&1 || true
      fi
      rm -f "$wd/ener.edr"; sleep 3
    done
  done
)

# ------------------------------------------------------------------ 2) fixed no-op
log "2) Build fixed en más tamaños (debe ser igual al stock en gfx1101) (~25 min)"
cd "$B"
FIX=(BUILD_LABEL=fixed GMXRC="$HOME/gromacs-hip-fixed/bin/GMXRC" THREADS=8 QUEUES=default REPS=2)
env "${FIX[@]}" SYSTEMS="water_pme_0006 water_pme_0012 water_pme_0024 water_pme_0096 water_pme_0192 water_pme_0768 water_rf_0003 water_rf_0384" \
    MODES_LIST=all_gpu ./run_gromacs_bench.sh run 2>&1 | tee "$OUT/2_fixed_agua.log" | grep -E "ns/día|FALLÓ"
env "${FIX[@]}" SYSTEMS="benchSNC benchBNC benchRIB" MODES_LIST=upd_cpu \
    ./run_gromacs_bench.sh run 2>&1 | tee "$OUT/2_fixed_kutzner.log" | grep -E "ns/día|FALLÓ"
./run_gromacs_bench.sh summary >"$OUT/2_summary.log" 2>&1
nota "fixed vs stock en la 7800 XT (mediana; stock del 30 nov / 4 dic):"
python3 - "$B/results/gromacs_runs.csv" <<'PY' | tee -a "$OUT/resumen.txt"
import csv, sys, statistics as st, collections
d = collections.defaultdict(list)
for x in csv.DictReader(open(sys.argv[1])):
    if x['gpu'] == '7800XT' and x['status'] == 'ok' and x['ntomp'] == '8':
        d[(x['build'], x['system'], x['mode'], x['hwq'])].append(float(x['ns_day']))
for k in sorted(d):
    if k[0] == 'fixed':
        s = d.get(('hip-default',) + k[1:])
        if s:
            a, b = st.median(s), st.median(d[k])
            print(f"   {k[1]:16s} {k[2]:8s} hwq={k[3]:7s} stock {a:8.1f}  fixed {b:8.1f}  fixed/stock {b/a:.3f}")
PY

# ------------------------------------------------------------------ 3) repro incidente 1
if [[ $REPRO == 1 ]]; then
  log "3) Repro del Incidente 1 con escritorio (~10 min). Si la sesión se cae: reinicia antes de seguir."
  if [[ $(cat /sys/class/drm/card1/device/vendor 2>/dev/null) == 0x1002 ]]; then
    bash "$B/repro_incidente1.sh" escritorio 2>&1 | tee "$OUT/3_repro.log" | tail -12
    d=$(ls -dt "$B"/incidente1_escritorio_* 2>/dev/null | head -1)
    [[ -n $d ]] && { nota "eventos ($d):"; sed 's/^/     /' "$d/eventos.txt" | tee -a "$OUT/resumen.txt"; }
  else
    nota "card1 no es la GPU AMD: me salto el repro (repro_incidente1.sh tiene card1 fijo)."
  fi
fi

log "Listo. Resumen en $OUT/resumen.txt"
