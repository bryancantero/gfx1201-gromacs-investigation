// sk.hip — kernels pequeños, colas, energía (9070 XT / gfx12 vs 7800 XT / gfx11)
//
//  ./sk lat   : tiempo por kernel (host) lanzando N kernels seguidos en S streams,
//               con streams normales y con hipGraph, para kernels de distinta duración.
//               En la forma "tiny" (1 bloque) cada kernel anota su inicio y fin con el
//               reloj de pared de la GPU (wall_clock64) -> huecos REALES en la GPU entre
//               kernels. Si el host tarda mucho pero la GPU no tiene huecos, el costo está
//               en el envío (runtime); si la GPU tiene huecos, está en el despacho
//               (firmware MES / colas de hardware).
//  ./sk load  : carga sostenida con 1..4096 bloques (3 s cada una) para medir
//               potencia / reloj / GFLOPS por watt (el script de afuera lee la telemetría).
//
//  Salida: líneas CSV que empiezan con "LAT," o "LOAD," (el resto es texto para humanos).
#include <hip/hip_runtime.h>
#include <algorithm>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>

#define CK(x) do { hipError_t e_ = (x); if (e_ != hipSuccess) { \
  fprintf(stderr, "HIP error %s en %s:%d\n", hipGetErrorString(e_), __FILE__, __LINE__); exit(1); } } while (0)

using clk = std::chrono::steady_clock;
static double now_us() { return std::chrono::duration<double, std::micro>(clk::now().time_since_epoch()).count(); }
static double epoch_s() { return std::chrono::duration<double>(std::chrono::system_clock::now().time_since_epoch()).count(); }

// 8 cadenas FMA independientes por hilo: 16 FLOP por iteración
__global__ void busy(float* out, int iters, unsigned long long* ts, int k) {
  unsigned long long t0 = 0;
  if (ts && blockIdx.x == 0 && threadIdx.x == 0) t0 = wall_clock64();
  float a0 = threadIdx.x * 1e-7f, a1 = a0 + 1, a2 = a0 + 2, a3 = a0 + 3,
        a4 = a0 + 4, a5 = a0 + 5, a6 = a0 + 6, a7 = a0 + 7;
  const float b = 0.999999f, c = 1e-7f;
  for (int i = 0; i < iters; ++i) {
    a0 = fmaf(a0, b, c); a1 = fmaf(a1, b, c); a2 = fmaf(a2, b, c); a3 = fmaf(a3, b, c);
    a4 = fmaf(a4, b, c); a5 = fmaf(a5, b, c); a6 = fmaf(a6, b, c); a7 = fmaf(a7, b, c);
  }
  float s = a0 + a1 + a2 + a3 + a4 + a5 + a6 + a7;
  if (s == 1234.5678f) out[blockIdx.x * blockDim.x + threadIdx.x] = s;  // nunca pasa, evita que el compilador borre el lazo
  if (ts && blockIdx.x == 0 && threadIdx.x == 0) { ts[2 * k] = t0; ts[2 * k + 1] = wall_clock64(); }
}

struct Shape { const char* name; int blocks, threads; };

static float* g_out;
static double g_wclk_mhz;  // MHz del reloj de pared de la GPU

// duración de UN kernel medida en la GPU (eventos), mediana de 15
static double single_us(const Shape& sh, int iters) {
  hipEvent_t a, b; CK(hipEventCreate(&a)); CK(hipEventCreate(&b));
  std::vector<double> v;
  for (int r = 0; r < 18; ++r) {
    CK(hipEventRecord(a, 0));
    busy<<<sh.blocks, sh.threads>>>(g_out, iters, nullptr, 0);
    CK(hipEventRecord(b, 0)); CK(hipEventSynchronize(b));
    float ms; CK(hipEventElapsedTime(&ms, a, b));
    if (r >= 3) v.push_back(ms * 1000.0);
  }
  CK(hipEventDestroy(a)); CK(hipEventDestroy(b));
  std::sort(v.begin(), v.end());
  return v[v.size() / 2];
}

