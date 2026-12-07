# Correlación con GROMACS

## 1) Tiempo ocioso de la GPU: ¿espera al host o retraso de despacho?

| traza | ns/día | pasos | GPU ocupada | ocioso total | ocioso por host | ocioso por GPU (kernel ya pedido) | huecos GPU 5–30 µs | huecos GPU 60–130 µs |
|---|---|---|---|---|---|---|---|---|
| water_pme_0003_hwq2 | 457.086 | 2702 | 67 % | 317.5 ms | 45.6 ms | **271.9 ms** | 10250 (139.1 ms) | 42 (3.2 ms) |
| water_pme_0003_hwqdefault | 234.667 | 2702 | 66 % | 644.7 ms | 48.4 ms | **596.3 ms** | 7423 (141.5 ms) | 2045 (141.0 ms) |
| water_pme_0012_hwq2 | 516.245 | 2702 | 57 % | 354.0 ms | 51.7 ms | **302.3 ms** | 10239 (144.4 ms) | 109 (9.4 ms) |
| water_pme_0012_hwqdefault | 285.640 | 2702 | 54 % | 730.9 ms | 65.5 ms | **665.4 ms** | 14192 (300.8 ms) | 2354 (150.1 ms) |
| water_pme_0048_hwq2 | 391.039 | 2702 | 64 % | 400.7 ms | 67.6 ms | **333.1 ms** | 10189 (140.3 ms) | 135 (11.5 ms) |
| water_pme_0048_hwqdefault | 272.464 | 2702 | 59 % | 682.8 ms | 93.3 ms | **589.5 ms** | 13877 (291.2 ms) | 97 (7.9 ms) |

## 2) Distribución de los retrasos de despacho en la GPU (µs, percentiles 50/90/99)

- water_pme_0003_hwq2: n=42824, p50 3.6, p90 17.0, p99 19.0
- water_pme_0003_hwqdefault: n=27324, p50 5.2, p90 56.5, p99 71.2
- water_pme_0012_hwq2: n=41599, p50 3.7, p90 17.9, p99 20.3
- water_pme_0012_hwqdefault: n=34149, p50 19.7, p90 50.2, p99 64.3
- water_pme_0048_hwq2: n=41008, p50 3.6, p90 18.1, p99 19.6
- water_pme_0048_hwqdefault: n=33450, p50 18.7, p90 33.6, p99 42.4

## 3) Energía vs ns/día (HWQ=2, sin profiler)

| sistema | auto | memoria fija | COMPUTE | mem fija / auto | mclk mediana (auto / fija / COMPUTE) |
|---|---|---|---|---|---|
| water_pme_0003 | 698.799 | 698.999 | 695.211 | 1.00× | 1258 / 1258 / 1124 |
| water_pme_0012 | nan | 894.597 | nan | nan× | 1258 / 1258 / 1258 |
| water_pme_0048 | 528.411 | 529.616 | 528.875 | 1.00× | 1258 / 1258 / 1258 |
| water_pme_0384 | 85.3 | 85.23 | 85.249 | 1.00× | 1258 / 1258 / 1258 |
