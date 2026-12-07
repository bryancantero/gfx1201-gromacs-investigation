// Microbenchmark de latencia de lanzamiento de kernels en HIP (sin GROMACS).
// Para ROCm/TheRock #9297: mide cuánto cuesta lanzar un kernel VACÍO según
// GPU_MAX_HW_QUEUES, en patrones parecidos a los de GROMACS.
//
//  A) throughput 1 stream : N lanzamientos seguidos en un stream, una sola sincronización al final
//  B) ida y vuelta        : lanzar + hipStreamSynchronize, M veces (latencia completa)
//  C) 4 streams           : N lanzamientos repartidos en 4 streams (como los streams de GROMACS)
//  D) cadena con eventos  : stream1 kernel -> evento -> stream2 espera -> kernel -> evento -> stream1 ...
//                           (como la sincronización PME <-> no enlazadas), M iteraciones
//
// Compilar: hipcc -O2 --offload-arch=gfx1101 --offload-arch=gfx1201 launch_latency.hip -o launch_latency
// Uso: GPU_MAX_HW_QUEUES=2 ./launch_latency [N=100000] [M=10000]
#include <hip/hip_runtime.h>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <vector>

#define CHECK(x) do { hipError_t err_ = (x); if (err_ != hipSuccess) { \
  fprintf(stderr, "HIP error %s at %s:%d\n", hipGetErrorString(err_), __FILE__, __LINE__); exit(1); } } while (0)

__global__ void emptyKernel() {}

using clk = std::chrono::steady_clock;
static double usSince(clk::time_point t0) {
  return std::chrono::duration<double, std::micro>(clk::now() - t0).count();
}

int main(int argc, char** argv) {
  const int N = argc > 1 ? atoi(argv[1]) : 100000;
  const int M = argc > 2 ? atoi(argv[2]) : 10000;
  hipDeviceProp_t p; CHECK(hipGetDeviceProperties(&p, 0));
  const char* hwq = getenv("GPU_MAX_HW_QUEUES");
  printf("GPU: %s (%s) | GPU_MAX_HW_QUEUES=%s | N=%d M=%d\n", p.name, p.gcnArchName, hwq ? hwq : "default", N, M);

  std::vector<hipStream_t> s(4);
  for (auto& x : s) CHECK(hipStreamCreateWithFlags(&x, hipStreamNonBlocking));
  hipEvent_t ev[2];
  for (auto& e : ev) CHECK(hipEventCreateWithFlags(&e, hipEventDisableTiming));

  // calentamiento
  for (int i = 0; i < 2000; i++) emptyKernel<<<1, 32, 0, s[i % 4]>>>();
  CHECK(hipDeviceSynchronize());

  // A) throughput en un stream
  auto t0 = clk::now();
  for (int i = 0; i < N; i++) emptyKernel<<<1, 32, 0, s[0]>>>();
  CHECK(hipStreamSynchronize(s[0]));
  const double a = usSince(t0) / N;

  // B) ida y vuelta
  t0 = clk::now();
  for (int i = 0; i < M; i++) { emptyKernel<<<1, 32, 0, s[0]>>>(); CHECK(hipStreamSynchronize(s[0])); }
  const double b = usSince(t0) / M;

  // C) 4 streams, round-robin
  t0 = clk::now();
  for (int i = 0; i < N; i++) emptyKernel<<<1, 32, 0, s[i % 4]>>>();
  CHECK(hipDeviceSynchronize());
  const double c = usSince(t0) / N;

  // D) cadena entre 2 streams con eventos
  t0 = clk::now();
  for (int i = 0; i < M; i++) {
    const int from = i % 2, to = 1 - from;
    emptyKernel<<<1, 32, 0, s[from]>>>();
    CHECK(hipEventRecord(ev[from], s[from]));
    CHECK(hipStreamWaitEvent(s[to], ev[from], 0));
  }
  CHECK(hipDeviceSynchronize());
  const double d = usSince(t0) / M;

  printf("  A) 1 stream, seguidos    : %8.2f us por kernel\n", a);
  printf("  B) lanzar + sincronizar  : %8.2f us por kernel\n", b);
  printf("  C) 4 streams, seguidos   : %8.2f us por kernel\n", c);
  printf("  D) cadena 2 streams+evento: %8.2f us por eslabón\n", d);
  printf("CSV,%s,%s,%s,%.3f,%.3f,%.3f,%.3f\n", p.name, p.gcnArchName, hwq ? hwq : "default", a, b, c, d);
  return 0;
}
