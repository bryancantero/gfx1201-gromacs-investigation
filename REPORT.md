# RX 9070 XT (gfx1201) vs RX 7800 XT (gfx1101) — Final report

As of 2026-12-05, with the crash workaround and trigger corrected on 2026-12-30. Raw data and scripts for every number are in `bench/` (see README.md).

## Summary

Out of the box, GROMACS (HIP) runs PME systems 2–3× slower on an RX 9070 XT (gfx1201, RDNA 4) than on an RX 7800 XT (gfx1101, RDNA 3), even though the 9070 XT has more CUs, higher clocks and the same memory bandwidth. Three separate causes add up. Each was measured on both cards in the same machine, OS, kernel and ROCm version.

1. **FP32 global atomics are slow on gfx1201, and the compiler gives no way around them.** `atomicAdd(float)` on global memory always compiles to `global_atomic_add_f32` on gfx1201, with or without `-munsafe-fp-atomics`. In a PME-spread microbenchmark it is about 15× slower than an int32 atomic on the 9070 XT, while on the 7800 XT native float atomics run at full speed. PME spline-and-spread spends 54 % of the step there. A fixed-point (int32) accumulation in the spread, enabled only for gfx12, gives 1.5–1.95× over CAS. With it the 9070 XT beats the 7800 XT on every PME system from about 24k atoms up (up to 1.34×).
2. **Queue penalty (finding A).** With 3 or more hardware queues active, every kernel launch costs about 11–15 µs extra on gfx1201 and nothing on gfx1101. It shows up identically in HIP, OpenCL and raw HSA, so it sits below the runtime. Both cards report the same `compute_hqd_mask 0x0000000c`, but gfx1201 exposes compute HQD slots on only 2 MEC pipes, versus 4 on gfx1101, so the third queue has to share a pipe. HIP's default `GPU_MAX_HW_QUEUES` (4) triggers it; `GPU_MAX_HW_QUEUES=2` avoids it.
3. **Gap after barrier packets (finding B).** On gfx1201, once a kernel runs longer than about 16 µs, the next barrier-dependent packet on the same queue waits about 73–95 µs. gfx1101 shows the same kind of gap, but smaller (about 55 µs) and only after kernels of about 87 µs or more.

