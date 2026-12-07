// coord_race: ¿el spread de PME ve las coordenadas correctas cuando llegan del host en cada paso?
//
// Imita el ciclo de GROMACS con update en CPU, en una sola GPU:
//   CPU espera fuerzas y PME del paso anterior -> CPU escribe coordenadas nuevas en memoria pinned
//   -> copia H2D en el stream de "update" -> evento xReady
//   -> stream PME espera xReady: limpia malla, spread (índices calculados desde coordenadas float), chequeo
//   -> stream NB espera xReady: kernel que lee coordenadas y escribe fuerzas, copia D2H de fuerzas
// En el paso `it` todos los átomos se corren `it % nx` celdas en x (con vuelta periódica hecha en la CPU),
// así que la malla correcta es la de referencia corrida esas mismas celdas. Los valores son enteros
// pequeños: la suma en float es exacta. Detecta:
//   oob        = átomos con índice fuera de la malla (coordenadas basura: lo que daría "Page not present")
//   bad_cells  = celdas con valor distinto al esperado (coordenadas viejas o a medio copiar, o sumas malas)
//
// Compilar: hipcc -O3 --offload-arch=gfx1101 --offload-arch=gfx1201 coord_race.hip -o coord_race
// Uso:      ./coord_race [iters=5000] [natoms=3000] [nx=32] [ny=32] [nz=32] [nowait=0]
//           nowait=1 quita la espera de PME por la copia (control negativo: DEBE dar errores)
// Código de salida: 0 = todo correcto, 2 = errores, 1 = error de HIP.
#include <hip/hip_runtime.h>
#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <random>
#include <vector>

#define CHECK(x) do { hipError_t e_ = (x); if (e_ != hipSuccess) { \
  fprintf(stderr, "HIP error %s at %s:%d\n", hipGetErrorString(e_), __FILE__, __LINE__); exit(1); } } while (0)

constexpr int ORDER = 4, PTS = 64;
struct Coord { float x, y, z; int q; };

__global__ void spreadFromCoords(const Coord* c, int n, float* g, int nx, int ny, int nz, int* oob) {
  long t = blockIdx.x * (long)blockDim.x + threadIdx.x;
  if (t >= (long)n * PTS) return;
  Coord a = c[t / PTS];
  int ix = (int)floorf(a.x), iy = (int)floorf(a.y), iz = (int)floorf(a.z);
  if (!(ix >= 0 && ix < nx && iy >= 0 && iy < ny && iz >= 0 && iz < nz)) {  // también atrapa NaN
    if (t % PTS == 0) atomicAdd(oob, 1);
    return;
  }
  int p = t % PTS, i = p / 16, j = (p / 4) % 4, k = p % 4;
  int x = ix + i; if (x >= nx) x -= nx;
  int y = iy + j; if (y >= ny) y -= ny;
  int z = iz + k; if (z >= nz) z -= nz;
  unsafeAtomicAdd(&g[(x * ny + y) * nz + z], (float)(a.q + ((i + j + k) & 1)));  // global_atomic_add_f32
}
__global__ void checkShifted(const float* g, const int* ref, int shift, int nx, int ny, int nz, int* err, int* flag) {
  int c = blockIdx.x * blockDim.x + threadIdx.x;
  if (c >= nx * ny * nz) return;
  int X = c / (ny * nz), rest = c % (ny * nz);
  int X0 = X - shift; if (X0 < 0) X0 += nx;
  float want = (float)ref[X0 * ny * nz + rest];
  if (g[c] != want) { atomicAdd(&err[0], 1); atomicExch(flag, 1); }
}
__global__ void foldIter(int* flag, int* err) { if (*flag) { err[1] += 1; *flag = 0; } }
// "No enlazadas": lee las coordenadas y escribe una fuerza por átomo, con algo de trabajo
__global__ void nbKernel(const Coord* c, int n, float* f, int loops) {
  int i = blockIdx.x * blockDim.x + threadIdx.x;
  if (i >= n) return;
  float s = c[i].x + c[i].y + c[i].z;
  for (int k = 0; k < loops; k++) s = fmaf(s, 0.999f, 0.001f);
  f[i] = s;
}

