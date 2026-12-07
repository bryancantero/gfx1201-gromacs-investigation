// Microbenchmark: "spread" estilo PME con distintos tipos de suma atómica.
// Imita pmeSplineAndSpreadKernel de GROMACS (orden 4: cada átomo suma 4x4x4 = 64 valores
// sobre una malla 3D periódica en memoria global), con los átomos ordenados por posición
// como en GROMACS, para tener una contención parecida a la real.
//
// Métodos:
//   native  : atomicAdd(float) nativo (global_atomic_add_f32)
//   cas     : bucle atomicCAS de 32 bits (lo que hace el parche CAS)
//   int32   : punto fijo en int32 (atomicAdd entero) + conversión a float al final
//   int64   : punto fijo en int64 (atomicAdd de 64 bits, como OpenMM) + conversión
//
// Compilar: hipcc -O3 --offload-arch=gfx1101 --offload-arch=gfx1201 spread_atomic_bench.hip -o spread_atomic_bench
// Uso:      ./spread_atomic_bench [natoms=48000] [nx=100] [ny=52] [nz=52] [iters=200]
#include <hip/hip_runtime.h>
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <random>
#include <vector>

#define CHECK(x) do { hipError_t e = (x); if (e != hipSuccess) { \
  fprintf(stderr, "HIP error %s at %s:%d\n", hipGetErrorString(e), __FILE__, __LINE__); exit(1); } } while (0)

constexpr int ORDER = 4;
constexpr int PTS = ORDER * ORDER * ORDER;  // 64 puntos por átomo
constexpr double SCALE32 = 16777216.0;      // 2^24
constexpr double SCALE64 = 1099511627776.0; // 2^40

struct Atom { int ix, iy, iz; float q; float wx[ORDER], wy[ORDER], wz[ORDER]; };

__device__ __forceinline__ float pointValue(const Atom& a, int t, int& idx, int nx, int ny, int nz) {
  int i = t / (ORDER * ORDER), j = (t / ORDER) % ORDER, k = t % ORDER;
  int x = a.ix + i; if (x >= nx) x -= nx;
  int y = a.iy + j; if (y >= ny) y -= ny;
  int z = a.iz + k; if (z >= nz) z -= nz;
  idx = (x * ny + y) * nz + z;
  return a.q * a.wx[i] * a.wy[j] * a.wz[k];
}

__device__ __forceinline__ void casAddF32(float* addr, float v) {
  unsigned int* p = reinterpret_cast<unsigned int*>(addr);
  unsigned int old = __hip_atomic_load(p, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT), assumed;
  do {
    assumed = old;
    old = atomicCAS(p, assumed, __float_as_uint(__uint_as_float(assumed) + v));
  } while (assumed != old);
}

// Un hilo por (átomo, punto de la malla): 64 hilos consecutivos = un átomo, como en GROMACS
__global__ void spreadNative(const Atom* atoms, int n, float* grid, int nx, int ny, int nz) {
  long g = blockIdx.x * (long)blockDim.x + threadIdx.x;
  if (g >= (long)n * PTS) return;
  int idx; float v = pointValue(atoms[g / PTS], g % PTS, idx, nx, ny, nz);
  unsafeAtomicAdd(&grid[idx], v);  // fuerza la instrucción nativa también en gfx11
}
__global__ void spreadCas(const Atom* atoms, int n, float* grid, int nx, int ny, int nz) {
  long g = blockIdx.x * (long)blockDim.x + threadIdx.x;
  if (g >= (long)n * PTS) return;
  int idx; float v = pointValue(atoms[g / PTS], g % PTS, idx, nx, ny, nz);
  casAddF32(&grid[idx], v);
}
__global__ void spreadInt32(const Atom* atoms, int n, int* grid, int nx, int ny, int nz) {
  long g = blockIdx.x * (long)blockDim.x + threadIdx.x;
  if (g >= (long)n * PTS) return;
  int idx; float v = pointValue(atoms[g / PTS], g % PTS, idx, nx, ny, nz);
  atomicAdd(&grid[idx], __float2int_rn(v * (float)SCALE32));
}
__global__ void spreadInt64(const Atom* atoms, int n, unsigned long long* grid, int nx, int ny, int nz) {
  long g = blockIdx.x * (long)blockDim.x + threadIdx.x;
  if (g >= (long)n * PTS) return;
  int idx; float v = pointValue(atoms[g / PTS], g % PTS, idx, nx, ny, nz);
  long long iv = llrint((double)v * SCALE64);
  atomicAdd(&grid[idx], (unsigned long long)iv);
}
__global__ void toFloat32(const int* in, float* out, int m) {
  int i = blockIdx.x * blockDim.x + threadIdx.x;
  if (i < m) out[i] = (float)((double)in[i] / SCALE32);
}
__global__ void toFloat64(const unsigned long long* in, float* out, int m) {
  int i = blockIdx.x * blockDim.x + threadIdx.x;
  if (i < m) out[i] = (float)((double)(long long)in[i] / SCALE64);
}

