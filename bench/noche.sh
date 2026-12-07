#!/usr/bin/env bash
# Tanda nocturna en la 9070 XT (todo seguido, sin intervención):
#   1) validar el parche de punto fijo (ewald-test + deriva de energía 1 ns)      ~25 min
#   2) compilar OpenMM (master, plataforma HIP) en ~/openmm + Python en un venv    ~15-25 min
#   3) probar la instalación de OpenMM y correr benchmark.py (HIP y OpenCL)       ~20 min
#   4) corrida completa de GROMACS con el build fixed                              ~15 h
# Cada paso guarda su log en noche_<fecha>/ y, si uno falla, sigue con el siguiente.
#
# Antes de lanzarlo (una sola vez, con sudo):
#   sudo apt install -y swig doxygen python3-venv python3-dev
#   python3 -m venv ~/venvs/openmm && ~/venvs/openmm/bin/pip install numpy cython setuptools
# Lanzar dentro de tmux:
#   tmux new -s noche
#   cd ~/Documents/"AMD GPUs"/gromacs-bench && ./noche.sh
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG="$HERE/noche_$(date +%Y%m%d_%H%M)"
mkdir -p "$LOG"
OMM_SRC="$HOME/Downloads/openmm-master"
OMM_BUILD="$OMM_SRC/build"
OMM_PREFIX="$HOME/openmm"
VENV="$HOME/venvs/openmm"
paso() { printf '\n\033[1;36m[%s] === %s ===\033[0m\n' "$(date +%H:%M:%S)" "$*" | tee -a "$LOG/resumen.txt"; }
nota() { echo "   $*" | tee -a "$LOG/resumen.txt"; }

# ---------------------------------------------------------------- 1) validación
paso "1) Validación del parche de punto fijo"
bash "$HERE/fixedpoint-patch/validar.sh" 2>&1 | tee "$LOG/1_validar.log" | tail -40
nota "log: $LOG/1_validar.log"

# ---------------------------------------------------------------- 2) compilar OpenMM
paso "2) Compilar OpenMM (HIP) en $OMM_PREFIX"
if [[ ! -x $VENV/bin/python ]]; then
  nota "FALTA el venv $VENV (ver instrucciones al inicio del script). Salto OpenMM."
else
  (
    set -e
    cmake -S "$OMM_SRC" -B "$OMM_BUILD" -G Ninja \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX="$OMM_PREFIX" \
      -DPYTHON_EXECUTABLE="$VENV/bin/python" \
      -DCMAKE_PREFIX_PATH=/opt/rocm \
      -DOPENMM_BUILD_HIP_LIB=ON -DOPENMM_BUILD_CUDA_LIB=OFF \
      -DOPENMM_BUILD_C_AND_FORTRAN_WRAPPERS=OFF \
      -DBUILD_TESTING=ON
    grep -E "OPENMM_BUILD_(HIP|OPENCL|CUDA|CPU)_LIB:" "$OMM_BUILD/CMakeCache.txt"
    ninja -C "$OMM_BUILD"
    ninja -C "$OMM_BUILD" install
    ninja -C "$OMM_BUILD" PythonInstall
  ) >"$LOG/2_openmm_build.log" 2>&1
  rc=$?
  nota "rc=$rc (log: $LOG/2_openmm_build.log)"
  grep -E "OPENMM_BUILD_(HIP|OPENCL|CUDA|CPU)_LIB:" "$OMM_BUILD/CMakeCache.txt" 2>/dev/null | sed 's/^/   /' | tee -a "$LOG/resumen.txt"
  [[ $rc != 0 ]] && tail -25 "$LOG/2_openmm_build.log"
fi

# ---------------------------------------------------------------- 3) OpenMM: prueba y benchmark
paso "3) OpenMM: testInstallation y benchmark.py"
if [[ -x $VENV/bin/python ]] && "$VENV/bin/python" -c "import openmm" 2>/dev/null; then
  export LD_LIBRARY_PATH="$OMM_PREFIX/lib:${LD_LIBRARY_PATH:-}"
  export OPENMM_PLUGIN_DIR="$OMM_PREFIX/lib/plugins"
  "$VENV/bin/python" -m openmm.testInstallation >"$LOG/3_testInstallation.log" 2>&1
  sed 's/^/   /' "$LOG/3_testInstallation.log" | tee -a "$LOG/resumen.txt"

  WORK="$HERE/openmm-bench"; mkdir -p "$WORK"
  cp "$OMM_SRC"/examples/benchmarks/*.pdb "$OMM_SRC/examples/benchmarks/benchmark.py" "$WORK/"
  cd "$WORK"
  TESTS="pme,apoa1pme,amber20-cellulose,amber20-stmv"
  # La primera corrida descarga la suite Amber20 (~cientos de MB) en esta carpeta.
  for hwq in default 2; do
    for pmestream in on off; do
      extra=""; [[ $pmestream == off ]] && extra="--disable-pme-stream"
      tag="HIP_hwq${hwq}_pmestream${pmestream}"
      if [[ $hwq == default ]]; then envc=(env -u GPU_MAX_HW_QUEUES); else envc=(env GPU_MAX_HW_QUEUES=$hwq); fi
      "${envc[@]}" "$VENV/bin/python" benchmark.py --platform=HIP --test=$TESTS --seconds=30 \
        --precision=single --style=table $extra --outfile="$LOG/3_${tag}.json" >"$LOG/3_${tag}.log" 2>&1
      nota "$tag:"; grep -E "^(pme|apoa1pme|amber20)|Error|error" "$LOG/3_${tag}.log" | sed 's/^/     /' | tee -a "$LOG/resumen.txt"
    done
  done
  if "$VENV/bin/python" -c "import openmm as m; [m.Platform.getPlatformByName('OpenCL')]" 2>/dev/null; then
    "$VENV/bin/python" benchmark.py --platform=OpenCL --test=$TESTS --seconds=30 --precision=single --style=table \
      --outfile="$LOG/3_OpenCL.json" >"$LOG/3_OpenCL.log" 2>&1
    nota "OpenCL:"; grep -E "^(pme|apoa1pme|amber20)|Error|error" "$LOG/3_OpenCL.log" | sed 's/^/     /' | tee -a "$LOG/resumen.txt"
  else
    nota "OpenCL no disponible en OpenMM (se salta)."
  fi
  cd "$HERE"
else
  nota "OpenMM no quedó importable: se salta el benchmark."
fi

# ---------------------------------------------------------------- 4) GROMACS fixed completo
paso "4) GROMACS: corrida completa con el build fixed (~15 h)"
PROFILE=full THREADS=8 REPS=2 BUILD_LABEL=fixed GMXRC="$HOME/gromacs-hip-fixed/bin/GMXRC" \
  "$HERE/run_gromacs_bench.sh" run 2>&1 | tee "$LOG/4_gromacs_fixed.log"
paso "Fin. Resumen en $LOG/resumen.txt"
