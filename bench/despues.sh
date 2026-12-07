#!/usr/bin/env bash
# Después de la corrida nocturna (build fixed, 9070 XT):
#   0) espera a que termine "run_gromacs_bench.sh run" si sigue corriendo
#   1) resumen final (summarize.py) -> results/
#   2) reproducir el abort de benchPEP-h bonded_cpu con fixed y con cas,
#      GUARDANDO stdout.txt / md.log / core dump (el script principal los borra)
#   3) OpenMM benchmark.py (HIP: HWQ default/2 x PME stream on/off; y OpenCL),
#      esta vez cargando ~/openmm/env.sh (lo que faltó anoche)
# Lanzar en otra ventana de tmux:
#   tmux new -s despues
#   cd ~/Documents/"AMD GPUs"/gromacs-bench && ./despues.sh
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG="$HERE/despues_$(date +%Y%m%d_%H%M)"
mkdir -p "$LOG"
paso() { printf '\n\033[1;36m[%s] === %s ===\033[0m\n' "$(date +%H:%M:%S)" "$*" | tee -a "$LOG/resumen.txt"; }
nota() { echo "   $*" | tee -a "$LOG/resumen.txt"; }

# ---------------------------------------------------------------- 0) esperar
if pgrep -f "run_gromacs_bench.sh run" >/dev/null; then
  paso "0) Esperando a que termine la corrida principal"
  while pgrep -f "run_gromacs_bench.sh run" >/dev/null; do sleep 30; done
  nota "terminó a las $(date +%H:%M:%S)"
fi

# ---------------------------------------------------------------- 1) resumen
paso "1) Resumen final"
"$HERE/run_gromacs_bench.sh" summary 2>&1 | tee "$LOG/1_summary.log" | tail -60
nota "log: $LOG/1_summary.log (tablas en $HERE/results/)"

# ---------------------------------------------------------------- 2) PEP-h bonded_cpu
paso "2) Reproducir benchPEP-h bonded_cpu (fixed y cas, HWQ default, 3 intentos c/u)"
ulimit -c unlimited
FLAGS="-nb gpu -pme gpu -bonded cpu -update cpu -notunepme"
SECS=180   # igual que en la matriz (RUN_SECONDS*4)
MAXH=$(awk -v s="$SECS" 'BEGIN{printf "%.6f", s/3600}')
for build in fixed cas; do
  GMXRC="$HOME/gromacs-hip-$build/bin/GMXRC"
  if [[ ! -f $GMXRC ]]; then nota "no existe $GMXRC, salto $build"; continue; fi
  for i in 1 2 3; do
    wd="$LOG/2_pep_${build}_r$i"; mkdir -p "$wd"
    start=$(date '+%Y-%m-%d %H:%M:%S')
    (
      set +u; source "$GMXRC"; set -u
      cd "$wd" && env -u GPU_MAX_HW_QUEUES OMP_NUM_THREADS=8 gmx mdrun \
        -s "$HERE/tprs/benchPEP-h.tpr" -ntmpi 1 -ntomp 8 -pin on $FLAGS \
        -nsteps -1 -maxh "$MAXH" -resethway -noconfout -cpt -1 -g md.log -e ener.edr
    ) >"$wd/stdout.txt" 2>&1
    rc=$?
    ns=$(awk '/^Performance:/{print $2}' "$wd/md.log" 2>/dev/null | tail -n1)
    if [[ -n $ns ]]; then
      nota "$build r$i: OK ${ns} ns/día"
    else
      nota "$build r$i: FALLÓ (rc=$rc). Últimas líneas de stdout:"
      tail -25 "$wd/stdout.txt" | sed 's/^/        /' | tee -a "$LOG/resumen.txt"
      if command -v coredumpctl >/dev/null; then
        coredumpctl info --since "$start" gmx >"$wd/coredump_info.txt" 2>&1 || true
        grep -m1 -E "Signal:" "$wd/coredump_info.txt" | sed 's/^/        /' | tee -a "$LOG/resumen.txt"
        nota "   (backtrace en $wd/coredump_info.txt)"
      fi
    fi
    rm -f "$wd"/ener.edr "$wd"/*.trr
    sleep 5
  done
done

# ---------------------------------------------------------------- 3) OpenMM
paso "3) OpenMM benchmark.py"
VENV="$HOME/venvs/openmm"
set +u; source "$HOME/openmm/env.sh"; set -u
"$VENV/bin/python" -m openmm.testInstallation >"$LOG/3_testInstallation.log" 2>&1
sed 's/^/   /' "$LOG/3_testInstallation.log" | tee -a "$LOG/resumen.txt"

WORK="$HERE/openmm-bench"; mkdir -p "$WORK"
OMM_SRC="$HOME/Downloads/openmm-master"
cp -n "$OMM_SRC"/examples/benchmarks/*.pdb "$OMM_SRC/examples/benchmarks/benchmark.py" "$WORK/" 2>/dev/null
cd "$WORK"
TESTS="pme,apoa1pme,amber20-cellulose,amber20-stmv"
for hwq in default 2; do
  for pmestream in on off; do
    extra=""; [[ $pmestream == off ]] && extra="--disable-pme-stream"
    tag="HIP_hwq${hwq}_pmestream${pmestream}"
    if [[ $hwq == default ]]; then envc=(env -u GPU_MAX_HW_QUEUES); else envc=(env GPU_MAX_HW_QUEUES=$hwq); fi
    "${envc[@]}" "$VENV/bin/python" benchmark.py --platform=HIP --test=$TESTS --seconds=30 \
      --precision=single --style=table $extra --outfile="$LOG/3_${tag}.json" >"$LOG/3_${tag}.log" 2>&1
    nota "$tag:"; grep -E "^(pme|apoa1pme|amber20)|rror" "$LOG/3_${tag}.log" | sed 's/^/     /' | tee -a "$LOG/resumen.txt"
  done
done
"$VENV/bin/python" benchmark.py --platform=OpenCL --test=$TESTS --seconds=30 --precision=single --style=table \
  --outfile="$LOG/3_OpenCL.json" >"$LOG/3_OpenCL.log" 2>&1
nota "OpenCL:"; grep -E "^(pme|apoa1pme|amber20)|rror" "$LOG/3_OpenCL.log" | sed 's/^/     /' | tee -a "$LOG/resumen.txt"
cd "$HERE"

paso "Fin. Resumen en $LOG/resumen.txt"
