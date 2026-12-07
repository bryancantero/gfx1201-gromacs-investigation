// endk_repro: ¿quien consume un buffer después de un kernel ve TODAS las sumas atómicas que ese kernel
// hizo justo antes de terminar? (atómicas globales sin retorno como últimas instrucciones de cada wave,
// igual que las sumas de fuerza i de GROMACS al final del kernel NB en gfx1201)
//
// Cada paso, como en GROMACS con update en CPU:
//   memset(f) -> kernel productor (cálculo + 3 atomic_add_f32 de 1.0 al final) -> consumidor -> la CPU revisa
// Consumidores:
//   A = copia D2H en el MISMO stream y sincronización           (lo que hace GROMACS con las fuerzas)
//   B = copia D2H en OTRO stream, esperando un evento del productor
//   C = kernel en OTRO stream (evento) que copia f a otro buffer + copia D2H
// Modos del productor: 0 = sin espera al final (como el stock)   1 = s_wait_storecnt 0x0 al final (workaround)
// En paralelo (carga=1): 2 streams con tráfico de memoria y K-1 productores extra en otros buffers.
//
// Compilar: hipcc -O3 --offload-arch=gfx1201 endk_repro.hip -o endk_repro
// Uso:      ./endk_repro <modo 0|1> <consumidor A|B|C> [pasos=5000] [carga=1] [K=4] [natoms=3000]
// Código de salida: 0 = todo exacto, 2 = el consumidor vio sumas incompletas, 1 = error de HIP.
#include <hip/hip_runtime.h>
#include <algorithm>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <vector>

#define CHECK(x) do { hipError_t e_ = (x); if (e_ != hipSuccess) { \
  fprintf(stderr, "HIP error %s at %s:%d\n", hipGetErrorString(e_), __FILE__, __LINE__); exit(1); } } while (0)

constexpr int BLOCK = 256, BLOCKS = 256;

template<int MODE>
__global__ void __launch_bounds__(BLOCK) producer(float* f, int natoms, float* junk) {
  const int g = blockIdx.x * blockDim.x + threadIdx.x;
  // Trabajo de duración distinta por lane, para que las waves terminen escalonadas
  unsigned h = (unsigned)g * 2654435761u;
  int loops = 64 + ((h >> 24) & 255);
  float a = (float)(h & 1023) * 1e-3f, b = 1.0001f;
  for (int i = 0; i < loops; i++) a = fmaf(a, b, 1e-7f);
  if (a == 12345.0f) junk[0] = a;
  float x = 1.0f, y = 1.0f, z = 1.0f;
  asm volatile("" : "+v"(x), "+v"(y), "+v"(z));
  float* p = f + 3 * ((g / 4) % natoms);
  asm volatile(
    "global_atomic_add_f32 %0, %1, off scope:SCOPE_DEV\n\t"
    "global_atomic_add_f32 %0, %2, off offset:4 scope:SCOPE_DEV\n\t"
    "global_atomic_add_f32 %0, %3, off offset:8 scope:SCOPE_DEV"
    :: "v"(p), "v"(x), "v"(y), "v"(z) : "memory");
  if constexpr (MODE == 1) asm volatile("s_wait_storecnt 0x0" ::: "memory");
  // ... y la wave termina (s_endpgm) con las atómicas posiblemente en vuelo
}

__global__ void copyKernel(const float* src, float* dst, int n) {
  int i = blockIdx.x * blockDim.x + threadIdx.x;
  if (i < n) dst[i] = src[i];
}
__global__ void hog(const float4* a, float4* b, size_t n) {
  for (size_t i = blockIdx.x * (size_t)blockDim.x + threadIdx.x; i < n; i += (size_t)gridDim.x * blockDim.x) {
    float4 v = a[i]; v.x = v.x * 1.0001f + 1.f; v.y += 2.f; b[i] = v;
  }
}

