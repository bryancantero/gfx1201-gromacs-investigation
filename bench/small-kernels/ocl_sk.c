// ocl_sk.c — hallazgos A y B con OpenCL (otro runtime sobre la misma GPU), sin HIP.
// Si los efectos aparecen también aquí, el problema está debajo de HIP (firmware/driver).
//
//   ./ocl_sk gap <tag>  : B — 300 kernels en UNA cola en orden; hueco GPU entre kernels
//                         (timestamps de perfilado de OpenCL), barrido de duración y de bloques.
//   ./ocl_sk lat <tag>  : A — kernels repartidos en S colas (1,2,3,4,8): µs por kernel en el host
//                         (colas sin perfilado) y hueco GPU mediano (colas con perfilado).
// Compilar: gcc -O2 ocl_sk.c -lOpenCL -o ocl_sk
#define CL_TARGET_OPENCL_VERSION 200
#include <CL/cl.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#define CK(x) do { cl_int e_ = (x); if (e_ != CL_SUCCESS) { fprintf(stderr, "OpenCL error %d en %s:%d\n", e_, __FILE__, __LINE__); exit(1); } } while (0)

static const char* SRC =
"__kernel void busy(__global float* out, int iters) {\n"
"  float a0 = get_local_id(0) * 1e-7f, a1 = a0 + 1, a2 = a0 + 2, a3 = a0 + 3;\n"
"  for (int i = 0; i < iters; ++i) {\n"
"    a0 = fma(a0, 0.999999f, 1e-7f); a1 = fma(a1, 0.999999f, 1e-7f);\n"
"    a2 = fma(a2, 0.999999f, 1e-7f); a3 = fma(a3, 0.999999f, 1e-7f);\n"
"  }\n"
"  float s = a0 + a1 + a2 + a3;\n"
"  if (s == 1234.5678f) out[get_global_id(0)] = s;\n"
"}\n";

static cl_context ctx; static cl_device_id dev; static cl_kernel kern; static cl_mem out;

static double now_us(void) { struct timespec t; clock_gettime(CLOCK_MONOTONIC, &t); return t.tv_sec * 1e6 + t.tv_nsec * 1e-3; }
static int cmpd(const void* a, const void* b) { double x = *(const double*)a, y = *(const double*)b; return (x > y) - (x < y); }
static double pct(double* v, int n, double p) { qsort(v, n, sizeof(double), cmpd); int i = (int)(p * (n - 1)); return v[i]; }

static cl_command_queue mkq(int prof) {
  cl_queue_properties props[] = {CL_QUEUE_PROPERTIES, prof ? CL_QUEUE_PROFILING_ENABLE : 0, 0};
  cl_int e; cl_command_queue q = clCreateCommandQueueWithProperties(ctx, dev, props, &e); CK(e); return q;
}
static void launch(cl_command_queue q, int blocks, int iters, cl_event* ev) {
  size_t lsz = 64, gsz = (size_t)blocks * 64;
  CK(clSetKernelArg(kern, 1, sizeof(int), &iters));
  CK(clEnqueueNDRangeKernel(q, kern, 1, NULL, &gsz, &lsz, 0, NULL, ev));
}
static void times(cl_event e, cl_ulong* s, cl_ulong* f) {
  CK(clGetEventProfilingInfo(e, CL_PROFILING_COMMAND_START, sizeof(cl_ulong), s, NULL));
  CK(clGetEventProfilingInfo(e, CL_PROFILING_COMMAND_END, sizeof(cl_ulong), f, NULL));
}

// B: una cola en orden
static void run_gap(const char* tag) {
  const int blocks_list[] = {1, 64};
  const int iters_list[] = {256, 512, 1024, 1536, 2048, 3072, 4096, 8192, 16384};
  const int n = 300;
  cl_event ev[300]; cl_ulong s[300], f[300]; double g[300], d[300];
  cl_command_queue q = mkq(1);
  printf("%5s %6s %9s %10s %10s %10s\n", "bloq", "iters", "dur_us", "hueco_med", "hueco_p10", "hueco_p90");
  for (int bi = 0; bi < 2; ++bi)
    for (int ii = 0; ii < 9; ++ii) {
      int B = blocks_list[bi], it = iters_list[ii];
      double best = 1e30, bd = 0, b10 = 0, b90 = 0;
      for (int rep = 0; rep < 3; ++rep) {
        for (int k = 0; k < n; ++k) launch(q, B, it, &ev[k]);
        CK(clFinish(q));
        for (int k = 0; k < n; ++k) { times(ev[k], &s[k], &f[k]); clReleaseEvent(ev[k]); }
        int m = 0;
        for (int k = 0; k < n; ++k) d[k] = (f[k] - s[k]) / 1e3;
        for (int k = 6; k < n; ++k) g[m++] = ((double)s[k] - (double)f[k - 1]) / 1e3;
        double med = pct(g, m, 0.5);
        if (med < best) { best = med; bd = pct(d, n, 0.5); b10 = pct(g, m, 0.1); b90 = pct(g, m, 0.9); }
      }
      printf("%5d %6d %9.2f %10.2f %10.2f %10.2f\n", B, it, bd, best, b10, b90);
      printf("OCLGAP,%s,%d,%d,%.3f,%.3f,%.3f,%.3f\n", tag, B, it, bd, best, b10, b90);
      fflush(stdout);
    }
  clReleaseCommandQueue(q);
}

