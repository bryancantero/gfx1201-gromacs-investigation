// war_repro: ¿en gfx12 una atómica global sin retorno puede sumar un valor que se escribió en su
// registro de datos DESPUÉS de emitirla? Patrón copiado del ISA de GROMACS (reduceForceIAtomics):
//
//   global_atomic_add_f32 v[a:b], vX, off              scope:SCOPE_DEV
//   global_atomic_add_f32 v[a:b], vY, off offset:4     scope:SCOPE_DEV
//   global_atomic_add_f32 v[a:b], vZ, off offset:8     scope:SCOPE_DEV
//   ds_bpermute_b32 vX, ...   <- reescribe el registro de datos enseguida, sin s_wait_*
//
// Cada atómica debería sumar 1.0. El registro se reescribe con BIG (1024.0). Todos los valores son
// enteros pequeños: la suma en float es exacta. Si una atómica lee el registro tarde, suma 1024 en vez
// de 1 y la celda queda con un exceso múltiplo de 1023.
//
// (Modos 4-7 más abajo: secuencia de EXEC.)
// Modos:  0 = patrón de GROMACS (reescritura LDS sin espera)        <- el sospechoso
//         1 = igual, pero con s_wait_storecnt 0x0 antes de reescribir (el workaround)
//         2 = la LDS escribe en OTROS registros (control: no debe fallar)
//         3 = reescritura con VALU (v_mov_b32) sin espera
// Compilar: hipcc -O3 --offload-arch=gfx1201 war_repro.hip -o war_repro   (solo gfx12: usa sintaxis scope:)
// Uso:      ./war_repro <modo 0-3> [streams=4] [rondas=200] [lanemask=0] [carga=1] [natoms=3000]
//           lanemask=3 -> solo 1 de cada 4 lanes hace la suma (como GROMACS); carga=1 -> kernels de
//           tráfico de memoria en paralelo
// Código de salida: 0 = todo exacto, 2 = sumas erróneas, 1 = error de HIP.
#include <hip/hip_runtime.h>
#include <algorithm>
#include <cstdio>
#include <cstdlib>
#include <vector>

#define CHECK(x) do { hipError_t e_ = (x); if (e_ != hipSuccess) { \
  fprintf(stderr, "HIP error %s at %s:%d\n", hipGetErrorString(e_), __FILE__, __LINE__); exit(1); } } while (0)

constexpr int ITERS = 64, BLOCK = 256, BLOCKS = 256;
constexpr float BIG = 1024.0f;

__host__ __device__ __forceinline__ int atomOf(int g, int it, int natoms) { return (g / 4 + it * 13) % natoms; }

template<int MODE>
__global__ void __launch_bounds__(BLOCK) warKernel(float* f, int natoms, int lanemask) {
  const int g = blockIdx.x * blockDim.x + threadIdx.x;
  const int lane = threadIdx.x & 31;
  float big = BIG;
  int bperm = lane * 4;  // ds_bpermute identidad
  asm volatile("" : "+v"(big), "+v"(bperm));
  for (int it = 0; it < ITERS; it++) {
    float x = 1.0f, y = 1.0f, z = 1.0f;
    asm volatile("" : "+v"(x), "+v"(y), "+v"(z));  // que vivan en registros
    float* p = f + 3 * atomOf(g, it, natoms);
    if ((lane & lanemask) == 0) {
      if constexpr (MODE == 0) {
        asm volatile(
          "global_atomic_add_f32 %3, %0, off scope:SCOPE_DEV\n\t"
          "global_atomic_add_f32 %3, %1, off offset:4 scope:SCOPE_DEV\n\t"
          "global_atomic_add_f32 %3, %2, off offset:8 scope:SCOPE_DEV\n\t"
          "ds_bpermute_b32 %0, %5, %4\n\t"
          "ds_bpermute_b32 %1, %5, %4\n\t"
          "ds_bpermute_b32 %2, %5, %4\n\t"
          "s_wait_dscnt 0x0"
          : "+v"(x), "+v"(y), "+v"(z) : "v"(p), "v"(big), "v"(bperm) : "memory");
      } else if constexpr (MODE == 1) {
        asm volatile(
          "global_atomic_add_f32 %3, %0, off scope:SCOPE_DEV\n\t"
          "global_atomic_add_f32 %3, %1, off offset:4 scope:SCOPE_DEV\n\t"
          "global_atomic_add_f32 %3, %2, off offset:8 scope:SCOPE_DEV\n\t"
          "s_wait_storecnt 0x0\n\t"
          "ds_bpermute_b32 %0, %5, %4\n\t"
          "ds_bpermute_b32 %1, %5, %4\n\t"
          "ds_bpermute_b32 %2, %5, %4\n\t"
          "s_wait_dscnt 0x0"
          : "+v"(x), "+v"(y), "+v"(z) : "v"(p), "v"(big), "v"(bperm) : "memory");
      } else if constexpr (MODE == 2) {
        float t0, t1, t2;
        asm volatile(
          "global_atomic_add_f32 %6, %3, off scope:SCOPE_DEV\n\t"
          "global_atomic_add_f32 %6, %4, off offset:4 scope:SCOPE_DEV\n\t"
          "global_atomic_add_f32 %6, %5, off offset:8 scope:SCOPE_DEV\n\t"
          "ds_bpermute_b32 %0, %8, %7\n\t"
          "ds_bpermute_b32 %1, %8, %7\n\t"
          "ds_bpermute_b32 %2, %8, %7\n\t"
          "s_wait_dscnt 0x0"
          : "=&v"(t0), "=&v"(t1), "=&v"(t2) : "v"(x), "v"(y), "v"(z), "v"(p), "v"(big), "v"(bperm) : "memory");
        asm volatile("" :: "v"(t0), "v"(t1), "v"(t2));
      } else {
        asm volatile(
          "global_atomic_add_f32 %3, %0, off scope:SCOPE_DEV\n\t"
          "global_atomic_add_f32 %3, %1, off offset:4 scope:SCOPE_DEV\n\t"
          "global_atomic_add_f32 %3, %2, off offset:8 scope:SCOPE_DEV\n\t"
          "v_mov_b32 %0, %4\n\t"
          "v_mov_b32 %1, %4\n\t"
          "v_mov_b32 %2, %4"
          : "+v"(x), "+v"(y), "+v"(z) : "v"(p), "v"(big) : "memory");
      }
    }
  }
}


