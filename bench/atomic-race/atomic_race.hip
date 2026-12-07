// atomic_race: ¿la suma atómica FP32 de gfx1201 da resultados EXACTOS con trabajo concurrente?
//
// Hace un "spread" estilo PME (orden 4: cada átomo suma 4x4x4 = 64 valores en una malla 3D
// periódica, átomos ordenados por celda como en GROMACS), pero con valores ENTEROS pequeños
// (1..4). Como todas las sumas parciales son enteros < 2^24, la suma en float es exacta en
// cualquier orden: si una celda no da el valor esperado, la atómica perdió o duplicó una suma.
// El chequeo se hace en la GPU, después de cada spread, contra una referencia entera calculada
// en la CPU.
//
// Métodos:  native = atomicAdd(float) nativo (global_atomic_add_f32, lo que usa GROMACS stock)
//           cas    = bucle atomicCAS de 32 bits (parche CAS)
//           int32  = atomicAdd entero (lo que usa el parche de punto fijo)
// Modos:    solo   = 1 stream, sin nada más corriendo
//           conc   = K streams, cada uno con su malla, en paralelo + copias H2D/D2H + kernel "ocupado"
//                    (imita GROMACS: PME, no enlazadas y copias al mismo tiempo)
//           shared = K streams sumando sobre LA MISMA malla en paralelo + copias + kernel ocupado
//
// Compilar: hipcc -O3 --offload-arch=gfx1101 --offload-arch=gfx1201 atomic_race.hip -o atomic_race
// Uso:      ./atomic_race <native|cas|int32> <solo|conc|shared> [streams=4] [iters=1000]
//                         [natoms=48000] [nx=100] [ny=52] [nz=52]
// Salida:   una línea "RESULT ..." con iteraciones con error, celdas malas y diferencia máxima.
// Código de salida: 0 = todo exacto, 2 = hubo sumas erróneas, 1 = error de HIP.
#include <hip/hip_runtime.h>
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <random>
#include <vector>

#define CHECK(x) do { hipError_t e_ = (x); if (e_ != hipSuccess) { \
  fprintf(stderr, "HIP error %s at %s:%d\n", hipGetErrorString(e_), __FILE__, __LINE__); exit(1); } } while (0)

constexpr int ORDER = 4;
constexpr int PTS = ORDER * ORDER * ORDER;

struct Atom { int ix, iy, iz, q; };  // q en 1..3; valor = q + ((i+j+k) & 1)  -> 1..4

__device__ __forceinline__ int cellAndValue(const Atom& a, int t, int nx, int ny, int nz, int& idx) {
  int i = t / (ORDER * ORDER), j = (t / ORDER) % ORDER, k = t % ORDER;
  int x = a.ix + i; if (x >= nx) x -= nx;
  int y = a.iy + j; if (y >= ny) y -= ny;
  int z = a.iz + k; if (z >= nz) z -= nz;
  idx = (x * ny + y) * nz + z;
  return a.q + ((i + j + k) & 1);
}

__device__ __forceinline__ void casAddF32(float* addr, float v) {
  unsigned int* p = reinterpret_cast<unsigned int*>(addr);
  unsigned int old = __hip_atomic_load(p, __ATOMIC_RELAXED, __HIP_MEMORY_SCOPE_AGENT), assumed;
  do {
    assumed = old;
    old = atomicCAS(p, assumed, __float_as_uint(__uint_as_float(assumed) + v));
  } while (assumed != old);
}

