// sk2.hip — Hallazgo B: hueco entre kernels seguidos en UN stream según duración y ocupación,
// y prueba de "mantener despierta" la GPU con un kernel que gira en otro stream.
//
//  ./sk2 <tag>
//  Para cada (bloques, iters): lanza N kernels en un solo stream. Cada bloque anota con
//  atomicMin/atomicMax el inicio más temprano y el fin más tardío del kernel (reloj de pared
//  de la GPU, 100 MHz). Hueco = inicio del kernel k+1 - fin del kernel k.
//  keepalive=1: antes de la secuencia se lanza en OTRO stream un kernel de 1 bloque que gira
//  (sin memoria) durante toda la medición. Si el hueco desaparece con keepalive, el retraso
//  viene de que la GPU (o parte de ella) entra en ahorro de energía entre kernels.
//  Salida: "GAP,tag,keepalive,bloques,iters,n,dur_med_us,hueco_med_us,hueco_p10_us,hueco_p90_us"
#include <hip/hip_runtime.h>
#include <algorithm>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <vector>

#define CK(x) do { hipError_t e_ = (x); if (e_ != hipSuccess) { \
  fprintf(stderr, "HIP error %s en %s:%d\n", hipGetErrorString(e_), __FILE__, __LINE__); exit(1); } } while (0)

__global__ void busy(float* out, int iters, unsigned long long* t0s, unsigned long long* t1s, int k) {
  if (threadIdx.x == 0) atomicMin(&t0s[k], (unsigned long long)wall_clock64());
  float a0 = threadIdx.x * 1e-7f, a1 = a0 + 1, a2 = a0 + 2, a3 = a0 + 3;
  const float b = 0.999999f, c = 1e-7f;
  for (int i = 0; i < iters; ++i) { a0 = fmaf(a0, b, c); a1 = fmaf(a1, b, c); a2 = fmaf(a2, b, c); a3 = fmaf(a3, b, c); }
  float s = a0 + a1 + a2 + a3;
  if (s == 1234.5678f) out[blockIdx.x * blockDim.x + threadIdx.x] = s;
  __syncthreads();
  if (threadIdx.x == 0) atomicMax(&t1s[k], (unsigned long long)wall_clock64());
}

// gira hasta que pasen 'ticks' del reloj de pared (no toca memoria)
__global__ void spin(unsigned long long ticks, float* out) {
  unsigned long long t0 = wall_clock64();
  float a = threadIdx.x;
  while (wall_clock64() - t0 < ticks) a = fmaf(a, 0.9999f, 1e-6f);
  if (a == 1234.5f) out[0] = a;
}

int main(int argc, char** argv) {
  const char* tag = argc > 1 ? argv[1] : "x";
  int wclk_khz; CK(hipDeviceGetAttribute(&wclk_khz, hipDeviceAttributeWallClockRate, 0));
  const double mhz = wclk_khz / 1000.0;
  hipDeviceProp_t p; CK(hipGetDeviceProperties(&p, 0));
  printf("GPU %s (%s) | wall clock %.0f MHz | tag %s\n", p.name, p.gcnArchName, mhz, tag);

  float* out; CK(hipMalloc(&out, sizeof(float) * 256 * 256));
  const int NMAX = 400;
  unsigned long long *t0s, *t1s;
  CK(hipMalloc(&t0s, 8 * NMAX)); CK(hipMalloc(&t1s, 8 * NMAX));
  std::vector<unsigned long long> h0(NMAX), h1(NMAX);
  hipStream_t s, sk;
  CK(hipStreamCreateWithFlags(&s, hipStreamNonBlocking));
  CK(hipStreamCreateWithFlags(&sk, hipStreamNonBlocking));
  busy<<<64, 64, 0, s>>>(out, 100, t0s, t1s, 0); CK(hipDeviceSynchronize());

  const int blocks_list[] = {1, 2, 8, 32, 64, 128};
  const int iters_list[] = {256, 512, 1024, 1536, 2048, 3072, 4096, 6144, 8192, 16384};
  printf("%4s %6s %6s %4s %9s %10s %10s %10s\n", "keep", "bloq", "iters", "n", "dur_us", "hueco_med", "hueco_p10", "hueco_p90");
  for (int keep = 0; keep < 2; ++keep)
    for (int B : blocks_list)
      for (int iters : iters_list) {
        const int n = 300;
        // 3 repeticiones; nos quedamos con la de hueco mediano más bajo
        double best_gap = 1e30, bdur = 0, bp10 = 0, bp90 = 0;
        for (int rep = 0; rep < 3; ++rep) {
          CK(hipMemset(t0s, 0xFF, 8 * NMAX)); CK(hipMemset(t1s, 0, 8 * NMAX));
          CK(hipDeviceSynchronize());
          if (keep) spin<<<1, 64, 0, sk>>>((unsigned long long)(mhz * 2.0e6), out);  // ~2 s, más que la secuencia
          for (int k = 0; k < n; ++k) busy<<<B, 64, 0, s>>>(out, iters, t0s, t1s, k);
          CK(hipStreamSynchronize(s));
          CK(hipMemcpy(h0.data(), t0s, 8 * n, hipMemcpyDeviceToHost));
          CK(hipMemcpy(h1.data(), t1s, 8 * n, hipMemcpyDeviceToHost));
          if (keep) CK(hipStreamSynchronize(sk));
          std::vector<double> g, d;
          for (int k = 0; k < n; ++k) {
            d.push_back((double(h1[k]) - double(h0[k])) / mhz);
            if (k > 5) g.push_back((double(h0[k]) - double(h1[k - 1])) / mhz);  // descarta el arranque
          }
          std::sort(g.begin(), g.end()); std::sort(d.begin(), d.end());
          double gm = g[g.size() / 2];
          if (gm < best_gap) { best_gap = gm; bdur = d[d.size() / 2]; bp10 = g[g.size() / 10]; bp90 = g[g.size() * 9 / 10]; }
        }
        printf("%4d %6d %6d %4d %9.2f %10.2f %10.2f %10.2f\n", keep, B, iters, n, bdur, best_gap, bp10, bp90);
        printf("GAP,%s,%d,%d,%d,%d,%.3f,%.3f,%.3f,%.3f\n", tag, keep, B, iters, n, bdur, best_gap, bp10, bp90);
        fflush(stdout);
      }
  return 0;
}