int main(int argc, char** argv) {
  int n = argc > 1 ? atoi(argv[1]) : 48000;
  int nx = argc > 2 ? atoi(argv[2]) : 100, ny = argc > 3 ? atoi(argv[3]) : 52, nz = argc > 4 ? atoi(argv[4]) : 52;
  int iters = argc > 5 ? atoi(argv[5]) : 200;
  int m = nx * ny * nz;

  hipDeviceProp_t prop; CHECK(hipGetDeviceProperties(&prop, 0));
  printf("GPU: %s (%s) | átomos %d | malla %dx%dx%d (%d puntos) | %d iteraciones\n",
         prop.name, prop.gcnArchName, n, nx, ny, nz, m, iters);

  // Átomos aleatorios con cargas tipo agua (O -0.834, H +0.417) y pesos de spline realistas
  std::mt19937 rng(1234);
  std::uniform_real_distribution<float> U(0.f, 1.f);
  std::vector<Atom> h(n);
  for (int a = 0; a < n; a++) {
    float fx = U(rng) * nx, fy = U(rng) * ny, fz = U(rng) * nz;
    h[a].ix = (int)fx % nx; h[a].iy = (int)fy % ny; h[a].iz = (int)fz % nz;
    h[a].q = (a % 3 == 0) ? -0.834f : 0.417f;
    float t[3] = {fx - floorf(fx), fy - floorf(fy), fz - floorf(fz)};
    float* w[3] = {h[a].wx, h[a].wy, h[a].wz};
    for (int d = 0; d < 3; d++) {  // B-spline cúbica (orden 4)
      float u = t[d];
      w[d][0] = (1 - u) * (1 - u) * (1 - u) / 6.f;
      w[d][1] = (3 * u * u * u - 6 * u * u + 4) / 6.f;
      w[d][2] = (-3 * u * u * u + 3 * u * u + 3 * u + 1) / 6.f;
      w[d][3] = u * u * u / 6.f;
    }
  }
  // Ordenar por celda (x, y, z), como hace GROMACS con su lista de vecinos
  std::sort(h.begin(), h.end(), [](const Atom& A, const Atom& B) {
    if (A.ix / 4 != B.ix / 4) return A.ix / 4 < B.ix / 4;
    if (A.iy / 4 != B.iy / 4) return A.iy / 4 < B.iy / 4;
    return A.iz < B.iz; });

  Atom* dA; float* dF; int* dI; unsigned long long* dL; float* dOut;
  CHECK(hipMalloc(&dA, n * sizeof(Atom)));
  CHECK(hipMalloc(&dF, m * sizeof(float)));
  CHECK(hipMalloc(&dI, m * sizeof(int)));
  CHECK(hipMalloc(&dL, m * sizeof(unsigned long long)));
  CHECK(hipMalloc(&dOut, m * sizeof(float)));
  CHECK(hipMemcpy(dA, h.data(), n * sizeof(Atom), hipMemcpyHostToDevice));

  const int B = 256;
  long threads = (long)n * PTS;
  int blocks = (int)((threads + B - 1) / B), gblocks = (m + B - 1) / B;
  hipEvent_t e0, e1; CHECK(hipEventCreate(&e0)); CHECK(hipEventCreate(&e1));

  std::vector<float> ref(m), got(m);
  const char* names[] = {"native", "cas", "int32", "int64"};
  for (int method = 0; method < 4; method++) {
    auto once = [&]() {
      switch (method) {
        case 0: hipMemsetAsync(dF, 0, m * sizeof(float));
                spreadNative<<<blocks, B>>>(dA, n, dF, nx, ny, nz); break;
        case 1: hipMemsetAsync(dF, 0, m * sizeof(float));
                spreadCas<<<blocks, B>>>(dA, n, dF, nx, ny, nz); break;
        case 2: hipMemsetAsync(dI, 0, m * sizeof(int));
                spreadInt32<<<blocks, B>>>(dA, n, dI, nx, ny, nz);
                toFloat32<<<gblocks, B>>>(dI, dOut, m); break;
        case 3: hipMemsetAsync(dL, 0, m * sizeof(unsigned long long));
                spreadInt64<<<blocks, B>>>(dA, n, dL, nx, ny, nz);
                toFloat64<<<gblocks, B>>>(dL, dOut, m); break;
      }
    };
    for (int w = 0; w < 10; w++) once();          // calentamiento
    CHECK(hipDeviceSynchronize());
    CHECK(hipEventRecord(e0));
    for (int it = 0; it < iters; it++) once();
    CHECK(hipEventRecord(e1)); CHECK(hipEventSynchronize(e1));
    float ms; CHECK(hipEventElapsedTime(&ms, e0, e1));
    double us = 1000.0 * ms / iters;
    double gops = (double)threads / (us * 1e-6) / 1e9;

    CHECK(hipMemcpy(got.data(), method < 2 ? dF : dOut, m * sizeof(float), hipMemcpyDeviceToHost));
    if (method == 0) ref = got;
    double maxerr = 0, maxref = 0;
    for (int i = 0; i < m; i++) { maxerr = std::max(maxerr, (double)fabsf(got[i] - ref[i])); maxref = std::max(maxref, (double)fabsf(ref[i])); }
    printf("  %-7s %9.1f us por spread  %7.2f Gsumas/s   error máx vs native: %.2e (rel %.1e)\n",
           names[method], us, gops, maxerr, maxerr / (maxref > 0 ? maxref : 1));
  }
  printf("Referencia GROMACS (agua 48k en la 9070 XT, build cas): pmeSplineAndSpreadKernel ~456 us por paso.\n");
  return 0;
}