__global__ void spreadNative(const Atom* at, int n, float* g, int nx, int ny, int nz) {
  long t = blockIdx.x * (long)blockDim.x + threadIdx.x;
  if (t >= (long)n * PTS) return;
  int idx; int v = cellAndValue(at[t / PTS], t % PTS, nx, ny, nz, idx);
  unsafeAtomicAdd(&g[idx], (float)v);  // global_atomic_add_f32 (igual que GROMACS en gfx12)
}
__global__ void spreadCas(const Atom* at, int n, float* g, int nx, int ny, int nz) {
  long t = blockIdx.x * (long)blockDim.x + threadIdx.x;
  if (t >= (long)n * PTS) return;
  int idx; int v = cellAndValue(at[t / PTS], t % PTS, nx, ny, nz, idx);
  casAddF32(&g[idx], (float)v);
}
__global__ void spreadInt(const Atom* at, int n, int* g, int nx, int ny, int nz) {
  long t = blockIdx.x * (long)blockDim.x + threadIdx.x;
  if (t >= (long)n * PTS) return;
  int idx; int v = cellAndValue(at[t / PTS], t % PTS, nx, ny, nz, idx);
  atomicAdd(&g[idx], v);
}

// err[0] = celdas malas, err[1] = diferencia máxima (en milésimas), err[2] = iteraciones con error
__global__ void checkFloat(const float* g, const int* ref, int mult, int m, int* err, int* iterBad) {
  int i = blockIdx.x * blockDim.x + threadIdx.x;
  if (i >= m) return;
  float want = (float)(ref[i] * mult);
  if (g[i] != want) {
    atomicAdd(&err[0], 1);
    float d = fabsf(g[i] - want);
    atomicMax(&err[1], (int)fminf(d * 1000.f, 2.0e9f));
    atomicExch(iterBad, 1);
  }
}
__global__ void checkInt(const int* g, const int* ref, int mult, int m, int* err, int* iterBad) {
  int i = blockIdx.x * blockDim.x + threadIdx.x;
  if (i >= m) return;
  int want = ref[i] * mult;
  if (g[i] != want) {
    atomicAdd(&err[0], 1);
    atomicMax(&err[1], abs(g[i] - want) * 1000);
    atomicExch(iterBad, 1);
  }
}
__global__ void foldIter(int* iterBad, int* err) {  // cuenta la iteración y limpia la bandera
  if (*iterBad) { err[2] += 1; *iterBad = 0; }
}
// Kernel "ocupado": FMAs en registros, para tener otra cola trabajando a la vez
__global__ void busy(float* sink, int loops) {
  float a = threadIdx.x * 1e-3f, b = 1.0001f;
  for (int i = 0; i < loops; i++) a = fmaf(a, b, 1e-7f);
  if (a == 12345.f) sink[0] = a;
}