struct GapStats { double gpu_span_per_k_us, med_gap_us, p90_gap_us, busy_frac; };

static GapStats gaps(unsigned long long* hts, int n) {
  std::vector<std::pair<unsigned long long, unsigned long long>> k(n);
  for (int i = 0; i < n; ++i) k[i] = {hts[2 * i], hts[2 * i + 1]};
  std::sort(k.begin(), k.end());
  std::vector<double> g;
  double busy = 0; unsigned long long cur_end = k[0].second;
  busy += double(k[0].second - k[0].first);
  for (int i = 1; i < n; ++i) {
    g.push_back((double(k[i].first) - double(k[i - 1].second)) / g_wclk_mhz);
    // tiempo ocupado (unión de intervalos)
    if (k[i].first > cur_end) { busy += double(k[i].second - k[i].first); cur_end = k[i].second; }
    else if (k[i].second > cur_end) { busy += double(k[i].second - cur_end); cur_end = k[i].second; }
  }
  std::sort(g.begin(), g.end());
  double span = double(cur_end - k[0].first);
  return {span / g_wclk_mhz / n, g[g.size() / 2], g[size_t(g.size() * 0.9)], busy / span};
}

static void run_lat(const char* tag) {
  const Shape shapes[] = {{"tiny", 1, 64}, {"full", 4096, 256}};
  const int iters_list[] = {0, 16, 64, 256, 1024, 4096, 16384};
  const int streams_list[] = {1, 2, 3, 4, 8};
  std::vector<hipStream_t> st(8);
  for (auto& s : st) CK(hipStreamCreateWithFlags(&s, hipStreamNonBlocking));
  unsigned long long* dts; const int NMAX = 8000;
  CK(hipMalloc(&dts, sizeof(unsigned long long) * 2 * NMAX));
  std::vector<unsigned long long> hts(2 * NMAX);
  hipEvent_t fork; CK(hipEventCreateWithFlags(&fork, hipEventDisableTiming));
  std::vector<hipEvent_t> join(8);
  for (auto& e : join) CK(hipEventCreateWithFlags(&e, hipEventDisableTiming));

  printf("%-5s %6s %3s %-6s %9s %10s %10s %9s %9s %6s\n", "forma", "iters", "S", "metodo",
         "1kern_us", "host_us/k", "gpu_us/k", "hueco_med", "hueco_p90", "ocup");
  for (const auto& sh : shapes)
    for (int iters : iters_list) {
      double d1 = single_us(sh, iters);
      int n = int(std::min(5000.0, std::max(200.0, 150000.0 / std::max(d1, 2.0))));
      for (int S : streams_list)
        for (int method = 0; method < 2; ++method) {
          unsigned long long* tsp = (sh.blocks == 1) ? dts : nullptr;
          double best = 1e30;
          hipGraphExec_t gx = nullptr; hipGraph_t g = nullptr;
          if (method == 1) {
            CK(hipStreamBeginCapture(st[0], hipStreamCaptureModeGlobal));
            CK(hipEventRecord(fork, st[0]));
            for (int s = 1; s < S; ++s) CK(hipStreamWaitEvent(st[s], fork, 0));
            for (int i = 0; i < n; ++i) busy<<<sh.blocks, sh.threads, 0, st[i % S]>>>(g_out, iters, tsp, i);
            for (int s = 1; s < S; ++s) { CK(hipEventRecord(join[s], st[s])); CK(hipStreamWaitEvent(st[0], join[s], 0)); }
            CK(hipStreamEndCapture(st[0], &g));
            CK(hipGraphInstantiate(&gx, g, nullptr, nullptr, 0));
          }
          for (int rep = 0; rep < 3; ++rep) {
            CK(hipDeviceSynchronize());
            double t0 = now_us();
            if (method == 0) {
              for (int i = 0; i < n; ++i) busy<<<sh.blocks, sh.threads, 0, st[i % S]>>>(g_out, iters, tsp, i);
            } else {
              CK(hipGraphLaunch(gx, st[0]));
            }
            CK(hipDeviceSynchronize());
            best = std::min(best, (now_us() - t0) / n);
          }
          GapStats gs{-1, -1, -1, -1};
          if (tsp) {
            CK(hipMemcpy(hts.data(), dts, sizeof(unsigned long long) * 2 * n, hipMemcpyDeviceToHost));
            gs = gaps(hts.data(), n);
          }
          if (gx) { CK(hipGraphExecDestroy(gx)); CK(hipGraphDestroy(g)); }
          const char* m = method ? "graph" : "stream";
          printf("%-5s %6d %3d %-6s %9.2f %10.2f %10.2f %9.2f %9.2f %6.2f\n", sh.name, iters, S, m, d1, best,
                 gs.gpu_span_per_k_us, gs.med_gap_us, gs.p90_gap_us, gs.busy_frac);
          printf("LAT,%s,%s,%d,%d,%s,%d,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f\n", tag, sh.name, iters, S, m, n, d1, best,
                 gs.gpu_span_per_k_us, gs.med_gap_us, gs.p90_gap_us, gs.busy_frac);
          fflush(stdout);
        }
    }
  CK(hipFree(dts));
}

