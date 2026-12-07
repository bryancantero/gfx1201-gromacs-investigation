#!/usr/bin/env bash
# Crea una copia de GROMACS con el parche CAS para gfx1200/gfx1201.
# Uso: ./apply_cas_patch.sh [carpeta_origen] [carpeta_destino]
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="${1:-$HOME/Downloads/gromacs-4947-hip-feature-enablement}"
DST="${2:-$HOME/Downloads/gromacs-4947-cas}"
# CAS_ALL=1 -> variante que usa CAS también en memoria compartida (LDS)
HEADER="gmx_atomic_hip.h"; [[ ${CAS_ALL:-0} == 1 ]] && HEADER="gmx_atomic_hip_all.h"

[[ -d $SRC/src/gromacs ]] || { echo "No encuentro el código de GROMACS en $SRC"; exit 1; }
[[ -e $DST ]] && { echo "Ya existe $DST. Bórrala o elige otro destino."; exit 1; }

echo "1) Copiando $SRC -> $DST (sin la carpeta build)"
mkdir -p "$DST"
tar -C "$SRC" --exclude=./build -cf - . | tar -C "$DST" -xf -

echo "2) Agregando el header gmx_atomic_hip.h"
cp "$HERE/$HEADER" "$DST/src/gromacs/gpu_utils/gmx_atomic_hip.h"
echo "   (usando $HEADER)"

cd "$DST"
mapfile -t FILES < <(grep -rl "atomicAdd(" src/gromacs --include="*hip*" | grep -v gmx_atomic_hip.h)
echo "3) Archivos con atomicAdd: ${#FILES[@]}"

for f in "${FILES[@]}"; do
  before=$(grep -c '\batomicAdd(' "$f" || true)
  # Renombrar atomicAdd( -> gmxAtomicAdd( (incluye las sobrecargas de float3)
  sed -i -e 's/\batomicAdd(/gmxAtomicAdd(/g' \
         -e 's/^\([[:space:]]*#[[:space:]]*define[[:space:]]\+atomicFetchAdd[[:space:]]\+\)atomicAdd[[:space:]]*$/\1gmxAtomicAdd/' "$f"
  # Incluir el header antes del primer #include del archivo
  if ! grep -q 'gmx_atomic_hip.h' "$f"; then
    awk 'BEGIN{done=0} /^[[:space:]]*#[[:space:]]*include/ && !done {print "#include \"gromacs/gpu_utils/gmx_atomic_hip.h\""; done=1} {print}' \
      "$f" >"$f.tmp" && mv "$f.tmp" "$f"
  fi
  printf '   %-70s %3s llamadas\n' "$f" "$before"
done

echo "4) Comprobación: no debe quedar ningún 'atomicAdd(' sin renombrar fuera del header"
left=$(grep -rn '\batomicAdd(' "${FILES[@]}" || true)
if [[ -n $left ]]; then echo "$left"; else echo "   OK"; fi

echo "5) Prueba del header con el compilador (gfx1101 y gfx1201)"
cat >/tmp/cas_test.hip <<'EOF'
#include "gmx_atomic_hip.h"
__global__ void k(float* p, float v, int* q) { gmxAtomicAdd(p + (threadIdx.x & 3), v); gmxAtomicAdd(q, 1); }
EOF
for arch in gfx1101 gfx1201; do
  echo "   == $arch"
  /opt/rocm/bin/amdclang++ -x hip --offload-arch=$arch --cuda-device-only -O3 -S -munsafe-fp-atomics \
    -I "$DST/src/gromacs/gpu_utils" /tmp/cas_test.hip -o - 2>/dev/null \
    | grep -Eo 'global_atomic_[a-z_0-9]+' | sort | uniq -c | sed 's/^/     /' || true
done
echo
echo "Esperado: gfx1101 -> global_atomic_add_f32 (sin cambios); gfx1201 -> global_atomic_cmpswap_b32."
echo "Listo. Código parcheado en: $DST"
