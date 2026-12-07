/*
 * gmx_atomic_hip.h — parche CAS para RDNA 4 (gfx1200 / gfx1201)
 *
 * En gfx12, el compilador usa siempre la instrucción nativa global_atomic_add_f32
 * para atomicAdd(float*), con o sin -munsafe-fp-atomics, y esa instrucción es muy
 * lenta en la RX 9070 XT. Aquí la reemplazamos por un bucle atomicCAS SOLO cuando:
 *   - se compila para gfx1200/gfx1201, y
 *   - el puntero apunta a memoria global (las sumas en memoria compartida/LDS
 *     siguen usando la instrucción normal).
 * En cualquier otra arquitectura (p. ej. gfx1101, RX 7800 XT) es exactamente atomicAdd.
 */
#pragma once

#include <hip/hip_runtime.h>

__device__ __forceinline__ float gmxAtomicAdd(float* addr, float val)
{
#if defined(__gfx1200__) || defined(__gfx1201__)
    if (!__builtin_amdgcn_is_shared(reinterpret_cast<const void*>(addr)))
    {
        unsigned int* a       = reinterpret_cast<unsigned int*>(addr);
        unsigned int  old     = *reinterpret_cast<volatile unsigned int*>(a);
        unsigned int  assumed = 0;
        do
        {
            assumed = old;
            old     = atomicCAS(a, assumed, __float_as_uint(__uint_as_float(assumed) + val));
        } while (assumed != old);
        return __uint_as_float(old);
    }
    return atomicAdd(addr, val);
#else
    return atomicAdd(addr, val);
#endif
}

// Cualquier otro tipo (int, unsigned, double, ...): atomicAdd normal, sin cambios.
template<typename T, typename V>
__device__ __forceinline__ auto gmxAtomicAdd(T* addr, V val) -> decltype(atomicAdd(addr, val))
{
    return atomicAdd(addr, val);
}
