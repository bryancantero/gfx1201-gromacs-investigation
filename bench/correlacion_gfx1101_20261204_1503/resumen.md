# Correlación con GROMACS

## 1) Tiempo ocioso de la GPU: ¿espera al host o retraso de despacho?

| traza | ns/día | pasos | GPU ocupada | ocioso total | ocioso por host | ocioso por GPU (kernel ya pedido) | huecos GPU 5–30 µs | huecos GPU 60–130 µs |
|---|---|---|---|---|---|---|---|---|
| water_pme_0003_hwq2 | 742.885 | 2702 | 36 % | 356.2 ms | 51.0 ms | **305.2 ms** | 10666 (159.5 ms) | 30 (2.3 ms) |
| water_pme_0003_hwqdefault | 771.309 | 2702 | 36 % | 333.0 ms | 64.1 ms | **268.9 ms** | 9191 (136.4 ms) | 51 (4.2 ms) |
| water_pme_0012_hwq2 | 577.832 | 2702 | 48 % | 386.5 ms | 55.1 ms | **331.4 ms** | 10726 (166.8 ms) | 89 (7.7 ms) |
| water_pme_0012_hwqdefault | 648.116 | 2702 | 49 % | 335.2 ms | 67.5 ms | **267.7 ms** | 9570 (142.2 ms) | 103 (8.9 ms) |
| water_pme_0048_hwq2 | 378.346 | 2702 | 66 % | 398.3 ms | 66.8 ms | **331.5 ms** | 10981 (143.5 ms) | 132 (11.3 ms) |
| water_pme_0048_hwqdefault | 380.890 | 2702 | 67 % | 384.3 ms | 88.5 ms | **295.9 ms** | 10237 (131.3 ms) | 128 (10.9 ms) |

## 2) Distribución de los retrasos de despacho en la GPU (µs, percentiles 50/90/99)

- water_pme_0003_hwq2: n=42201, p50 4.1, p90 14.7, p99 24.2
- water_pme_0003_hwqdefault: n=37314, p50 4.1, p90 14.7, p99 25.5
- water_pme_0012_hwq2: n=41713, p50 4.1, p90 16.1, p99 27.0
- water_pme_0012_hwqdefault: n=34588, p50 4.0, p90 17.8, p99 25.0
- water_pme_0048_hwq2: n=41366, p50 3.6, p90 14.2, p99 21.4
- water_pme_0048_hwqdefault: n=37240, p50 3.9, p90 13.9, p99 23.6

## 3) Energía vs ns/día (HWQ=2, sin profiler)

| sistema | auto | memoria fija | COMPUTE | mem fija / auto | mclk mediana (auto / fija / COMPUTE) |
|---|---|---|---|---|---|
| water_pme_0003 | 1509.08 | 1670.013 | 1553.297 | 1.11× | 456 / 1218 / 772 |
| water_pme_0012 | 1005.349 | 1079.493 | 963.998 | 1.07× | 772 / 1218 / 456 |
| water_pme_0048 | 491.746 | 491.34 | 493.324 | 1.00× | 1218 / 1218 / 1218 |
| water_pme_0384 | 69.233 | 67.111 | 69.175 | 0.97× | 1218 / 1218 / 1218 |
