// hsa_sk.c — hallazgos A y B con HSA/ROCr directo: sin HIP, sin OpenCL, sin CLR.
// El host escribe los paquetes AQL a mano en la cola y toca el doorbell; en ese camino no
// interviene ni el runtime ni el driver. Si A/B siguen apareciendo -> firmware (CP/MES) o la
// configuración de colas que hizo el driver al crearlas.
//
//   ./hsa_sk busy_gfx1201.co gap  : B — 300 kernels en UNA cola, con variantes:
//        barrera on/off, señal de fin en cada paquete o solo en el último, liberación de caché
//        a nivel SISTEMA o AGENTE. Hueco GPU medido con el reloj constante dentro del kernel.
//   ./hsa_sk busy_gfx1201.co lat  : A — kernels vacíos repartidos en Q colas HSA (1,2,3,4,8).
// Compilar: gcc -O2 hsa_sk.c -I/opt/rocm/include -L/opt/rocm/lib -Wl,-rpath,/opt/rocm/lib -lhsa-runtime64 -o hsa_sk
#include <hsa/hsa.h>
#include <hsa/hsa_ext_amd.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

#define CK(x) do { hsa_status_t s_ = (x); if (s_ != HSA_STATUS_SUCCESS) { const char* m_; hsa_status_string(s_, &m_); \
  fprintf(stderr, "HSA error %s (%d) en %s:%d\n", m_ ? m_ : "?", (int)s_, __FILE__, __LINE__); exit(1); } } while (0)

static hsa_agent_t gpu; static hsa_region_t karg_region; static int have_gpu = 0, have_karg = 0;
static uint64_t kobj; static uint32_t karg_size, group_size, priv_size;
static float* out; static uint64_t* ts;
static const double TICK_MHZ = 100.0;  // reloj constante de RDNA (wall clock 100 MHz, medido con HIP)

static hsa_status_t find_gpu(hsa_agent_t a, void* d) {
  hsa_device_type_t t; hsa_agent_get_info(a, HSA_AGENT_INFO_DEVICE, &t);
  if (t == HSA_DEVICE_TYPE_GPU && !have_gpu) { gpu = a; have_gpu = 1; }
  return HSA_STATUS_SUCCESS;
}
static hsa_status_t find_karg(hsa_region_t r, void* d) {
  hsa_region_segment_t seg; hsa_region_get_info(r, HSA_REGION_INFO_SEGMENT, &seg);
  if (seg != HSA_REGION_SEGMENT_GLOBAL) return HSA_STATUS_SUCCESS;
  uint32_t fl; hsa_region_get_info(r, HSA_REGION_INFO_GLOBAL_FLAGS, &fl);
  if ((fl & HSA_REGION_GLOBAL_FLAG_KERNARG) && !have_karg) { karg_region = r; have_karg = 1; }
  return HSA_STATUS_SUCCESS;
}
static double now_us(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e6 + t.tv_nsec * 1e-3; }
static int cmpd(const void* a, const void* b) { double x = *(const double*)a, y = *(const double*)b; return (x > y) - (x < y); }
static double pct(double* v, int n, double p) { qsort(v, n, sizeof(double), cmpd); return v[(int)(p * (n - 1))]; }

typedef struct { void* outp; int iters; int pad0; void* tsp; int k; int pad1; } args_t;  // offsets 0, 8, 16, 24