// Modos 4-7: la secuencia de EXEC exacta del ISA de GROMACS, escrita a mano:
//   v_cmp -> s_and_saveexec -> 3 x global_atomic_add_f32 -> [espera] -> s_or_b32 exec_lo (reactiva lanes)
// Los lanes INACTIVOS llevan BIG en sus registros: si la atómica usa la máscara ya ampliada, suman BIG.
//   4 = sin espera (como las sumas de fuerza i)      5 = s_wait_alu depctr_sa_sdst(0) (como las de fuerza j)
//   6 = s_wait_storecnt 0x0 (el workaround)          7 = 4 + ds_bpermute que reescribe los datos (secuencia completa)
template<int MODE>
__global__ void __launch_bounds__(BLOCK) execKernel(float* f, int natoms, int lanemask) {
  const int g = blockIdx.x * blockDim.x + threadIdx.x;
  const int lane = threadIdx.x & 31;
  float big = BIG; int bperm = lane * 4;
  const int act = ((lane & lanemask) == 0) ? 1 : 0;
  asm volatile("" : "+v"(big), "+v"(bperm));
  for (int it = 0; it < ITERS; it++) {
    float x = act ? 1.0f : BIG, y = x, z = x;
    asm volatile("" : "+v"(x), "+v"(y), "+v"(z));
    float* p = f + 3 * atomOf(g, it, natoms);
    unsigned cmp, saved;
#define EXEC_HEAD "v_cmp_ne_u32_e64 %0, 0, %5\n\ts_wait_alu depctr_va_sdst(0)\n\ts_and_saveexec_b32 %1, %0\n\t" \
                  "global_atomic_add_f32 %6, %2, off scope:SCOPE_DEV\n\t" \
                  "global_atomic_add_f32 %6, %3, off offset:4 scope:SCOPE_DEV\n\t" \
                  "global_atomic_add_f32 %6, %4, off offset:8 scope:SCOPE_DEV\n\t"
    if constexpr (MODE == 4)
      asm volatile(EXEC_HEAD "s_or_b32 exec_lo, exec_lo, %1"
                   : "=&s"(cmp), "=&s"(saved) : "v"(x), "v"(y), "v"(z), "v"(act), "v"(p) : "memory", "scc");
    else if constexpr (MODE == 5)
      asm volatile(EXEC_HEAD "s_wait_alu depctr_sa_sdst(0)\n\ts_or_b32 exec_lo, exec_lo, %1"
                   : "=&s"(cmp), "=&s"(saved) : "v"(x), "v"(y), "v"(z), "v"(act), "v"(p) : "memory", "scc");
    else if constexpr (MODE == 6)
      asm volatile(EXEC_HEAD "s_wait_storecnt 0x0\n\ts_or_b32 exec_lo, exec_lo, %1"
                   : "=&s"(cmp), "=&s"(saved) : "v"(x), "v"(y), "v"(z), "v"(act), "v"(p) : "memory", "scc");
    else if constexpr (MODE == 8)
      asm volatile("v_cmp_ne_u32_e64 %0, 0, %5\n\ts_wait_alu depctr_va_sdst(0)\n\ts_and_saveexec_b32 %1, %0\n\t"
                   "s_nop 7\n\ts_nop 7\n\ts_wait_alu depctr_sa_sdst(0)\n\t"
                   "global_atomic_add_f32 %6, %2, off scope:SCOPE_DEV\n\t"
                   "global_atomic_add_f32 %6, %3, off offset:4 scope:SCOPE_DEV\n\t"
                   "global_atomic_add_f32 %6, %4, off offset:8 scope:SCOPE_DEV\n\t"
                   "s_wait_storecnt 0x0\n\ts_or_b32 exec_lo, exec_lo, %1"
                   : "=&s"(cmp), "=&s"(saved) : "v"(x), "v"(y), "v"(z), "v"(act), "v"(p) : "memory", "scc");
    else {
      asm volatile(EXEC_HEAD "s_or_b32 exec_lo, exec_lo, %1\n\t"
                   "ds_bpermute_b32 %2, %8, %7\n\tds_bpermute_b32 %3, %8, %7\n\tds_bpermute_b32 %4, %8, %7\n\ts_wait_dscnt 0x0"
                   : "=&s"(cmp), "=&s"(saved), "+v"(x), "+v"(y), "+v"(z) : "v"(act), "v"(p), "v"(big), "v"(bperm) : "memory", "scc");
    }
#undef EXEC_HEAD
  }
}

