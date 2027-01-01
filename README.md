# RX 9070 XT (gfx1201) vs RX 7800 XT (gfx1101): GROMACS on ROCm

Out of the box, GROMACS (HIP) runs PME systems 2–3× slower on an RX 9070 XT (RDNA 4) than on an
RX 7800 XT (RDNA 3) in the same PC, and the stock build crashes intermittently on the 9070 XT.
This repo has the scripts, raw results, patches and reproducers behind the reports linked below.
**Full write-up with all tables: [REPORT.md](REPORT.md).** Articles in English and Spanish: [bryancantero.github.io](https://bryancantero.github.io).

## Findings in short

> **Correction, 30 Dec 2026.** Earlier versions said that one `s_wait_storecnt 0x0` after the three i-force
> atomics removes the crash (0/16). It does not: in later tests with a reduced GROMACS reproducer, 20/78 runs
> still failed with that wait. With a wait after **every** i-force atomic, 0/55 failed, and with a CAS loop 0/70.
> The failure also does not need a second compute queue: any work running at the same time as the kernel (a copy or
> another kernel) can trigger it, even with `GPU_MAX_HW_QUEUES=1`. Data: [ROCm/TheRock#10537](https://github.com/ROCm/TheRock/issues/10537).
>
> **CAS is not a complete fix in full GROMACS runs either.** With a CAS loop for every float atomic in nbnxm, benchMEM with
> update on the CPU and GPU buffer ops enabled still failed in 7/193 runs (3.6 %). Adding `GMX_GPU_DISABLE_BUFFER_OPS=1`
> gave 0/150. Data: [GROMACS #5853](https://gitlab.com/gromacs/gromacs/-/issues/5853#note_4467571088).

| # | Finding | Where it sits | Workaround |
|---|---|---|---|
| 1 | `atomicAdd(float)` on global memory always compiles to `global_atomic_add_f32` on gfx1201 and is ~11× slower than on gfx1101; PME spread takes 54.5 % of the GPU kernel time (water 48k, CAS build) | hardware / compiler | int32 fixed-point PME spread (gfx12 only): 1.5–1.95× over CAS, up to 1.34× faster than the 7800 XT |
| A | +11–15 µs per kernel with 3 or more hardware queues (gfx1201 only; HIP, OpenCL and raw HSA alike) | CP / MES firmware | `GPU_MAX_HW_QUEUES=2` |
| B | ~73–95 µs gap after kernels longer than ~16 µs on a queue with barrier packets (gfx1101: ~55 µs, only after ~87 µs kernels) | CP / MES firmware | none |
| Crash | Wrong forces from the 3 i-force `atomicAdd` in `reduceForceIAtomics` (nbnxm) when other work (a copy or another kernel) runs at the same time, even with a single compute queue → SETTLE failures, segfaults, PME memory faults. 7/8–8/8 runs vs 0/1512 on gfx1101 | gfx1201 atomics under concurrency | In a reduced reproducer: CAS loop 0/70, `s_wait_storecnt 0x0` after each atomic 0/55. One wait after all three is not enough (20/78 failed). In GROMACS with update on the CPU: CAS for all nbnxm float atomics plus `GMX_GPU_DISABLE_BUFFER_OPS=1`, 0/150 (7/193 failed without that variable) |

OpenMM 8.7, which already accumulates PME in fixed point and uses few streams, runs 1.26–1.49× faster
on the 9070 XT than on the 7800 XT.

## Articles with a DOI

Each record on Zenodo has the PDF in English and in Spanish.

- The RX 9070 XT sometimes adds the wrong value (crash): [10.5281/zenodo.25811268](https://doi.org/10.5281/zenodo.25811268), [web version](https://bryancantero.github.io/#atomicas)
- Adding with integers speeds up GROMACS on RDNA 4 (fixed-point PME spread): [10.5281/zenodo.25811629](https://doi.org/10.5281/zenodo.25811629), [web version](https://bryancantero.github.io/#pme)

## Reports

- GROMACS issue (crash): https://gitlab.com/gromacs/gromacs/-/issues/5853
- ROCm/TheRock (crash): https://github.com/ROCm/TheRock/issues/10537
- ROCm/TheRock (findings A and B): https://github.com/ROCm/TheRock/issues/10538
- ROCm/TheRock follow-ups: https://github.com/ROCm/TheRock/issues/9483 (float atomics), https://github.com/ROCm/TheRock/issues/9297 (queues)
- HIP runtime, default GPU_MAX_HW_QUEUES on gfx12: https://github.com/ROCm/rocm-systems/issues/17696
- drm/amd (MEC pipe layout, one-off MES hang): https://gitlab.freedesktop.org/drm/amd/-/issues/6267
- GROMACS merge request (fixed-point PME spread, open): https://gitlab.com/gromacs/gromacs/-/merge_requests/6598
- GROMACS forum thread: https://gromacs.bioexcel.eu/t/problems-installing-gromacs-2025-2-on-amd-9070xt-gpu-with-hip/12165

## Setup

Ryzen 7 5700X, B550 (PCIe 4.0 x16), Ubuntu 26.04, Linux 7.0.0-44 (in-tree amdgpu), ROCm 10.2
(HIP 7.17.26434, AMD clang 24.0.0git). GROMACS `4947-hip-feature-enablement` at `924b96a7`,
`-DGMX_HIP_TARGET_ARCH=gfx1101,gfx1201`, 8 OpenMP threads, `-pin on`, median of 2–3 runs.
Full environment table in [REPORT.md](REPORT.md#environment).

## Layout of `bench/`

Local paths, host names, hardware identifiers, desktop log lines and temperature readings were removed from the logs on
30 Dec 2026; the performance data is unchanged.

File and folder names are in Spanish; result folders are named `<test>_<gpu>_<YYYYMMDD_HHMM>`.

| Path | What it is |
|---|---|
| `run_gromacs_bench.sh`, `summarize.py` | Benchmark matrix (systems × modes × HWQ × builds) and summary |
| `results/` | `gromacs_runs.csv` (every run), `summary_gromacs.{md,csv}`, per-build metadata |
| `cas-patch/`, `fixedpoint-patch/` | CAS and int32 fixed-point patches, build and validation scripts |
| `atomic-bench/` | PME-spread atomics microbenchmark (native / CAS / int32 / int64) |
| `atomic-race/` | First synthetic kernels that try to reproduce the crash (they do **not**; the later standalone program in ROCm/TheRock#10537 does) |
| `launch-bench/`, `small-kernels/` | Launch-overhead tests: `sk`, `sk2` (HIP), `ocl_sk` (OpenCL), `hsa_sk.c` (raw HSA, hand-written AQL packets) for findings A and B |
| `correlacion.sh`, `correlacion_analisis.py`, `prof/`, `rocprof_pme.sh` | rocprofv3 traces: GPU idle time vs dispatch |
| `hw-bench/` | clpeak, BabelStream, mixbench, clamchowder; clocks and power |
| `crash_*`, `parcial_*`, `siguientes_*`, `nb_detalle_*`, `isa_control_*`, `wait_*`, `repro_*`, `endk_*`, `cwsr0_*` | Crash localisation, in that order (`*.sh` at the top level runs each one) |
| `control_7800_*`, `pendientes_7800_*` | The same tests on the RX 7800 XT as control |
| `fw_nuevo_*`, `fw_gfx12.sh` | Repeat with newer upstream MES firmware (0x97) |
| `openmm-bench/`, `openmm_7800XT_*` | OpenMM 8.7 benchmarks |
| `EXCLUDED.txt` | Files left out because of size (GPU core dump, large inputs); available on request |

## License

- Scripts, benchmarks, reports and data: MIT (see [LICENSE](LICENSE)).
- `bench/cas-patch/` and `bench/fixedpoint-patch/` modify GROMACS source and are under the GROMACS license,
  LGPL-2.1 (see [LICENSES/LGPL-2.1.txt](LICENSES/LGPL-2.1.txt)).
- Third-party inputs keep their own licenses and are not covered by the MIT license above: `benchmark.py` and the
  `.pdb` files in `bench/openmm-bench/` come from OpenMM, and the systems in `bench/inputs/` come from the GROMACS
  water benchmark.

## Citing

To cite the scripts or data, see [CITATION.cff](CITATION.cff) or use "Cite this repository" on GitHub. To cite an
article, use its DOI above.
