#!/usr/bin/env bash
# Validación del parche de punto fijo (build fixed) en la 9070 XT:
#  1) tests unitarios de PME de GROMACS (ewald-test) en los builds cas y fixed
#  2) deriva de la energía conservada en 1 ns de agua 48k (500 000 pasos), cas vs fixed
# Uso: ./validar.sh            (tests + deriva, ~20-30 min)
#      SOLO=tests ./validar.sh  o  SOLO=deriva ./validar.sh
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BENCH="$(cd "$HERE/.." && pwd)"
OUT="$HERE/validacion_$(date +%Y%m%d_%H%M)"
mkdir -p "$OUT"
SOLO="${SOLO:-todo}"

if [[ $SOLO == todo || $SOLO == tests ]]; then
  echo "=== 1) Tests unitarios de PME (ewald-test) ==="
  for b in cas fixed; do
    bd="$HOME/Downloads/gromacs-4947-$b/build"
    echo "--- build $b: compilando ewald-test (solo la primera vez tarda)"
    ( cd "$bd" && ninja ewald-test ) >"$OUT/ninja_ewald_$b.log" 2>&1 || { echo "   falló la compilación, ver $OUT/ninja_ewald_$b.log"; continue; }
    exe=$(find "$bd/bin" -maxdepth 1 -name 'ewald-test*' -type f | head -1)
    ( cd "$bd" && "$exe" --gtest_brief=1 ) >"$OUT/ewald_$b.log" 2>&1
    echo "   rc=$?  $(grep -E '^\[  PASSED  \]|^\[  FAILED  \]' "$OUT/ewald_$b.log" | head -3 | tr '\n' ' ')"
    grep -E '^\[  FAILED  \] [A-Za-z]' "$OUT/ewald_$b.log" | head -15 | sed 's/^/     /'
  done
  echo "(Si fixed falla los mismos tests que cas, no es culpa del parche.)"
fi

if [[ $SOLO == todo || $SOLO == deriva ]]; then
  echo
  echo "=== 2) Deriva de energía: agua 48k, 500 000 pasos (1 ns), all_gpu, HWQ=2 ==="
  for b in cas fixed; do
    wd="$OUT/deriva_$b"; mkdir -p "$wd"
    ( set +u; source "$HOME/gromacs-hip-$b/bin/GMXRC"; set -u
      cd "$wd" && GPU_MAX_HW_QUEUES=2 OMP_NUM_THREADS=8 gmx mdrun -s "$BENCH/tprs/water_pme_0048.tpr" \
        -ntmpi 1 -ntomp 8 -pin on -nb gpu -pme gpu -update gpu -nsteps 500000 -notunepme \
        -noconfout -cpt -1 -g md.log -e ener.edr ) >"$wd/stdout.txt" 2>&1
    printf '   %-6s %s | %s\n' "$b" \
      "$(grep -m1 'Conserved energy drift' "$wd/md.log" | sed 's/^ *//')" \
      "$(awk '/^Performance:/{print $2" ns/día"}' "$wd/md.log")"
    ( set +u; source "$HOME/gromacs-hip-$b/bin/GMXRC"; set -u
      printf 'Potential\nTemperature\nPressure\nConserved-En.\n0\n' | gmx energy -f "$wd/ener.edr" -o "$wd/energy.xvg" ) \
      >"$wd/energy.txt" 2>&1
    grep -E '^(Potential|Temperature|Pressure|Conserved)' "$wd/energy.txt" | sed 's/^/     /'
  done
  echo "(Las dos derivas deberían ser del mismo orden; Potential/Temperature promedio parecidos dentro del error.)"
fi
echo "Todo guardado en $OUT"