int main(int argc, char** argv) {
  if (argc < 3) { fprintf(stderr, "uso: %s <modo 0|1> <A|B|C> [pasos] [carga] [K] [natoms]\n", argv[0]); return 1; }
  int mode = atoi(argv[1]); char cons = argv[2][0];
  int steps = argc > 3 ? atoi(argv[3]) : 5000;
  int load = argc > 4 ? atoi(argv[4]) : 1;
  int K = argc > 5 ? atoi(argv[5]) : 4;
  int natoms = argc > 6 ? atoi(argv[6]) : 3000;
  const int n = 3 * natoms;
  hipDeviceProp_t prop; CHECK(hipGetDeviceProperties(&prop, 0));

  std::vector<int> want(natoms, 0);
  for (int g = 0; g < BLOCKS * BLOCK; g++) want[(g / 4) % natoms]++;

  float *f, *f2, *junk; CHECK(hipMalloc(&f, n * 4)); CHECK(hipMalloc(&f2, n * 4)); CHECK(hipMalloc(&junk, 4));
  float* h; CHECK(hipHostMalloc(&h, n * 4));
  hipStream_t sP, sC; CHECK(hipStreamCreateWithFlags(&sP, hipStreamNonBlocking)); CHECK(hipStreamCreateWithFlags(&sC, hipStreamNonBlocking));
  hipEvent_t ev; CHECK(hipEventCreateWithFlags(&ev, hipEventDisableTiming));
  // carga en paralelo
  std::vector<hipStream_t> sx(std::max(0, K - 1)); std::vector<float*> fx(sx.size());
  for (size_t i = 0; i < sx.size(); i++) { CHECK(hipStreamCreateWithFlags(&sx[i], hipStreamNonBlocking)); CHECK(hipMalloc(&fx[i], n * 4)); }
  hipStream_t sh[2]; float4 *ha = nullptr, *hb = nullptr; const size_t HN = 16u << 20;
  if (load) {
    for (auto& s : sh) CHECK(hipStreamCreateWithFlags(&s, hipStreamNonBlocking));
    CHECK(hipMalloc(&ha, HN * 16)); CHECK(hipMalloc(&hb, HN * 16)); CHECK(hipMemset(ha, 0, HN * 16));
  }
  auto prod = [&](hipStream_t s, float* buf) {
    if (mode == 0) producer<0><<<BLOCKS, BLOCK, 0, s>>>(buf, natoms, junk);
    else           producer<1><<<BLOCKS, BLOCK, 0, s>>>(buf, natoms, junk);
  };

  long badSteps = 0, badCells = 0; double minDiff = 0, maxDiff = 0; int firstBad = -1;
  for (int st = 0; st < steps; st++) {
    if (load) {
      for (int k = 0; k < 2; k++) hog<<<256, 256, 0, sh[k]>>>(ha, hb, HN / 8);
      for (size_t i = 0; i < sx.size(); i++) { CHECK(hipMemsetAsync(fx[i], 0, n * 4, sx[i])); prod(sx[i], fx[i]); }
    }
    CHECK(hipMemsetAsync(f, 0, n * 4, sP));
    prod(sP, f);
    if (cons == 'A') {
      CHECK(hipMemcpyAsync(h, f, n * 4, hipMemcpyDeviceToHost, sP));
      CHECK(hipStreamSynchronize(sP));
    } else if (cons == 'B') {
      CHECK(hipEventRecord(ev, sP)); CHECK(hipStreamWaitEvent(sC, ev, 0));
      CHECK(hipMemcpyAsync(h, f, n * 4, hipMemcpyDeviceToHost, sC));
      CHECK(hipStreamSynchronize(sC));
    } else {
      CHECK(hipEventRecord(ev, sP)); CHECK(hipStreamWaitEvent(sC, ev, 0));
      copyKernel<<<(n + 255) / 256, 256, 0, sC>>>(f, f2, n);
      CHECK(hipMemcpyAsync(h, f2, n * 4, hipMemcpyDeviceToHost, sC));
      CHECK(hipStreamSynchronize(sC));
    }
    long bad = 0;
    for (int a = 0; a < natoms; a++)
      for (int c = 0; c < 3; c++) {
        double d = (double)h[3 * a + c] - want[a];
        if (d != 0) { bad++; minDiff = std::min(minDiff, d); maxDiff = std::max(maxDiff, d); }
      }
    if (bad) { badSteps++; badCells += bad; if (firstBad < 0) firstBad = st; }
    CHECK(hipStreamSynchronize(sP));
  }
  CHECK(hipDeviceSynchronize());
  printf("RESULT gpu=%s arch=%s mode=%d consumidor=%c steps=%d load=%d K=%d natoms=%d hwq=%s serialize_kernel=%s"
         " | bad_steps=%ld bad_cells=%ld diff_min=%.0f diff_max=%.0f primer_paso_malo=%d\n",
         prop.name, prop.gcnArchName, mode, cons, steps, load, K, natoms,
         getenv("GPU_MAX_HW_QUEUES") ? getenv("GPU_MAX_HW_QUEUES") : "default",
         getenv("AMD_SERIALIZE_KERNEL") ? getenv("AMD_SERIALIZE_KERNEL") : "-",
         badSteps, badCells, minDiff, maxDiff, firstBad);
  return badCells ? 2 : 0;
}