static void dispatch(hsa_queue_t* q, char* kargs, int iters, int k, int barrier, int scope, hsa_signal_t sig) {
  args_t* a = (args_t*)kargs;
  memset(kargs, 0, karg_size);
  a->outp = out; a->iters = iters; a->tsp = ts; a->k = k;
  uint64_t idx = hsa_queue_add_write_index_relaxed(q, 1);
  while (idx - hsa_queue_load_read_index_scacquire(q) >= q->size) {}
  hsa_kernel_dispatch_packet_t* p = (hsa_kernel_dispatch_packet_t*)q->base_address + (idx & (q->size - 1));
  memset((char*)p + 4, 0, sizeof(*p) - 4);
  p->workgroup_size_x = 64; p->workgroup_size_y = 1; p->workgroup_size_z = 1;
  p->grid_size_x = 64; p->grid_size_y = 1; p->grid_size_z = 1;
  p->kernel_object = kobj; p->kernarg_address = kargs;
  p->private_segment_size = priv_size; p->group_segment_size = group_size;
  p->completion_signal = sig;
  uint16_t header = (HSA_PACKET_TYPE_KERNEL_DISPATCH << HSA_PACKET_HEADER_TYPE) |
                    ((barrier ? 1 : 0) << HSA_PACKET_HEADER_BARRIER) |
                    (scope << HSA_PACKET_HEADER_SCACQUIRE_FENCE_SCOPE) |
                    (scope << HSA_PACKET_HEADER_SCRELEASE_FENCE_SCOPE);
  uint16_t setup = 1 << HSA_KERNEL_DISPATCH_PACKET_SETUP_DIMENSIONS;
  __atomic_store_n((uint32_t*)p, (uint32_t)header | ((uint32_t)setup << 16), __ATOMIC_RELEASE);
  hsa_signal_store_screlease(q->doorbell_signal, idx);
}

static void gaps_from_ts(int n, double* g, int* m, double* dur_med) {
  double* d = malloc(sizeof(double) * n); *m = 0;
  for (int k = 0; k < n; ++k) d[k] = ((double)ts[2 * k + 1] - (double)ts[2 * k]) / TICK_MHZ;
  for (int k = 6; k < n; ++k) g[(*m)++] = ((double)ts[2 * k] - (double)ts[2 * k - 1]) / TICK_MHZ;
  *dur_med = pct(d, n, 0.5); free(d);
}

static void run_gap(void) {
  const int n = 300;
  const int iters_list[] = {256, 1024, 1536, 2048, 4096, 8192, 16384};
  struct { const char* name; int barrier, every, scope; } V[] = {
    {"barrera+señal_cada+SISTEMA", 1, 1, HSA_FENCE_SCOPE_SYSTEM},
    {"barrera+señal_ultima+SISTEMA", 1, 0, HSA_FENCE_SCOPE_SYSTEM},
    {"barrera+señal_cada+AGENTE", 1, 1, HSA_FENCE_SCOPE_AGENT},
    {"barrera+señal_ultima+AGENTE", 1, 0, HSA_FENCE_SCOPE_AGENT},
    {"sin_barrera+señal_ultima+SISTEMA", 0, 0, HSA_FENCE_SCOPE_SYSTEM},
  };
  hsa_queue_t* q; CK(hsa_queue_create(gpu, 4096, HSA_QUEUE_TYPE_SINGLE, NULL, NULL, UINT32_MAX, UINT32_MAX, &q));
  char* kargs; CK(hsa_memory_allocate(karg_region, (size_t)n * ((karg_size + 63) & ~63u), (void**)&kargs));
  size_t kstride = (karg_size + 63) & ~63u;
  hsa_signal_t sig; CK(hsa_signal_create(1, 0, NULL, &sig));
  hsa_signal_t none = {0};
  double* g = malloc(sizeof(double) * n);
  printf("%-34s %6s %9s %10s %10s %10s %10s\n", "variante", "iters", "dur_us", "hueco_med", "hueco_p10", "hueco_p90", "host_us/k");
  for (int v = 0; v < 5; ++v)
    for (int ii = 0; ii < 7; ++ii) {
      int it = iters_list[ii];
      double best = 1e30, bd = 0, b10 = 0, b90 = 0, bh = 0;
      for (int rep = 0; rep < 3; ++rep) {
        memset(ts, 0, sizeof(uint64_t) * 2 * n);
        hsa_signal_store_screlease(sig, V[v].every ? n : 1);
        double t0 = now_us();
        for (int k = 0; k < n; ++k)
          dispatch(q, kargs + k * kstride, it, k, V[v].barrier, V[v].scope, (V[v].every || k == n - 1) ? sig : none);
        while (hsa_signal_wait_scacquire(sig, HSA_SIGNAL_CONDITION_EQ, 0, UINT64_MAX, HSA_WAIT_STATE_ACTIVE) != 0) {}
        double host = (now_us() - t0) / n;
        // sin barrera el último paquete puede terminar antes que otros: esperar a que se vacíe la cola
        while (hsa_queue_load_read_index_scacquire(q) < hsa_queue_load_write_index_scacquire(q)) {}
        usleep(2000);
        int m; double dm; gaps_from_ts(n, g, &m, &dm);
        double med = pct(g, m, 0.5);
        if (med < best) { best = med; bd = dm; b10 = pct(g, m, 0.1); b90 = pct(g, m, 0.9); bh = host; }
      }
      printf("%-34s %6d %9.2f %10.2f %10.2f %10.2f %10.2f\n", V[v].name, it, bd, best, b10, b90, bh);
      printf("HSAGAP,%s,%d,%.3f,%.3f,%.3f,%.3f,%.3f\n", V[v].name, it, bd, best, b10, b90, bh);
      fflush(stdout);
    }
  hsa_signal_destroy(sig); hsa_queue_destroy(q); free(g);
}

