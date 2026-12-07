#!/usr/bin/env bash
# Aplica el parche de punto fijo, compila ~/gromacs-hip-fixed y compara la energía de PME
# (Coul. recip.) contra el build cas en el paso 0, más una prueba rápida de velocidad.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BENCH="$(cd "$HERE/.." && pwd)"
SRC="$HOME/Downloads/gromacs-4947-cas"
DST="$HOME/Downloads/gromacs-4947-fixed"
PREFIX="$HOME/gromacs-hip-fixed"

if [[ ! -x $PREFIX/bin/gmx ]]; then
  [[ -d $DST ]] || bash "$HERE/apply_fixedpoint_patch.sh" "$SRC" "$DST"
  mkdir -p "$DST/build" && cd "$DST/build"
  cmake .. -G Ninja \
    -DGMX_GPU=HIP -DGMX_HIP_TARGET_ARCH="gfx1101,gfx1201" \
    -DGMX_ENABLE_AMD_RDNA_SUPPORT=ON \
    -DCMAKE_HIP_COMPILER=/opt/rocm/bin/amdclang++ \
    -DCMAKE_PREFIX_PATH=/opt/rocm -Dhip_DIR=/opt/rocm/lib/cmake/hip \
    -DGMX_FFT_LIBRARY=fftw3 -DGMX_GPU_FFT_LIBRARY=VkFFT \
    -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$PREFIX"
  ninja && ninja install
fi

run_case() {  # $1=label $2=GMXRC $3=sistema $4=extra
  local wd; wd=$(mktemp -d)
  ( set +u; source "$2"; set -u
    cd "$wd" && GPU_MAX_HW_QUEUES=2 OMP_NUM_THREADS=8 gmx mdrun -s "$BENCH/tprs/$3.tpr" \
      -ntmpi 1 -ntomp 8 -pin on -nb gpu -pme gpu -update gpu -noconfout -cpt -1 $4 -g md.log ) >/dev/null 2>&1
  echo "$wd"
}

echo "=== 1) Exactitud: energías en el paso 0 (agua 48k) ==="
for b in cas fixed; do
  rc="$HOME/gromacs-hip-$b/bin/GMXRC"
  wd=$(run_case "$b" "$rc" water_pme_0048 "-nsteps 0 -notunepme")
  echo "--- build $b"
  awk '/Step.*Time/{f=1} f&&/Energies/{g=1} g' "$wd/md.log" | head -8
  rm -rf "$wd"
done
echo "(Coul. recip. y Potential deberían coincidir en ~5-6 cifras; LJ y Coulomb (SR) idénticos)"

echo
echo "=== 2) Velocidad (all_gpu, HWQ=2, 8 hilos, ~45 s cada una) ==="
for sys in water_pme_0012 water_pme_0048 water_pme_0384; do
  for b in cas fixed; do
    rc="$HOME/gromacs-hip-$b/bin/GMXRC"
    wd=$(run_case "$b" "$rc" "$sys" "-nsteps -1 -maxh 0.0125 -resethway -notunepme")
    printf '   %-16s %-6s %s ns/día\n' "$sys" "$b" "$(awk '/^Performance:/{print $2}' "$wd/md.log")"
    rm -rf "$wd"
  done
done