// Tráfico de memoria en paralelo (lectura/escritura en streaming + atómicas en otro buffer)
__global__ void hog(const float4* a, float4* b, size_t n, float* acc, int m) {
  for (size_t i = blockIdx.x * (size_t)blockDim.x + threadIdx.x; i < n; i += (size_t)gridDim.x * blockDim.x) {
    float4 v = a[i];
    v.x = v.x * 1.0001f + 1.f; v.y += 2.f; v.z -= 1.f; v.w *= 0.999f;
    b[i] = v;
    if ((i & 63) == 0) unsafeAtomicAdd(&acc[(i >> 6) % m], 1.0f);
  }
}

int main(int argc, char** argv) {
  if (argc < 2) { fprintf(stderr, "uso: %s <modo 0-3> [streams] [rondas] [lanemask] [carga] [natoms]\n", argv[0]); return 1; }
  int mode = atoi(argv[1]);
  int K = argc > 2 ? atoi(argv[2]) : 4;
  int rounds = argc > 3 ? atoi(argv[3]) : 200;
  int lanemask = argc > 4 ? atoi(argv[4]) : 0;
  int load = argc > 5 ? atoi(argv[5]) : 1;
  int natoms = argc > 6 ? atoi(argv[6]) : 3000;
  hipDeviceProp_t prop; CHECK(hipGetDeviceProperties(&prop, 0));

  // Referencia exacta: cuántas sumas recibe cada átomo por lanzamiento
  std::vector<long> perLaunch(natoms, 0);
  for (int g = 0; g < BLOCKS * BLOCK; g++)
    if (((g % BLOCK) & 31 & lanemask) == 0)
      for (int it = 0; it < ITERS; it++) perLaunch[atomOf(g, it, natoms)]++;
  long maxc = 0; for (long c : perLaunch) maxc = std::max(maxc, c);
  if (maxc * rounds >= (1L << 24)) { rounds = (int)(((1L << 24) - 1) / maxc); fprintf(stderr, "rondas ajustadas a %d\n", rounds); }

  std::vector<float*> buf(K); std::vector<hipStream_t> st(K);
  for (int s = 0; s < K; s++) {
    CHECK(hipMalloc(&buf[s], 3 * natoms * sizeof(float)));
    CHECK(hipMemset(buf[s], 0, 3 * natoms * sizeof(float)));
    CHECK(hipStreamCreateWithFlags(&st[s], hipStreamNonBlocking));
  }
  const size_t HN = 16u << 20;  // 16M float4 = 256 MB por buffer
  float4 *ha = nullptr, *hb = nullptr; float* hacc = nullptr; hipStream_t sh[2];
  if (load) {
    CHECK(hipMalloc(&ha, HN * sizeof(float4))); CHECK(hipMalloc(&hb, HN * sizeof(float4)));
    CHECK(hipMalloc(&hacc, 4096 * sizeof(float)));
    CHECK(hipMemset(ha, 0, HN * sizeof(float4)));
    for (auto& s : sh) CHECK(hipStreamCreateWithFlags(&s, hipStreamNonBlocking));
  }
  auto launch = [&](hipStream_t s, float* b) {
    switch (mode) {
      case 0: warKernel<0><<<BLOCKS, BLOCK, 0, s>>>(b, natoms, lanemask); break;
      case 1: warKernel<1><<<BLOCKS, BLOCK, 0, s>>>(b, natoms, lanemask); break;
      case 2: warKernel<2><<<BLOCKS, BLOCK, 0, s>>>(b, natoms, lanemask); break;
      case 3: warKernel<3><<<BLOCKS, BLOCK, 0, s>>>(b, natoms, lanemask); break;
      case 4: execKernel<4><<<BLOCKS, BLOCK, 0, s>>>(b, natoms, lanemask); break;
      case 5: execKernel<5><<<BLOCKS, BLOCK, 0, s>>>(b, natoms, lanemask); break;
      case 6: execKernel<6><<<BLOCKS, BLOCK, 0, s>>>(b, natoms, lanemask); break;
      case 7: execKernel<7><<<BLOCKS, BLOCK, 0, s>>>(b, natoms, lanemask); break;
      default: execKernel<8><<<BLOCKS, BLOCK, 0, s>>>(b, natoms, lanemask); break;
    }
  };
  hipEvent_t t0, t1; CHECK(hipEventCreate(&t0)); CHECK(hipEventCreate(&t1));
  CHECK(hipDeviceSynchronize()); CHECK(hipEventRecord(t0));
  for (int r = 0; r < rounds; r++) {
    if (load) for (int h = 0; h < 2; h++) hog<<<512, 256, 0, sh[h]>>>(ha, hb, HN, hacc, 4096);
    for (int s = 0; s < K; s++) launch(st[s], buf[s]);
  }
  CHECK(hipDeviceSynchronize()); CHECK(hipEventRecord(t1)); CHECK(hipEventSynchronize(t1));
  float ms; CHECK(hipEventElapsedTime(&ms, t0, t1));

  if (getenv("WAR_DEBUG")) {
    std::vector<float> d(3 * natoms);
    CHECK(hipMemcpy(d.data(), buf[0], d.size() * sizeof(float), hipMemcpyDeviceToHost));
    for (int a = 0; a < 4; a++)
      printf("DEBUG atom %d: esperado %.0f  obtenido x=%.0f y=%.0f z=%.0f\n", a, (double)perLaunch[a] * rounds, d[3*a], d[3*a+1], d[3*a+2]);
    double sw = 0, sg = 0; for (int a = 0; a < natoms; a++) { sw += 3.0 * perLaunch[a] * rounds; sg += d[3*a] + d[3*a+1] + d[3*a+2]; }
    printf("DEBUG total stream 0: esperado %.0f obtenido %.0f cociente %.5f\n", sw, sg, sg / sw);
  }
  long badCells = 0; double excess = 0; double expectedTotal = 0;
  std::vector<float> h(3 * natoms);
  for (int s = 0; s < K; s++) {
    CHECK(hipMemcpy(h.data(), buf[s], h.size() * sizeof(float), hipMemcpyDeviceToHost));
    for (int a = 0; a < natoms; a++)
      for (int c = 0; c < 3; c++) {
        double want = (double)perLaunch[a] * rounds, got = h[3 * a + c];
        expectedTotal += want;
        if (got != want) { badCells++; excess += got - want; }
      }
  }
  printf("RESULT gpu=%s arch=%s mode=%d streams=%d rounds=%d lanemask=%d load=%d natoms=%d hwq=%s serialize_kernel=%s"
         " | bad_cells=%ld excess=%.0f sumas_erroneas_est=%.1f lanes_inactivos_est=%.1f de %.0f | %.0f ms\n",
         prop.name, prop.gcnArchName, mode, K, rounds, lanemask, load, natoms,
         getenv("GPU_MAX_HW_QUEUES") ? getenv("GPU_MAX_HW_QUEUES") : "default",
         getenv("AMD_SERIALIZE_KERNEL") ? getenv("AMD_SERIALIZE_KERNEL") : "-",
         badCells, excess, excess / (BIG - 1.0f), excess / BIG, expectedTotal, ms);
  return badCells ? 2 : 0;
}
