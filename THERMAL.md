# RX 9070 XT Gaming OC: hotspot reaches 108–112 °C under GPU compute at stock settings

## Summary

On my GIGABYTE Radeon RX 9070 XT GAMING OC 16G, the GPU hotspot stays at 97–98 °C
under 3D loads (FurMark, a AAA game) but reaches 108 °C under an OpenCL compute load
on Windows, and reached 112 °C with an emergency shutdown on Linux. Board power is
330 W (stock limit) in every case. While the hotspot is above 100 °C, the fan runs
at about 50 %, because it follows the edge temperature, which stays at 55–60 °C.

I do not know yet whether this is a defect of my unit or how this model behaves
under compute loads. That is why I am asking other owners to run the 5-minute test below.

## System

- GIGABYTE Radeon RX 9070 XT GAMING OC 16G, VBIOS 113-R907XTGOL-F51, BIOS switch on "performance"
- Ryzen 7 5700X, B550, PCIe x16 slot (link x16 4.0), 850 W 80+ Gold PSU
- Windows 11, AMD Adrenalin 26.11.2 (driver 32.0.32029.2010)
- Linux: Ubuntu 26.04, kernel 7.0, amdgpu, ROCm 10.2
- Stock settings: 330 W power limit, automatic fan curve, no overclock, no undervolt

## Results (Windows, HWiNFO64, one sample every 2 s)

| Load | Duration | Board power | Core rail power | Hotspot max | Edge max | Delta max | Fan max |
|---|---|---|---|---|---|---|---|
| FurMark | 25 min | 330 W | ~198 W | 97 °C | 68 °C | 30 °C | 2505 RPM (47 %) |
| Black Myth: Wukong Benchmark Tool | 15 min | 330 W | ~217 W | 98 °C | 70 °C | 29 °C | 2493 RPM |
| OpenCL, clamchowder `localbw` x15 | 5 min | up to 330 W | ~245 W | **108 °C** | 60 °C | **50 °C** | 2848 RPM (48–54 %) |

OpenCL run details:

- The hotspot first reached 100 °C 67 seconds after the load started.
- 71 of 161 samples (about 142 s) were at or above 100 °C; two were above 105 °C.
- While the hotspot was at or above 100 °C, the edge was 55–60 °C and the fan ran at 2519–2837 RPM.
- No shutdown in this session. Sampling is every 2 s and the load pulses, so the true peak may be higher.

## Results (Linux, stock settings)

- Dec 2, 2026, same `localbw` test: hotspot went from 53 °C to 112 °C in about 12 s with the
  edge at 53–56 °C, then the driver shut the system down (`GPU over temperature range(SW CTF)`).
  The fan was following the edge temperature and started from 0 RPM.
- Dec 7, 2026, 7.5-hour GROMACS (HIP) session: hotspot max 106 °C, 320 s above 100 °C.
  Median hotspot-edge delta under load was 24 °C (p95 33 °C).
- With a custom fan curve driven by the hotspot and a 250 W limit, the same test peaks at
  88 °C with the fan at 4201 RPM. So the cooler can handle it when the fan responds.

## What this suggests

- It is not OS-specific. It reproduces on Windows with the official driver.
- It depends on the load. At the same 330 W board power, the compute load puts more power
  into the GPU core rail and leaves the edge sensor cooler, so the automatic fan curve
  does not react.
- A standard 3D stress test (FurMark) does not reveal it.

## Help wanted: 5-minute test

If you own an RX 9070 XT (any brand), please run this and post your numbers:

1. Start HWiNFO64 (sensors only) with logging enabled.
2. Run `GpuMemLatency -platform 0 -device 0 -test localbw` 15 times in a row
   (about 5 minutes). Source: https://github.com/clamchowder/Microbenchmarks (GpuMemLatency).
   A Windows x64 build and a batch script (`run-localbw.bat`) are in [`thermal/windows/`](thermal/windows/),
   SHA-256 of the .exe: `efdad9d774d8f6a4a7647f3663a572fa8c0bcfda04f30d524d69137896e07273`.
   It was built from commit 83c4938c with `zig cc`; build it yourself if you prefer.
3. Watch the hotspot and stop with Ctrl+C if it passes 105 °C.
4. Report: card model, hotspot max, GPU temperature max, fan RPM max, board power.

## Files

- [`thermal/hwinfo_furmark_2026-12-17.csv`](thermal/hwinfo_furmark_2026-12-17.csv): HWiNFO log, FurMark (load 07:09–07:34)
- [`thermal/hwinfo_game_load_2026-12-16.csv`](thermal/hwinfo_game_load_2026-12-16.csv): HWiNFO log, game benchmark (load 12:15–12:32)
- [`thermal/hwinfo_opencl_load_2026-12-16.csv`](thermal/hwinfo_opencl_load_2026-12-16.csv): HWiNFO log, OpenCL test (load 12:46–12:51)
- [`thermal/opencl_benchmark_output_2026-12-16.txt`](thermal/opencl_benchmark_output_2026-12-16.txt): output of the 15 OpenCL runs
- [`thermal/windows/`](thermal/windows/): Windows build of the test, its OpenCL kernels and the batch script

## Vendor support status

- Dec 8: RMA requested from GIGABYTE USA (the card's serial is US-region; I live in Colombia).
- Replies so far: the card has no global warranty and a US address is required.
- Dec 16: I sent the Windows data above with three questions: whether the repair center can
  test with a compute load, whether 108 °C under OpenCL at stock is within specification,
  and the time limit to ship after an RMA number. The reply repeated the warranty-region
  text and did not address them.