static void run_lat(void) {
  const int n = 2000, Qs[] = {1, 2, 3, 4, 8};
  hsa_queue_t* q[8];
  for (int i = 0; i < 8; ++i) CK(hsa_queue_create(gpu, 4096, HSA_QUEUE_TYPE_SINGLE, NULL, NULL, UINT32_MAX, UINT32_MAX, &q[i]));
  size_t kstride = (karg_size + 63) & ~63u;
  char* kargs; CK(hsa_memory_allocate(karg_region, (size_t)n * kstride, (void**)&kargs));
  hsa_signal_t sig; CK(hsa_signal_create(1, 0, NULL, &sig));
  hsa_signal_t none = {0};
  double* g = malloc(sizeof(double) * n); int* idx = malloc(sizeof(int) * n);
  printf("%3s %10s %10s %10s\n", "Q", "host_us/k", "hueco_med", "hueco_p90");
  for (int qi = 0; qi < 5; ++qi) {
    int Q = Qs[qi]; double best = 1e30, bg = 0, b90 = 0;
    for (int rep = 0; rep < 3; ++rep) {
      memset(ts, 0, sizeof(uint64_t) * 2 * n);
      hsa_signal_store_screlease(sig, Q);
      double t0 = now_us();
      for (int k = 0; k < n; ++k) {
        int last = (k >= n - Q);  // el último paquete de cada cola lleva la señal
        dispatch(q[k % Q], kargs + k * kstride, 0, k, 1, HSA_FENCE_SCOPE_SYSTEM, last ? sig : none);
      }
      while (hsa_signal_wait_scacquire(sig, HSA_SIGNAL_CONDITION_EQ, 0, UINT64_MAX, HSA_WAIT_STATE_ACTIVE) != 0) {}
      double host = (now_us() - t0) / n;
      usleep(2000);
      for (int k = 0; k < n; ++k) idx[k] = k;
      for (int a = 1; a < n; ++a) { int v = idx[a], b = a - 1; while (b >= 0 && ts[2 * idx[b]] > ts[2 * v]) { idx[b + 1] = idx[b]; --b; } idx[b + 1] = v; }
      int m = 0; uint64_t cur = ts[2 * idx[0] + 1];
      for (int a = 1; a < n; ++a) { int k = idx[a]; g[m++] = ((double)ts[2 * k] - (double)cur) / TICK_MHZ; if (ts[2 * k + 1] > cur) cur = ts[2 * k + 1]; }
      if (host < best) { best = host; bg = pct(g, m, 0.5); b90 = pct(g, m, 0.9); }
    }
    printf("%3d %10.2f %10.2f %10.2f\n", Q, best, bg, b90);
    printf("HSALAT,%d,%.3f,%.3f,%.3f\n", Q, best, bg, b90);
    fflush(stdout);
  }
  for (int i = 0; i < 8; ++i) hsa_queue_destroy(q[i]);
  hsa_signal_destroy(sig); free(g); free(idx);
}