static void run_load(const char* tag) {
  const int blocks_list[] = {1, 4, 16, 32, 64, 128, 256, 512, 1024, 4096};
  const int iters = 20000;  // kernel largo; se relanza durante 3 s
  printf("%7s %10s %12s\n", "bloques", "kernels", "GFLOPS");
  for (int B : blocks_list) {
    CK(hipDeviceSynchronize());
    double e0 = epoch_s(), t0 = now_us(); long k = 0;
    while (now_us() - t0 < 3.0e6) {
      for (int j = 0; j < 8; ++j, ++k) busy<<<B, 256>>>(g_out, iters, nullptr, 0);
      CK(hipDeviceSynchronize());
    }
    double el = (now_us() - t0) * 1e-6, e1 = epoch_s();
    double gflops = double(k) * B * 256.0 * iters * 16.0 / el * 1e-9;
    printf("%7d %10ld %12.1f\n", B, k, gflops);
    printf("LOAD,%s,%d,%.3f,%.3f,%.1f\n", tag, B, e0, e1, gflops);
    fflush(stdout);
    // reposo corto para separar los tramos en la telemetría
    double r0 = now_us(); while (now_us() - r0 < 0.7e6) {}
  }
}

int main(int argc, char** argv) {
  const char* mode = argc > 1 ? argv[1] : "lat";
  const char* tag = argc > 2 ? argv[2] : "x";
  hipDeviceProp_t p; CK(hipGetDeviceProperties(&p, 0));
  int wclk_khz = 0; CK(hipDeviceGetAttribute(&wclk_khz, hipDeviceAttributeWallClockRate, 0));
  g_wclk_mhz = wclk_khz / 1000.0;
  const char* hwq = getenv("GPU_MAX_HW_QUEUES");
  printf("GPU %s (%s) | multiProcessorCount=%d | wall clock %.1f MHz | HWQ=%s | modo %s | tag %s\n", p.name,
         p.gcnArchName, p.multiProcessorCount, g_wclk_mhz, hwq ? hwq : "default", mode, tag);
  CK(hipMalloc(&g_out, sizeof(float) * 4096 * 256));
  busy<<<64, 64>>>(g_out, 100, nullptr, 0); CK(hipDeviceSynchronize());  // calentamiento
  if (!strcmp(mode, "lat")) run_lat(tag);
  else if (!strcmp(mode, "load")) run_load(tag);
  else { fprintf(stderr, "modo desconocido: %s (lat|load)\n", mode); return 1; }
  CK(hipFree(g_out));
  return 0;
}