// A: S colas
static void run_lat(const char* tag) {
  const int S_list[] = {1, 2, 3, 4, 8};
  const int iters_list[] = {0, 1024};
  const int n = 2000;
  cl_command_queue qh[8], qp[8];
  for (int i = 0; i < 8; ++i) { qh[i] = mkq(0); qp[i] = mkq(1); }
  cl_event* ev = malloc(sizeof(cl_event) * n);
  cl_ulong* s = malloc(sizeof(cl_ulong) * n); cl_ulong* f = malloc(sizeof(cl_ulong) * n);
  double* g = malloc(sizeof(double) * n);
  printf("%3s %6s %10s %10s %10s\n", "S", "iters", "host_us/k", "hueco_med", "hueco_p90");
  for (int ii = 0; ii < 2; ++ii)
    for (int si = 0; si < 5; ++si) {
      int S = S_list[si], it = iters_list[ii];
      // 1) tiempo en el host, colas sin perfilado (mejor de 3)
      double best = 1e30;
      for (int rep = 0; rep < 3; ++rep) {
        for (int i = 0; i < S; ++i) CK(clFinish(qh[i]));
        double t0 = now_us();
        for (int k = 0; k < n; ++k) launch(qh[k % S], 1, it, NULL);
        for (int i = 0; i < S; ++i) CK(clFlush(qh[i]));
        for (int i = 0; i < S; ++i) CK(clFinish(qh[i]));
        double t = (now_us() - t0) / n; if (t < best) best = t;
      }
      // 2) huecos en la GPU, colas con perfilado (unión de intervalos ordenados por inicio)
      for (int k = 0; k < n; ++k) launch(qp[k % S], 1, it, &ev[k]);
      for (int i = 0; i < S; ++i) CK(clFinish(qp[i]));
      for (int k = 0; k < n; ++k) { times(ev[k], &s[k], &f[k]); clReleaseEvent(ev[k]); }
      // ordenar por inicio (inserción simple sobre índices)
      int* idx = malloc(sizeof(int) * n); for (int k = 0; k < n; ++k) idx[k] = k;
      for (int a = 1; a < n; ++a) { int v = idx[a], b = a - 1; while (b >= 0 && s[idx[b]] > s[v]) { idx[b + 1] = idx[b]; --b; } idx[b + 1] = v; }
      int m = 0; cl_ulong cur = f[idx[0]];
      for (int a = 1; a < n; ++a) { int k = idx[a]; g[m++] = ((double)s[k] - (double)cur) / 1e3; if (f[k] > cur) cur = f[k]; }
      free(idx);
      double gm = pct(g, m, 0.5), g90 = pct(g, m, 0.9);
      printf("%3d %6d %10.2f %10.2f %10.2f\n", S, it, best, gm, g90);
      printf("OCLLAT,%s,%d,%d,%.3f,%.3f,%.3f\n", tag, S, it, best, gm, g90);
      fflush(stdout);
    }
  for (int i = 0; i < 8; ++i) { clReleaseCommandQueue(qh[i]); clReleaseCommandQueue(qp[i]); }
  free(ev); free(s); free(f); free(g);
}

int main(int argc, char** argv) {
  const char* mode = argc > 1 ? argv[1] : "gap";
  const char* tag = argc > 2 ? argv[2] : "x";
  cl_platform_id plat; CK(clGetPlatformIDs(1, &plat, NULL));
  CK(clGetDeviceIDs(plat, CL_DEVICE_TYPE_GPU, 1, &dev, NULL));
  char name[256], ver[256]; clGetDeviceInfo(dev, CL_DEVICE_NAME, sizeof name, name, NULL);
  clGetDeviceInfo(dev, CL_DRIVER_VERSION, sizeof ver, ver, NULL);
  const char* hwq = getenv("GPU_MAX_HW_QUEUES");
  printf("OpenCL %s | driver %s | HWQ=%s | modo %s | tag %s\n", name, ver, hwq ? hwq : "default", mode, tag);
  cl_int e; ctx = clCreateContext(NULL, 1, &dev, NULL, NULL, &e); CK(e);
  cl_program p = clCreateProgramWithSource(ctx, 1, &SRC, NULL, &e); CK(e);
  if (clBuildProgram(p, 1, &dev, "-cl-std=CL2.0", NULL, NULL) != CL_SUCCESS) {
    char log[8192]; clGetProgramBuildInfo(p, dev, CL_PROGRAM_BUILD_LOG, sizeof log, log, NULL);
    fprintf(stderr, "build falló:\n%s\n", log); return 1;
  }
  kern = clCreateKernel(p, "busy", &e); CK(e);
  out = clCreateBuffer(ctx, CL_MEM_READ_WRITE, sizeof(float) * 64 * 64, NULL, &e); CK(e);
  CK(clSetKernelArg(kern, 0, sizeof(cl_mem), &out));
  { cl_command_queue q = mkq(0); launch(q, 64, 100, NULL); CK(clFinish(q)); clReleaseCommandQueue(q); }  // calentamiento
  if (!strcmp(mode, "gap")) run_gap(tag); else run_lat(tag);
  return 0;
}