int main(int argc, char** argv) {
  if (argc < 3) { fprintf(stderr, "uso: %s <codeobject.co> gap|lat\n", argv[0]); return 1; }
  CK(hsa_init());
  CK(hsa_iterate_agents(find_gpu, NULL));
  if (!have_gpu) { fprintf(stderr, "no hay GPU\n"); return 1; }
  CK(hsa_agent_iterate_regions(gpu, find_karg, NULL));
  if (!have_karg) { fprintf(stderr, "no hay región kernarg\n"); return 1; }
  char name[64] = {0}; hsa_agent_get_info(gpu, HSA_AGENT_INFO_NAME, name);
  uint32_t qmax = 0; hsa_agent_get_info(gpu, HSA_AGENT_INFO_QUEUES_MAX, &qmax);
  printf("HSA directo | %s | colas máx por agente %u | modo %s\n", name, qmax, argv[2]);

  int fd = open(argv[1], O_RDONLY); if (fd < 0) { perror(argv[1]); return 1; }
  hsa_code_object_reader_t rd; CK(hsa_code_object_reader_create_from_file(fd, &rd));
  hsa_executable_t ex; CK(hsa_executable_create_alt(HSA_PROFILE_FULL, HSA_DEFAULT_FLOAT_ROUNDING_MODE_DEFAULT, NULL, &ex));
  CK(hsa_executable_load_agent_code_object(ex, gpu, rd, NULL, NULL));
  CK(hsa_executable_freeze(ex, NULL));
  hsa_executable_symbol_t sym; CK(hsa_executable_get_symbol_by_name(ex, "busy.kd", &gpu, &sym));
  CK(hsa_executable_symbol_get_info(sym, HSA_EXECUTABLE_SYMBOL_INFO_KERNEL_OBJECT, &kobj));
  CK(hsa_executable_symbol_get_info(sym, HSA_EXECUTABLE_SYMBOL_INFO_KERNEL_KERNARG_SEGMENT_SIZE, &karg_size));
  CK(hsa_executable_symbol_get_info(sym, HSA_EXECUTABLE_SYMBOL_INFO_KERNEL_GROUP_SEGMENT_SIZE, &group_size));
  CK(hsa_executable_symbol_get_info(sym, HSA_EXECUTABLE_SYMBOL_INFO_KERNEL_PRIVATE_SEGMENT_SIZE, &priv_size));
  if (karg_size < sizeof(args_t)) karg_size = sizeof(args_t);
  printf("kernarg %u B, group %u B, private %u B\n", karg_size, group_size, priv_size);

  CK(hsa_memory_allocate(karg_region, sizeof(float) * 64 * 64, (void**)&out));
  CK(hsa_memory_allocate(karg_region, sizeof(uint64_t) * 2 * 4000, (void**)&ts));
  { // calentamiento
    hsa_queue_t* q; CK(hsa_queue_create(gpu, 64, HSA_QUEUE_TYPE_SINGLE, NULL, NULL, UINT32_MAX, UINT32_MAX, &q));
    char* ka; CK(hsa_memory_allocate(karg_region, (karg_size + 63) & ~63u, (void**)&ka));
    hsa_signal_t s; CK(hsa_signal_create(1, 0, NULL, &s));
    dispatch(q, ka, 100, 0, 1, HSA_FENCE_SCOPE_SYSTEM, s);
    while (hsa_signal_wait_scacquire(s, HSA_SIGNAL_CONDITION_EQ, 0, UINT64_MAX, HSA_WAIT_STATE_ACTIVE) != 0) {}
    hsa_signal_destroy(s); hsa_queue_destroy(q);
  }
  if (!strcmp(argv[2], "gap")) run_gap(); else run_lat();
  hsa_shut_down();
  return 0;
}
