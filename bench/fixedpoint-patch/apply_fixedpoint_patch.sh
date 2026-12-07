#!/usr/bin/env bash
# Parche "spread de PME en punto fijo" para RDNA 4 (gfx1200/gfx1201).
#
# En gfx12 las sumas atómicas FP32 en memoria global son muy lentas, y el spread de PME
# (pmeSplineAndSpreadKernel) hace millones por paso. Este parche, SOLO en código compilado
# para gfx12:
#   1. en el spread, cambia las sumas atómicas en float sobre la malla global por sumas
#      atómicas de ENTEROS en punto fijo (escala 2^23) sobre el mismo buffer;
#   2. después del spread (antes del halo exchange / FFT / copia a CPU), lanza un kernel
#      corto que convierte la malla de vuelta a float, en el mismo stream de PME.
# En gfx1101 y demás arquitecturas el spread queda idéntico y el kernel de conversión no
# hace nada.
#
# Uso: ./apply_fixedpoint_patch.sh [origen=~/Downloads/gromacs-4947-cas] [destino=~/Downloads/gromacs-4947-fixed]
set -euo pipefail
SRC="${1:-$HOME/Downloads/gromacs-4947-cas}"
DST="${2:-$HOME/Downloads/gromacs-4947-fixed}"
[[ -f $SRC/src/gromacs/ewald/pme_spread_hip.cpp ]] || { echo "No encuentro GROMACS en $SRC"; exit 1; }
[[ -e $DST ]] && { echo "Ya existe $DST. Bórrala o elige otro destino."; exit 1; }

echo "1) Copiando $SRC -> $DST (sin la carpeta build)"
mkdir -p "$DST"
tar -C "$SRC" --exclude=./build -cf - . | tar -C "$DST" -xf -

echo "2) Modificando pme_spread_hip.cpp y pme_gpu_internal.cpp"
python3 - "$DST/src/gromacs/ewald" <<'PYEOF'
import sys, pathlib
d = pathlib.Path(sys.argv[1])

def patch(path, old, new, count=1):
    s = path.read_text()
    n = s.count(old)
    if n != count:
        sys.exit(f"ERROR en {path.name}: esperaba {count} coincidencia(s) de:\n{old}\n...y encontré {n}")
    path.write_text(s.replace(old, new))

spread = d / "pme_spread_hip.cpp"
patch(spread, '#include "pme_gpu_types.h"\n', '''#include "pme_gpu_types.h"

#include "gromacs/gpu_utils/device_stream.h"

/* ---------------------------------------------------------------------------
 * Parche de punto fijo para gfx12 (RX 9070 XT): ver apply_fixedpoint_patch.sh.
 * Escala 2^23: |valor por punto de malla| < 256 sin desbordar int32; error de
 * cuantización ~6e-8 por contribución.
 * ------------------------------------------------------------------------- */
#if defined(__gfx1200__) || defined(__gfx1201__)
#    define GMX_PME_FIXED_POINT_SPREAD 1
#else
#    define GMX_PME_FIXED_POINT_SPREAD 0
#endif
static constexpr float c_pmeFixedPointScale    = 8388608.0F; // 2^23
static constexpr float c_pmeFixedPointInvScale = 1.0F / 8388608.0F;

__device__ __forceinline__ void pmeGridAtomicAdd(float* gm_address, const float value)
{
#if GMX_PME_FIXED_POINT_SPREAD
    atomicAdd(reinterpret_cast<int*>(gm_address), __float2int_rn(value * c_pmeFixedPointScale));
#else
    gmxAtomicAdd(gm_address, value);
#endif
}

__global__ void pmeFixedPointToFloatKernel(float* __restrict__ gm_grid, const int size)
{
#if GMX_PME_FIXED_POINT_SPREAD
    const int i = blockIdx.x * blockDim.x + threadIdx.x;
    if (i < size)
    {
        gm_grid[i] = static_cast<float>(__float_as_int(gm_grid[i])) * c_pmeFixedPointInvScale;
    }
#else
    (void)gm_grid;
    (void)size;
#endif
}

void pmeGpuHipFixedPointToFloat(float* d_grid, const int size, const DeviceStream& deviceStream)
{
    constexpr int blockSize = 256;
    const int     numBlocks = (size + blockSize - 1) / blockSize;
    hipLaunchKernelGGL(pmeFixedPointToFloatKernel, dim3(numBlocks), dim3(blockSize), 0,
                       deviceStream.stream(), d_grid, size);
}
''')
# Las dos sumas atómicas sobre la malla global (flush del tile LDS y camino directo)
patch(spread, "gmxAtomicAdd(gm_grid + gridIndexGlobal, val);",
              "pmeGridAtomicAdd(gm_grid + gridIndexGlobal, val);")
patch(spread, "gmxAtomicAdd(gm_grid + gridIndexGlobal, thetaX * Val);",
              "pmeGridAtomicAdd(gm_grid + gridIndexGlobal, thetaX * Val);")
# El assert de depuración lee la malla como float a mitad del spread: no aplica en punto fijo
patch(spread, "GMX_DEVICE_ASSERT(isfinite(gm_grid[gridIndexGlobal]));",
              "// (assert de isfinite sobre gm_grid quitado: la malla es entera durante el spread en gfx12)")

internal = d / "pme_gpu_internal.cpp"
patch(internal, "void pme_gpu_spread(PmeGpu*                        pmeGpu,",
'''#if GMX_GPU_HIP
// Definida en pme_spread_hip.cpp (parche de punto fijo para gfx12)
void pmeGpuHipFixedPointToFloat(float* d_grid, int size, const DeviceStream& deviceStream);
#endif

void pme_gpu_spread(PmeGpu*                        pmeGpu,''')
patch(internal, '''        pme_gpu_stop_timing(pmeGpu, timingId);
    }

    const auto& settings = pmeGpu->settings;

    // halo exchange''',
'''        pme_gpu_stop_timing(pmeGpu, timingId);
    }

#if GMX_GPU_HIP
    // Parche de punto fijo: en gfx12 el spread dejó la malla en enteros; convertir a float
    // antes del halo exchange, la FFT o la copia a CPU. En otras arquitecturas es un no-op.
    if (spreadCharges)
    {
        const int realGridSize = kernelParamsPtr->grid.realGridSizePadded[XX]
                                 * kernelParamsPtr->grid.realGridSizePadded[YY]
                                 * kernelParamsPtr->grid.realGridSizePadded[ZZ];
        for (int gridIndex = 0; gridIndex < pmeGpu->common->ngrids; gridIndex++)
        {
            pmeGpuHipFixedPointToFloat(kernelParamsPtr->grid.d_realGrid[gridIndex],
                                       realGridSize,
                                       pmeGpu->archSpecific->pmeStream_);
        }
    }
#endif

    const auto& settings = pmeGpu->settings;

    // halo exchange''')
print("   OK: 2 sumas atómicas cambiadas, kernel de conversión agregado y lanzado tras el spread")
PYEOF

echo "3) Comprobación rápida"
grep -n "pmeGridAtomicAdd(gm_grid" "$DST/src/gromacs/ewald/pme_spread_hip.cpp" | sed 's/^/   /'
grep -n "pmeGpuHipFixedPointToFloat" "$DST/src/gromacs/ewald/pme_gpu_internal.cpp" | sed 's/^/   /'
echo "Listo. Código parcheado en: $DST"
