// Kernel para hsa_sk: FMA en bucle; el hilo 0 del grupo 0 anota inicio y fin con el reloj
// constante de la GPU (100 MHz en RDNA). No usa argumentos implícitos (solo ids en registros).
#ifdef USE_SENDMSG
#define TS() __builtin_amdgcn_s_sendmsg_rtnl(0x83)   /* MSG_RTN_GET_REALTIME en gfx11+ */
#else
#define TS() __builtin_readsteadycounter()
#endif
__kernel void busy(__global float* out, int iters, __global ulong* ts, int k) {
  ulong t0 = TS();
  float a0 = get_local_id(0) * 1e-7f, a1 = a0 + 1, a2 = a0 + 2, a3 = a0 + 3;
  for (int i = 0; i < iters; ++i) {
    a0 = fma(a0, 0.999999f, 1e-7f); a1 = fma(a1, 0.999999f, 1e-7f);
    a2 = fma(a2, 0.999999f, 1e-7f); a3 = fma(a3, 0.999999f, 1e-7f);
  }
  float s = a0 + a1 + a2 + a3;
  if (s == 1234.5678f) out[get_group_id(0) * 64 + get_local_id(0)] = s;
  if (get_local_id(0) == 0 && get_group_id(0) == 0) {
    ts[2 * k] = t0;
    ts[2 * k + 1] = TS();
  }
}