int main(int argc, char** argv) {
  int iters = argc > 1 ? atoi(argv[1]) : 5000;
  int n = argc > 2 ? atoi(argv[2]) : 3000;
  int nx = argc > 3 ? atoi(argv[3]) : 32, ny = argc > 4 ? atoi(argv[4]) : 32, nz = argc > 5 ? atoi(argv[5]) : 32;
  int nowait = argc > 6 ? atoi(argv[6]) : 0;
  int m = nx * ny * nz;
  hipDeviceProp_t prop; CHECK(hipGetDeviceProperties(&prop, 0));
  const char* hwq = getenv("GPU_MAX_HW_QUEUES");
  const char* sk = getenv("AMD_SERIALIZE_KERNEL");
  const char* sc = getenv("AMD_SERIALIZE_COPY");

  // Posiciones base (celdas enteras), ordenadas por celda como en GROMACS; referencia exacta con shift 0
  std::mt19937 rng(777);
  std::uniform_int_distribution<int> UX(0, nx - 1), UY(0, ny - 1), UZ(0, nz - 1);
  struct Base { int x, y, z, q; };
  std::vector<Base> base(n);
  for (int a = 0; a < n; a++) base[a] = {UX(rng), UY(rng), UZ(rng), 1 + (a % 3)};
  std::sort(base.begin(), base.end(), [](const Base& A, const Base& B) {
    if (A.x / 4 != B.x / 4) return A.x / 4 < B.x / 4;
    if (A.y / 4 != B.y / 4) return A.y / 4 < B.y / 4;
    return A.z < B.z; });
  std::vector<int> ref(m, 0);
  for (const Base& a : base)
    for (int p = 0; p < PTS; p++) {
      int i = p / 16, j = (p / 4) % 4, k = p % 4;
      ref[(((a.x + i) % nx) * ny + (a.y + j) % ny) * nz + (a.z + k) % nz] += a.q + ((i + j + k) & 1);
    }

  Coord* hX; float* hF;
  CHECK(hipHostMalloc(&hX, n * sizeof(Coord)));
  CHECK(hipHostMalloc(&hF, n * sizeof(float)));
  Coord* dX; float* dF; float* dGrid; int* dRef; int* dErr; int* dFlag; int* dOob;
  CHECK(hipMalloc(&dX, n * sizeof(Coord))); CHECK(hipMalloc(&dF, n * sizeof(float)));
  CHECK(hipMalloc(&dGrid, m * sizeof(float))); CHECK(hipMalloc(&dRef, m * sizeof(int)));
  CHECK(hipMalloc(&dErr, 2 * sizeof(int))); CHECK(hipMalloc(&dFlag, sizeof(int))); CHECK(hipMalloc(&dOob, sizeof(int)));
  CHECK(hipMemcpy(dRef, ref.data(), m * sizeof(int), hipMemcpyHostToDevice));
  CHECK(hipMemset(dErr, 0, 2 * sizeof(int))); CHECK(hipMemset(dFlag, 0, sizeof(int))); CHECK(hipMemset(dOob, 0, sizeof(int)));

  hipStream_t sUpd, sPme, sNb;
  CHECK(hipStreamCreateWithFlags(&sUpd, hipStreamNonBlocking));
  CHECK(hipStreamCreateWithFlags(&sPme, hipStreamNonBlocking));
  CHECK(hipStreamCreateWithFlags(&sNb, hipStreamNonBlocking));
  hipEvent_t xReady, pmeDone, nbDone;
  CHECK(hipEventCreateWithFlags(&xReady, hipEventDisableTiming));
  CHECK(hipEventCreateWithFlags(&pmeDone, hipEventDisableTiming));
  CHECK(hipEventCreateWithFlags(&nbDone, hipEventDisableTiming));

  const int B = 256;
  int blocks = (int)(((long)n * PTS + B - 1) / B), gblocks = (m + B - 1) / B, nblocks = (n + B - 1) / B;
  bool firstIter = true;
  auto t0 = std::chrono::steady_clock::now();
  for (int it = 0; it < iters; it++) {
    if (!firstIter) {  // como GROMACS: la CPU espera fuerzas (NB) y PME antes de hacer el update
      CHECK(hipEventSynchronize(nbDone));
      CHECK(hipEventSynchronize(pmeDone));
    }
    firstIter = false;
    int s = it % nx;
    for (int a = 0; a < n; a++) {  // "update" en CPU: coordenadas nuevas en memoria pinned
      int x = base[a].x + s; if (x >= nx) x -= nx;
      hX[a] = {x + 0.5f, base[a].y + 0.5f, base[a].z + 0.5f, base[a].q};
    }
    CHECK(hipMemcpyAsync(dX, hX, n * sizeof(Coord), hipMemcpyHostToDevice, sUpd));
    CHECK(hipEventRecord(xReady, sUpd));

    if (!nowait) CHECK(hipStreamWaitEvent(sPme, xReady, 0));
    CHECK(hipMemsetAsync(dGrid, 0, m * sizeof(float), sPme));
    spreadFromCoords<<<blocks, B, 0, sPme>>>(dX, n, dGrid, nx, ny, nz, dOob);
    checkShifted<<<gblocks, B, 0, sPme>>>(dGrid, dRef, s, nx, ny, nz, dErr, dFlag);
    foldIter<<<1, 1, 0, sPme>>>(dFlag, dErr);
    CHECK(hipEventRecord(pmeDone, sPme));

    CHECK(hipStreamWaitEvent(sNb, xReady, 0));
    nbKernel<<<nblocks, B, 0, sNb>>>(dX, n, dF, 2000);
    CHECK(hipMemcpyAsync(hF, dF, n * sizeof(float), hipMemcpyDeviceToHost, sNb));
    CHECK(hipEventRecord(nbDone, sNb));
  }
  CHECK(hipDeviceSynchronize());
  double ms = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count();
  int err[2], oob;
  CHECK(hipMemcpy(err, dErr, sizeof(err), hipMemcpyDeviceToHost));
  CHECK(hipMemcpy(&oob, dOob, sizeof(int), hipMemcpyDeviceToHost));
  printf("RESULT gpu=%s arch=%s iters=%d natoms=%d grid=%dx%dx%d nowait=%d hwq=%s serialize_kernel=%s serialize_copy=%s"
         " | bad_iters=%d/%d bad_cells=%d oob=%d | %.1f us/paso\n",
         prop.name, prop.gcnArchName, iters, n, nx, ny, nz, nowait, hwq ? hwq : "default", sk ? sk : "-", sc ? sc : "-",
         err[1], iters, err[0], oob, 1000.0 * ms / iters);
  return (err[0] || oob) ? 2 : 0;
}
