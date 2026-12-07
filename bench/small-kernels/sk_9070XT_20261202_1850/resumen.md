# Kernels pequeños — resumen

## 1) Kernel vacío (forma tiny, iters=0): µs por kernel medido en el host / en la GPU

| estado_variante | S=1 stream | S=1 graph | S=2 stream | S=3 stream | S=4 stream | S=4 graph | S=8 stream | hueco GPU med S=1 | hueco GPU med S=4 | P media (W) |
|---|---|---|---|---|---|---|---|---|---|---|
| auto_default | 2.79 | 2.47 | 1.44 | 12.76 | 11.98 | 11.73 | 6.79 | 2.68 | 20.36 | 214 |
| auto_hwq2 | 4.02 | 3.42 | 2.10 | 2.34 | 1.76 | 1.91 | 1.70 | 3.88 | 0.80 | 225 |

## 2) Sobrecosto por kernel según su duración (forma full, 4096×256), S=4 stream vs S=1

| estado_variante | iters | 1 kernel (µs) | S=1 host µs/k | S=4 host µs/k | S=4 graph µs/k | sobrecosto S=4 (µs) |
|---|---|---|---|---|---|---|
| auto_default | 0 | 14.1 | 6.69 | 15.35 | 14.62 | 1.23 |
| auto_default | 16 | 19.0 | 11.35 | 57.69 | 56.07 | 38.65 |
| auto_default | 64 | 127.6 | 105.32 | 77.03 | 78.96 | -50.57 |
| auto_default | 256 | 200.1 | 187.39 | 160.89 | 161.22 | -39.20 |
| auto_default | 1024 | 538.3 | 547.74 | 561.05 | 581.51 | 22.76 |
| auto_default | 4096 | 2101.8 | 2106.21 | 2049.62 | 2044.68 | -52.13 |
| auto_default | 16384 | 8325.6 | 8333.81 | 8194.80 | 8208.82 | -130.85 |
| auto_hwq2 | 0 | 13.8 | 6.70 | 4.89 | 4.35 | -8.95 |
| auto_hwq2 | 16 | 19.5 | 11.67 | 36.81 | 32.63 | 17.29 |
| auto_hwq2 | 64 | 127.8 | 106.75 | 66.66 | 68.77 | -61.14 |
| auto_hwq2 | 256 | 203.0 | 186.17 | 151.34 | 152.42 | -51.66 |
| auto_hwq2 | 1024 | 551.8 | 550.47 | 506.20 | 503.35 | -45.57 |
| auto_hwq2 | 4096 | 2110.2 | 2119.16 | 2027.71 | 2030.11 | -82.51 |
| auto_hwq2 | 16384 | 8353.3 | 8360.85 | 8213.18 | 8216.83 | -140.11 |

## 3) Carga vs potencia (kernel FMA largo, 256 hilos por bloque, 3 s por punto)

| estado | bloques | GFLOPS | sclk MHz | mclk MHz | fclk MHz | P (W) | GFLOPS/W |
|---|---|---|---|---|---|---|---|
| auto_default | 1 | 312 | 3320 | 96 | 1412 | 66 | 4.7 |
| auto_default | 4 | 1260 | 3378 | 96 | 1265 | 84 | 15.0 |
| auto_default | 16 | 5040 | 3353 | 96 | 1558 | 123 | 40.9 |
| auto_default | 32 | 10018 | 3332 | 96 | 1705 | 175 | 57.3 |
| auto_default | 64 | 19276 | 3142 | 96 | 1412 | 253 | 76.2 |
| auto_default | 128 | 23452 | 2990 | 96 | 1338 | 250 | 94.0 |
| auto_default | 256 | 28224 | 2767 | 96 | 1192 | 250 | 112.7 |
| auto_default | 512 | 30256 | 2714 | 96 | 1338 | 252 | 120.3 |
| auto_default | 1024 | 31882 | 2644 | 96 | 1632 | 251 | 127.0 |
| auto_default | 4096 | 32993 | 2601 | 96 | 1412 | 249 | 132.5 |