int main(int argc, char** argv) {
  if (argc < 3) {
    fprintf(stderr, "uso: %s <native|cas|int32> <solo|conc|shared> [streams] [iters] [natoms] [nx] [ny] [nz]\n", argv[0]);
    return 1;
  }
  const char* method = argv[1]; const char* mode = argv[2];
  int meth = !strcmp(method, "native") ? 0 : !strcmp(method, "cas") ? 1 : !strcmp(method, "int32") ? 2 : -1;
  int md = !strcmp(mode, "solo") ? 0 : !strcmp(mode, "conc") ? 1 : !strcmp(mode, "shared") ? 2 : -1;
  if (meth < 0 || md < 0) { fprintf(stderr, "método o modo desconocido\n"); return 1; }
  int K = argc > 3 ? atoi(argv[3]) : 4;
  int iters = argc > 4 ? atoi(argv[4]) : 1000;
  int n = argc > 5 ? atoi(argv[5]) : 48000;
  int nx = argc > 6 ? atoi(argv[6]) : 100, ny = argc > 7 ? atoi(argv[7]) : 52, nz = argc > 8 ? atoi(argv[8]) : 52;
  if (md == 0) K = 1;
  int m = nx * ny * nz;

  hipDeviceProp_t prop; CHECK(hipGetDeviceProperties(&prop, 0));
  const char* hwq = getenv("GPU_MAX_HW_QUEUES");
  const char* sk = getenv("AMD_SERIALIZE_KERNEL");
  const char* sc = getenv("AMD_SERIALIZE_COPY");

  // Átomos ordenados por celda y referencia entera exacta en la CPU
  std::mt19937 rng(4321);
  std::uniform_int_distribution<int> UX(0, nx - 1), UY(0, ny - 1), UZ(0, nz - 1);
  std::vector<Atom> h(n);
  for (int a = 0; a < n; a++) h[a] = {UX(rng), UY(rng), UZ(rng), 1 + (a % 3)};
  std::sort(h.begin(), h.end(), [](const Atom& A, const Atom& B) {
    if (A.ix / 4 != B.ix / 4) return A.ix / 4 < B.ix / 4;
    if (A.iy / 4 != B.iy / 4) return A.iy / 4 < B.iy / 4;
    return A.iz < B.iz; });
  std::vector<int> ref(m, 0);
  long maxcell = 0;
  for (const Atom& a : h)
    for (int t = 0; t < PTS; t++) {
      int i = t / 16, j = (t / 4) % 4, k = t % 4;
      int x = (a.ix + i) % nx, y = (a.iy + j) % ny, z = (a.iz + k) % nz;
      ref[(x * ny + y) * nz + z] += a.q + ((i + j + k) & 1);
    }
  for (int v : ref) maxcell = std::max<long>(maxcell, v);
  int mult = (md == 2) ? K : 1;
  if (maxcell * mult >= (1L << 24)) { fprintf(stderr, "valores demasiado grandes para suma exacta\n"); return 1; }

  Atom* dA; int* dRef;
  CHECK(hipMalloc(&dA, n * sizeof(Atom)));
  CHECK(hipMalloc(&dRef, m * sizeof(int)));
  CHECK(hipMemcpy(dA, h.data(), n * sizeof(Atom), hipMemcpyHostToDevice));
  CHECK(hipMemcpy(dRef, ref.data(), m * sizeof(int), hipMemcpyHostToDevice));

  int nGrids = (md == 2) ? 1 : K;
  std::vector<void*> grids(nGrids);
  size_t gbytes = (size_t)m * 4;
  for (auto& g : grids) CHECK(hipMalloc(&g, gbytes));
  int* dErr; CHECK(hipMalloc(&dErr, 3 * K * sizeof(int))); CHECK(hipMemset(dErr, 0, 3 * K * sizeof(int)));
  int* dFlag; CHECK(hipMalloc(&dFlag, K * sizeof(int))); CHECK(hipMemset(dFlag, 0, K * sizeof(int)));

  std::vector<hipStream_t> st(K);
  for (auto& s : st) CHECK(hipStreamCreateWithFlags(&s, hipStreamNonBlocking));
  std::vector<hipEvent_t> evDone(K); for (auto& e : evDone) CHECK(hipEventCreateWithFlags(&e, hipEventDisableTiming));
  hipEvent_t evClear; CHECK(hipEventCreateWithFlags(&evClear, hipEventDisableTiming));

  // Tráfico extra (modos conc y shared): copias H2D/D2H de 32 MB y un kernel ocupado
  hipStream_t sCopy = nullptr, sBusy = nullptr; void* hBuf = nullptr; void* dBuf = nullptr; float* dSink = nullptr;
  const size_t CB = 32u << 20;
  if (md != 0) {
    CHECK(hipStreamCreateWithFlags(&sCopy, hipStreamNonBlocking));
    CHECK(hipStreamCreateWithFlags(&sBusy, hipStreamNonBlocking));
    CHECK(hipHostMalloc(&hBuf, CB)); CHECK(hipMalloc(&dBuf, CB)); CHECK(hipMalloc(&dSink, 4));
    memset(hBuf, 1, CB);
  }

  const int B = 256;
  long threads = (long)n * PTS;
  int blocks = (int)((threads + B - 1) / B), gblocks = (m + B - 1) / B;

  hipEvent_t t0, t1; CHECK(hipEventCreate(&t0)); CHECK(hipEventCreate(&t1));
  CHECK(hipDeviceSynchronize());
  CHECK(hipEventRecord(t0, st[0]));
  for (int it = 0; it < iters; it++) {
    if (md != 0) {
      CHECK(hipMemcpyAsync(dBuf, hBuf, CB, hipMemcpyHostToDevice, sCopy));
      CHECK(hipMemcpyAsync(hBuf, dBuf, CB, hipMemcpyDeviceToHost, sCopy));
      busy<<<64, 256, 0, sBusy>>>(dSink, 100000);
    }
    if (md == 2) {  // una sola malla: stream 0 la limpia, todos suman, stream 0 revisa
      CHECK(hipMemsetAsync(grids[0], 0, gbytes, st[0]));
      CHECK(hipEventRecord(evClear, st[0]));
      for (int s = 0; s < K; s++) {
        if (s) CHECK(hipStreamWaitEvent(st[s], evClear, 0));
        if (meth == 0) spreadNative<<<blocks, B, 0, st[s]>>>(dA, n, (float*)grids[0], nx, ny, nz);
        if (meth == 1) spreadCas<<<blocks, B, 0, st[s]>>>(dA, n, (float*)grids[0], nx, ny, nz);
        if (meth == 2) spreadInt<<<blocks, B, 0, st[s]>>>(dA, n, (int*)grids[0], nx, ny, nz);
        CHECK(hipEventRecord(evDone[s], st[s]));
      }
      for (int s = 1; s < K; s++) CHECK(hipStreamWaitEvent(st[0], evDone[s], 0));
      if (meth == 2) checkInt<<<gblocks, B, 0, st[0]>>>((int*)grids[0], dRef, mult, m, dErr, dFlag);
      else checkFloat<<<gblocks, B, 0, st[0]>>>((float*)grids[0], dRef, mult, m, dErr, dFlag);
      foldIter<<<1, 1, 0, st[0]>>>(dFlag, dErr);
    } else {        // una malla por stream, todas en paralelo
      for (int s = 0; s < K; s++) {
        CHECK(hipMemsetAsync(grids[s], 0, gbytes, st[s]));
        if (meth == 0) spreadNative<<<blocks, B, 0, st[s]>>>(dA, n, (float*)grids[s], nx, ny, nz);
        if (meth == 1) spreadCas<<<blocks, B, 0, st[s]>>>(dA, n, (float*)grids[s], nx, ny, nz);
        if (meth == 2) spreadInt<<<blocks, B, 0, st[s]>>>(dA, n, (int*)grids[s], nx, ny, nz);
        if (meth == 2) checkInt<<<gblocks, B, 0, st[s]>>>((int*)grids[s], dRef, 1, m, dErr + 3 * s, dFlag + s);
        else checkFloat<<<gblocks, B, 0, st[s]>>>((float*)grids[s], dRef, 1, m, dErr + 3 * s, dFlag + s);
        foldIter<<<1, 1, 0, st[s]>>>(dFlag + s, dErr + 3 * s);
      }
    }
  }
  for (int s = 0; s < K; s++) CHECK(hipEventRecord(evDone[s], st[s]));
  for (int s = 1; s < K; s++) CHECK(hipStreamWaitEvent(st[0], evDone[s], 0));
  CHECK(hipEventRecord(t1, st[0]));
  CHECK(hipDeviceSynchronize());
  float ms; CHECK(hipEventElapsedTime(&ms, t0, t1));

  std::vector<int> err(3 * K);
  CHECK(hipMemcpy(err.data(), dErr, err.size() * sizeof(int), hipMemcpyDeviceToHost));
  long badCells = 0, badIters = 0; int maxd = 0;
  for (int s = 0; s < K; s++) { badCells += err[3 * s]; maxd = std::max(maxd, err[3 * s + 1]); badIters += err[3 * s + 2]; }
  long checks = (md == 2) ? iters : (long)iters * K;

  printf("RESULT gpu=%s arch=%s method=%s mode=%s streams=%d iters=%d natoms=%d grid=%dx%dx%d "
         "hwq=%s serialize_kernel=%s serialize_copy=%s | bad_iters=%ld/%ld bad_cells=%ld max_diff=%.3f | %.1f ms\n",
         prop.name, prop.gcnArchName, method, mode, K, iters, n, nx, ny, nz,
         hwq ? hwq : "default", sk ? sk : "-", sc ? sc : "-", badIters, checks, badCells, maxd / 1000.0, ms);
  return badCells ? 2 : 0;
}