A fourth problem showed up in the runs: the stock build crashes intermittently on gfx1201 (SETTLE failures, segfaults in the CPU pair search, GPU memory faults in the PME spread). The cause is wrong forces from the three i-force `atomicAdd` calls in the non-bonded kernel (`reduceForceIAtomics`) when other work (a copy or another kernel) runs at the same time, even with a single compute queue. It never happened on gfx1101. **Correction, 2026-12-30:** this report first said that one `s_wait_storecnt 0x0` after the three atomics (gfx12 only) removes it (0/16 vs 8/8). Later tests with a reduced GROMACS reproducer show that it only makes it rarer: 20/78 runs failed with one wait per group of three, 0/55 with a wait after every i-force atomic (in 35 of those, also after every j-force atomic), and 0/70 with a CAS loop. In full GROMACS runs CAS is not a complete fix either: benchMEM with update on the CPU still failed in 7/193 runs, and in 0/150 with `GMX_GPU_DISABLE_BUFFER_OPS=1` added (details under Other findings). Data in [ROCm/TheRock#10537](https://github.com/ROCm/TheRock/issues/10537).

**What a user can do today:** set `GPU_MAX_HW_QUEUES=2` on gfx12, and use the fixed-point PME patch (proposed as a GROMACS merge request). Small systems (12k atoms or fewer) stay dispatch-bound on the 9070 XT until A and B are fixed in firmware or the driver.

## Environment

| Item | Value |
| --- | --- |
| CPU / board / RAM | Ryzen 7 5700X, Gigabyte B550M K (PCIe 4.0 x16), 32 GB DDR4-3200 |
| OS / kernel | Ubuntu 26.04.1, Linux 7.0.0-44-generic, in-tree amdgpu (no DKMS); A/B also checked on 7.0.0-30 |
| Mesa / libdrm | 26.0.8-1ubuntu0.3 / 2.4.131-1 (held for the whole test) |
| ROCm | 10.2 (AMD repo, ubuntu2604), HIP 7.17.26434, AMD clang 24.0.0git |
| Kernel params | `amdgpu.ppfeaturemask=0xfff7ffff`; CWSR at default (enabled) |
| RX 9070 XT | Gigabyte Gaming OC, gfx1201, 64 CU, 16 GB, VBIOS 113-R907XTGOL-F51. Firmware MES 0x97 / MEC 0xDA2 / ME 0xC26 / PFP 0xC94 (upstream linux-firmware); original MES 0x89 / MEC 0xCDA gives the same A/B results. Power capped at 250 W for thermal reasons |
| RX 7800 XT | gfx1101, 60 CU, 16 GB, stock firmware (MES_KIQ 0x108, MEC 0xA78), 212 W default cap |
| GROMACS | 2026.4 HIP enablement branch `4947-hip-feature-enablement`, commit `924b96a7`, `-DGMX_HIP_TARGET_ARCH=gfx1101,gfx1201` |
| Builds | hip-default (stock, `-munsafe-fp-atomics`), cas (CAS loop for FP atomics on gfx12), fixed (int32 fixed-point PME spread on gfx12, no-op on gfx11) |
| OpenMM | 8.7.0.dev, HIP and OpenCL platforms |

GROMACS runs use 8 OpenMP threads, `-pin on`, `-resethway`, 45–180 s per run, and 2–3 repetitions; tables report the median.

## GROMACS results

ns/day of the RX 9070 XT divided by the RX 7800 XT (stock build, default HWQ). Water = all_gpu, Kutzner (*) = update on CPU. 9070 XT stock measured 4 Dec (fw 0x97, 250 W); CAS and fixed 30 Nov–2 Dec (fw 0x89).

| System | 7800 XT ns/day | 9070 stock | stock + HWQ=2 | CAS + HWQ=2 | fixed-point + HWQ=2 |
| --- | --- | --- | --- | --- | --- |
| Water 3k | 1640 | 0.20× | 0.42× | 0.40× | 0.37× |
| Water 48k | 505 | 0.26× | 0.30× | 0.62× | **1.08×** |
| Water 384k | 70.5 | 0.30× | 0.30× | 0.68× | **1.28×** |
| benchSNC* | 759 | 0.36× | 0.51× | 0.57× | 0.54× |
| benchBNC* | 186 | 0.53× | 0.54× | 0.93× | 1.01× |
| benchMEM* | 186 | 0.40× | 0.42× | 0.75× | 0.91× |
| benchRIB* | 8.5 | 0.59× | 0.59× | 0.93× | 1.02× |

- Small systems stay behind (water 3k, benchSNC): each step is dominated by kernel dispatch, where A and B apply.
- The fixed-point build is a no-op on gfx1101: same day as stock, within 1 % on water 48k, 384k and benchMEM. Across 11 more systems (water PME 6k–768k, RF 3k/384k, benchSNC/BNC/RIB) it lands within −3 % to +1.4 %. The few 3–6 % dips (water 3k, RF 48k) also appear in reaction-field systems, which have no PME, so they are day-to-day variation.
- HWQ works the other way on the 7800 XT: the default (4) is its best setting, so any change of default must be limited to gfx12.
- In the full 21-system matrix, fixed-point vs CAS gains 1.5–1.95× on PME systems from 24k atoms up; benchPEP-h reaches 1.39× of the 7800 XT.

## Issue 1: FP32 global atomics on gfx1201

PME-spread microbenchmark (`atomic-bench/spread_atomic_bench.hip`), µs per spread:

| Grid | Card | native float | CAS loop | int32 fixed-point | int64 fixed-point |
| --- | --- | --- | --- | --- | --- |
| water 48k (100×52×52) | RX 9070 XT | **544.8** | 118.1 | **36.9** | 94.8 |
| water 48k (100×52×52) | RX 7800 XT | 47.7 | 224.6 | 54.8 | 131.7 |
| water 384k (200×104×104) | RX 9070 XT | **4274** | 878 | **220** | 650 |
| water 384k (200×104×104) | RX 7800 XT | 365.0 | 1675 | 368.4 | 892.7 |

Compiler (ROCm 10.2): gfx1101 → `global_atomic_cmpswap_b32` by default, `global_atomic_add_f32` with `-munsafe-fp-atomics`; gfx1201 → `global_atomic_add_f32` in both cases. `has_global_float_atomic_add` is enabled only for gfx1250 in rocm-libraries.

Fixed-point patch: only for gfx1200/1201, the two global atomic adds of the spread become `atomicAdd(int)` (scale 2^23, |value| < 256 per point); `pmeFixedPointToFloatKernel` converts back on the PME stream at the end of `pme_gpu_spread()`. Step-0 energies identical, drift over 1 ns unchanged, ewald tests 480/504 (failures = values below 2^-23 quantised to zero). Not tested: FEP with two grids, PME decomposition.

## Issue A: penalty with 3 or more hardware queues

Host µs per empty kernel, HWQ default:

| Queues/streams | 1 | 2 | 3 | 4 | 8 |
| --- | --- | --- | --- | --- | --- |
| RX 9070 XT, HIP (sk) | 2.79 | 1.44 | 12.76 | 11.98 | 6.79 |
| RX 9070 XT, raw HSA | 3.22 | 1.61 | 11.16 | 8.28 | 6.95 |
| RX 7800 XT, HIP (sk) | 2.98 | 1.71 | 1.19 | 1.20 | 1.13 |
| RX 7800 XT, raw HSA | 3.36 | 1.78 | 1.38 | 1.14 | 4.99 |

Effect of `GPU_MAX_HW_QUEUES`:

| Test | 9070 XT default | 9070 XT HWQ=2 | 7800 XT default | 7800 XT HWQ=2 |
| --- | --- | --- | --- | --- |
| HIP launch-bench, 4 streams | 11.05 | 1.46 | 0.95 | 1.25 |
| HIP sk, 4 streams | 11.98 | 1.76 | 1.20 | 1.40 |
| OpenCL ocl_sk, 3 queues | 11.16 | 1.82 | 1.25 | 2.16 |
| OpenCL ocl_sk, 4 queues | 8.27 | 2.05 | 0.98 | 2.38 |

Hypothesis: same `compute_hqd_mask 0x0000000c`, but `kfd/hqds` shows compute HQD slots on 2 MEC pipes on gfx1201 (pipes 0–1, queues 2–3) and 4 on gfx1101. With 3 queues two share a pipe only on gfx1201. Ruled out: hipGraph, `HSA_ENABLE_INTERRUPT=0`, kernel -30 vs -44, desktop, MES 0x89 vs 0x97, CWSR disabled (`amdgpu.cwsr_enable=0`).

In GROMACS (rocprofv3, fixed build): 85–90 % of gfx1201 GPU idle time is with the next kernel already submitted; HWQ default doubles it (water 3k: 596 vs 272 ms per 3000 steps). On gfx1101, HWQ default is as good or better (269 vs 305 ms).

## Issue B: gap after barrier packets

Raw HSA, one queue, barrier bit, signal on last packet. Gap (µs) by duration of the previous kernel:

| Card | short kernels | threshold | gap after threshold |
| --- | --- | --- | --- |
| RX 9070 XT | ~3 µs up to 11 µs kernels | ~16 µs | ~94–96 µs (73 µs with COMPUTE profile) |
| RX 7800 XT | ~2.4 µs up to 44 µs kernels | ~87 µs | ~55 µs (~33 µs COMPUTE, 1 block) |

The gap disappears without the barrier bit; block count, keep-alive, per-packet signal and fence scope do not matter. HIP `sk2` shows the same (9070: median 73.5 µs with MES 0x97, 93.7 µs with 0x89; 7800: 2.1 µs up to 75 µs kernels, then ~54 µs). In GROMACS water 3k: 2045 idle gaps of 60–130 µs on gfx1201 vs 51 on gfx1101.

## Other findings

| OpenMM 8.7, HIP, ns/day | pme | apoa1pme | amber20-cellulose | amber20-stmv |
| --- | --- | --- | --- | --- |
| RX 9070 XT | 1699 | 618 | 148.1 | 50.9 |
| RX 7800 XT | 1347 | 421 | 99.7 | 34.9 |
| 9070 / 7800 | 1.26× | 1.47× | 1.49× | 1.46× |

- Memory clock stays at 96 MHz under light latency-bound load on both cards (VRAM 948 / 754 ns vs 249 / 243 ns with mclk forced). No effect on GROMACS on the 9070 XT; +11 % / +7 % on water 3k / 12k on the 7800 XT.
- Thermals of this 9070 XT: junction 44–57 °C above edge, fan follows edge, one SW CTF shutdown at 112 °C. Later tests with a hotspot fan curve and 250 W cap.
- One GPU hang on the 9070 XT (clamchowder instructionrate, desktop on): ring timeout, illegal opcode, MES REMOVE_QUEUE timeout, MODE1 reset. Not reproduced in 6 attempts on the 9070 XT; 3/3 clean on the 7800 XT.
- **Crashes with the stock build (9070 XT only).** Symptoms: SETTLE failure + segfault, SIGSEGV in `nbnxn_make_pairlist_part` (cell index from a NaN coordinate, caught with rocgdb), GPU memory fault in `pmeSplineAndSpreadKernel`. Localisation (water 3k, update on CPU, 8 runs each): PME on CPU 8/8 (so PME is not the cause); CAS for all float atomics in nbnxm 0/8, in PME only 8/8; **CAS only for the 3 i-force atomics in `reduceForceIAtomics` 0/8**, CAS everywhere else in nbnxm 8/8; native atomics + `s_wait_storecnt 0x0` after those 3: 0/16 here (and faster than CAS), but 20/78 in later tests with a reduced reproducer, so it is not a fix (see the correction in the Summary). **Residual failure with CAS (tests of 10–12 Dec):** with a CAS loop for every float atomic in nbnxm (i- and j-forces, shift forces, energies), benchMEM (`-nb gpu -pme gpu -update cpu`, default hardware queues, 72 s runs) still failed in 7/193 runs (3.6 %) while GPU buffer ops were enabled; with `GMX_GPU_DISABLE_BUFFER_OPS=1` it failed in 0/150, and ran 11 % faster (192 vs 173 ns/day). That build did not fail in water boxes with update on the CPU (0/65). The cause of the residual failure is not known. Data in [GROMACS #5853](https://gitlab.com/gromacs/gromacs/-/issues/5853#note_4467571088). Timing dependent: `AMD_SERIALIZE_KERNEL=3` 0/8, `AMD_SERIALIZE_COPY=3` 4/8, `GPU_MAX_HW_QUEUES=1` 4/8, energies every step 0/6. ISA: EXEC restored and the data VGPRs rewritten by LDS right after those atomics (the harmless ones have `s_wait_alu` first), but synthetic kernels with exactly those patterns are exact, so the precise hardware/compiler interaction is still open. A later standalone HIP program does reproduce the failure ([ROCm/TheRock#10537](https://github.com/ROCm/TheRock/issues/10537)); it gave 0/24 on the 7800 XT. 7800 XT: 0/1512 GROMACS runs.
- OpenMM with the 250 W cap: 1595 / 578 / 135.9 / 47.9 ns/day (−6 to −8 %), still 1.18–1.37× the 7800 XT.
- Fixed build measured the same day as the stock row (fw 0x97, 250 W, HWQ=2): water 48k 528 / 371 ns/day (all_gpu / upd_cpu) = 1.05× / 1.04× the 7800 XT; water 384k 87.7 / 61.9 = 1.25× / 1.20×; BNC 0.99×, MEM 0.90×, RIB 0.94×, SNC 0.49×.
