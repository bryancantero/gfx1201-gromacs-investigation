# Resumen GROMACS

Corridas OK: 2924 | fallidas: 50


## 1. Mejor configuración por sistema (mediana ns/día)

| GPU | build | sistema | átomos | modo | HWQ | hilos | ns/día | CV % | W | ns/día por 100 W | Tj máx °C |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 7800XT | fixed | water_pme_0003 | 3000 | all_gpu | default | 8 | 1565.8 | 0.6 | 110 | 1423.4 | 72 |
| 7800XT | fixed | water_pme_0006 | 6000 | all_gpu | default | 8 | 1324.5 | 2.3 | 134 | 984.8 | 79 |
| 7800XT | fixed | water_pme_0012 | 12000 | all_gpu | default | 8 | 986.1 | 0.8 | 146 | 675.4 | 82 |
| 7800XT | fixed | water_pme_0024 | 24000 | all_gpu | default | 8 | 734.3 | 0.1 | 168 | 437.1 | 86 |
| 7800XT | fixed | water_pme_0048 | 48000 | all_gpu | default | 8 | 500.7 | 0.2 | 211 | 237.3 | 96 |
| 7800XT | fixed | water_pme_0096 | 96000 | all_gpu | default | 8 | 287.7 | 0.2 | 218 | 132.3 | 93 |
| 7800XT | fixed | water_pme_0192 | 192000 | all_gpu | default | 8 | 148.2 | 0.2 | 208 | 71.2 | 92 |
| 7800XT | fixed | water_pme_0384 | 384000 | all_gpu | default | 8 | 70.0 | 0.2 | 197 | 35.6 | 90 |
| 7800XT | fixed | water_pme_0768 | 768000 | all_gpu | default | 8 | 35.2 | 0.0 | 212 | 16.6 | 96 |
| 7800XT | fixed | water_pme_1536 | 1536000 | all_gpu | default | 8 | 16.7 | 0.1 | 192 | 8.7 | 92 |
| 7800XT | fixed | water_rf_0003 | 3000 | all_gpu | default | 8 | 2212.0 | 0.1 | 100 | 2212.0 | 69 |
| 7800XT | fixed | water_rf_0048 | 48000 | all_gpu | default | 8 | 560.9 | 1.3 | 158 | 355.0 | 92 |
| 7800XT | fixed | water_rf_0384 | 384000 | all_gpu | default | 8 | 75.9 | 0.2 | 116 | 65.4 | 75 |
| 7800XT | fixed | benchSNC | 3363 | upd_cpu | default | 8 | 767.7 | 3.6 | 88 | 872.4 | 71 |
| 7800XT | fixed | benchBNC | 43952 | upd_cpu | default | 8 | 181.0 | 1.1 | 104 | 173.2 | 73 |
| 7800XT | fixed | benchMEM | 81743 | upd_cpu | default | 8 | 184.9 | 0.9 | 128 | 144.5 | 78 |
| 7800XT | fixed | benchRIB | 2037824 | upd_cpu | default | 8 | 8.5 | 0.3 | 82 | 10.4 | 69 |
| 7800XT | hip-default | water_pme_0001.5 | 1533 | all_gpu | 8 | 8 | 1665.0 | 0.3 | 90 | 1860.3 | 69 |
| 7800XT | hip-default | water_pme_0003 | 3000 | all_gpu | 8 | 8 | 1649.6 | 0.1 | 113 | 1459.9 | 72 |
| 7800XT | hip-default | water_pme_0006 | 6000 | all_gpu | default | 8 | 1328.6 | 0.3 | 128 | 1037.9 | 74 |
| 7800XT | hip-default | water_pme_0012 | 12000 | all_gpu | default | 8 | 1006.2 | 0.1 | 144 | 698.7 | 81 |
| 7800XT | hip-default | water_pme_0024 | 24000 | all_gpu | 4 | 8 | 744.3 | 0.3 | 170 | 437.8 | 88 |
| 7800XT | hip-default | water_pme_0048 | 48000 | all_gpu | default | 8 | 505.3 | 0.2 | 211 | 239.5 | 98 |
| 7800XT | hip-default | water_pme_0096 | 96000 | all_gpu | 8 | 8 | 287.6 | 0.3 | 212 | 136.0 | 93 |
| 7800XT | hip-default | water_pme_0192 | 192000 | all_gpu | 4 | 8 | 149.7 | 0.2 | 208 | 71.8 | 93 |
| 7800XT | hip-default | water_pme_0384 | 384000 | all_gpu | 8 | 8 | 71.0 | 0.2 | 204 | 34.8 | 91 |
| 7800XT | hip-default | water_pme_0768 | 768000 | all_gpu | 8 | 16 | 34.8 | 0.0 | 201 | 17.3 | 91 |
| 7800XT | hip-default | water_pme_1536 | 1536000 | all_gpu | 8 | 16 | 17.0 | 0.2 | 197 | 8.6 | 93 |
| 7800XT | hip-default | water_pme_3072 | 3072000 | all_gpu | 8 | 16 | 8.0 | 0.0 | 192 | 4.2 | 92 |
| 7800XT | hip-default | water_rf_0003 | 3000 | all_gpu | default | 8 | 2221.7 | 0.8 | 102 | 2178.1 | 71 |
| 7800XT | hip-default | water_rf_0048 | 48000 | all_gpu | default | 8 | 578.2 | 0.4 | 162 | 355.8 | 88 |
| 7800XT | hip-default | water_rf_0384 | 384000 | all_gpu | 8 | 16 | 82.4 | 0.8 | 150 | 55.1 | 83 |
| 7800XT | hip-default | water_rf_1536 | 1536000 | all_gpu | 8 | 16 | 20.1 | 0.2 | 142 | 14.2 | 85 |
| 7800XT | hip-default | benchSNC | 3363 | upd_cpu | 8 | 8 | 796.0 | 2.2 | 87 | 914.9 | 70 |
| 7800XT | hip-default | benchBNC | 43952 | upd_cpu | 8 | 8 | 205.2 | 0.7 | 167 | 122.9 | 83 |
| 7800XT | hip-default | benchMEM | 81743 | upd_cpu | 8 | 8 | 200.3 | 0.2 | 176 | 113.5 | 84 |
| 7800XT | hip-default | benchRIB | 2037824 | upd_cpu | 8 | 8 | 8.9 | 0.4 | 110 | 8.1 | 76 |
| 7800XT | hip-default | benchPEP-h | 12495503 | all_gpu | 1 | 16 | 1.5 | 0.3 | 194 | 0.8 | 92 |
| 7800XT | no-unsafe | water_pme_0001.5 | 1533 | all_gpu | default | 8 | 1608.2 | 1.4 | 100 | 1600.2 | 65 |
| 7800XT | no-unsafe | water_pme_0003 | 3000 | all_gpu | default | 8 | 1442.5 | 0.9 | 126 | 1140.3 | 78 |
| 7800XT | no-unsafe | water_pme_0006 | 6000 | all_gpu | 2 | 8 | 1211.0 | 2.9 | 148 | 821.0 | 82 |
| 7800XT | no-unsafe | water_pme_0012 | 12000 | all_gpu | default | 8 | 875.2 | 0.1 | 155 | 564.6 | 84 |
| 7800XT | no-unsafe | water_pme_0024 | 24000 | all_gpu | default | 8 | 628.5 | 0.2 | 174 | 362.3 | 87 |
| 7800XT | no-unsafe | water_pme_0048 | 48000 | all_gpu | default | 8 | 418.2 | 0.3 | 211 | 198.2 | 92 |
| 7800XT | no-unsafe | water_pme_0096 | 96000 | all_gpu | default | 8 | 235.6 | 0.0 | 211 | 111.7 | 91 |
| 7800XT | no-unsafe | water_pme_0192 | 192000 | all_gpu | default | 8 | 120.9 | 0.7 | 210 | 57.6 | 91 |
| 7800XT | no-unsafe | water_pme_0384 | 384000 | all_gpu | default | 8 | 56.5 | 0.1 | 200 | 28.3 | 89 |
| 7800XT | no-unsafe | water_pme_0768 | 768000 | all_gpu | default | 8 | 27.8 | 0.0 | 194 | 14.4 | 89 |
| 7800XT | no-unsafe | water_pme_1536 | 1536000 | all_gpu | default | 8 | 13.5 | 0.2 | 197 | 6.8 | 89 |
| 7800XT | no-unsafe | water_rf_0003 | 3000 | all_gpu | default | 8 | 1758.4 | 0.6 | 112 | 1570.0 | 71 |
| 7800XT | no-unsafe | water_rf_0048 | 48000 | all_gpu | default | 8 | 508.0 | 1.3 | 160 | 318.5 | 84 |
| 7800XT | no-unsafe | water_rf_0384 | 384000 | all_gpu | default | 8 | 71.3 | 0.7 | 124 | 57.3 | 76 |
| 7800XT | no-unsafe | benchSNC | 3363 | upd_cpu | 2 | 8 | 744.9 | 0.3 | 102 | 733.8 | 74 |
| 7800XT | no-unsafe | benchBNC | 43952 | bonded_cpu | 2 | 8 | 181.0 | 0.3 | 140 | 128.9 | 77 |
| 7800XT | no-unsafe | benchMEM | 81743 | bonded_cpu | default | 8 | 178.6 | 1.2 | 174 | 102.3 | 83 |
| 7800XT | no-unsafe | benchRIB | 2037824 | upd_cpu | default | 8 | 7.6 | 0.2 | 86 | 8.8 | 64 |
| 9070XT | cas | water_pme_0001.5 | 1533 | all_gpu | 2 | 8 | 770.2 | 1.8 | 124 | 621.2 | 66 |
| 9070XT | cas | water_pme_0003 | 3000 | nb_only | 1 | 8 | 659.9 | 0.0 | 129 | 511.6 | 68 |
| 9070XT | cas | water_pme_0006 | 6000 | nb_only | 2 | 8 | 794.2 | 0.3 | 160 | 494.8 | 74 |
| 9070XT | cas | water_pme_0012 | 12000 | all_gpu | 2 | 8 | 709.4 | 0.1 | 224 | 316.7 | 83 |
| 9070XT | cas | water_pme_0024 | 24000 | all_gpu | 2 | 8 | 517.8 | 0.3 | 252 | 205.1 | 87 |
| 9070XT | cas | water_pme_0048 | 48000 | all_gpu | 2 | 8 | 315.3 | 0.2 | 272 | 115.9 | 90 |
| 9070XT | cas | water_pme_0096 | 96000 | all_gpu | 2 | 8 | 173.2 | 0.1 | 280 | 61.8 | 92 |
| 9070XT | cas | water_pme_0192 | 192000 | all_gpu | 2 | 8 | 97.8 | 0.0 | 270 | 36.2 | 93 |
| 9070XT | cas | water_pme_0384 | 384000 | all_gpu | 2 | 8 | 47.7 | 0.1 | 242 | 19.7 | 87 |
| 9070XT | cas | water_pme_0768 | 768000 | all_gpu | 2 | 8 | 23.5 | 0.0 | 286 | 8.2 | 94 |
| 9070XT | cas | water_pme_1536 | 1536000 | sep_pme | 1 | 8 | 12.4 | 0.4 | 270 | 4.6 | 100 |
| 9070XT | cas | water_pme_3072 | 3072000 | all_gpu | 2 | 8 | 5.7 | 0.1 | 279 | 2.1 | 100 |
| 9070XT | cas | water_rf_0003 | 3000 | all_gpu | 2 | 8 | 660.8 | 0.4 | 142 | 463.7 | 69 |
| 9070XT | cas | water_rf_0048 | 48000 | all_gpu | 8 | 8 | 548.2 | 0.2 | 262 | 209.2 | 91 |
| 9070XT | cas | water_rf_0384 | 384000 | all_gpu | 8 | 8 | 85.7 | 0.1 | 168 | 51.0 | 81 |
| 9070XT | cas | water_rf_1536 | 1536000 | all_gpu | 8 | 8 | 21.6 | 0.2 | 222 | 9.7 | 101 |
| 9070XT | cas | benchSNC | 3363 | upd_cpu | 2 | 8 | 435.7 | 0.6 | 146 | 299.5 | 70 |
| 9070XT | cas | benchBNC | 43952 | bonded_cpu | 2 | 8 | 176.6 | 0.2 | 176 | 100.1 | 77 |
| 9070XT | cas | benchMEM | 81743 | bonded_cpu | 1 | 8 | 158.5 | 0.5 | 198 | 80.2 | 80 |
| 9070XT | cas | benchRIB | 2037824 | bonded_cpu | 1 | 8 | 8.0 | 0.2 | 96 | 8.3 | 64 |
| 9070XT | cas | benchPEP-h | 12495503 | all_gpu | 8 | 8 | 1.3 | 0.0 | 262 | 0.5 | 105 |
| 9070XT | cas-all | water_pme_0006 | 6000 | all_gpu | 2 | 8 | 780.9 | 0.1 | 188 | 414.3 | 77 |
| 9070XT | cas-all | water_pme_0012 | 12000 | all_gpu | 2 | 8 | 710.2 | 0.1 | 224 | 317.1 | 83 |
| 9070XT | cas-all | water_pme_0048 | 48000 | all_gpu | 2 | 8 | 314.7 | 0.3 | 271 | 116.1 | 91 |
| 9070XT | cas-all | water_pme_0192 | 192000 | all_gpu | 2 | 8 | 98.3 | 0.1 | 294 | 33.4 | 94 |
| 9070XT | cas-all | water_pme_0384 | 384000 | all_gpu | 2 | 8 | 47.2 | 0.1 | 242 | 19.5 | 87 |
| 9070XT | cas-all | water_pme_1536 | 1536000 | all_gpu | 2 | 8 | 11.8 | 0.0 | 282 | 4.2 | 99 |
| 9070XT | fixed | water_pme_0001.5 | 1533 | all_gpu | 2 | 8 | 618.1 | 30.7 | 119 | 519.4 | 66 |
| 9070XT | fixed | water_pme_0003 | 3000 | nb_only | 1 | 8 | 665.3 | 0.1 | 137 | 485.6 | 69 |
| 9070XT | fixed | water_pme_0006 | 6000 | all_gpu | 2 | 8 | 885.7 | 0.2 | 187 | 473.6 | 77 |
| 9070XT | fixed | water_pme_0012 | 12000 | all_gpu | 2 | 8 | 891.2 | 0.2 | 230 | 386.7 | 85 |
| 9070XT | fixed | water_pme_0024 | 24000 | all_gpu | 2 | 8 | 775.4 | 0.3 | 289 | 268.3 | 95 |
| 9070XT | fixed | water_pme_0048 | 48000 | all_gpu | 2 | 8 | 543.7 | 0.1 | 326 | 166.8 | 101 |
| 9070XT | fixed | water_pme_0096 | 96000 | all_gpu | 2 | 8 | 338.4 | 0.1 | 326 | 103.8 | 103 |
| 9070XT | fixed | water_pme_0192 | 192000 | all_gpu | 2 | 8 | 184.1 | 0.3 | 318 | 57.8 | 102 |
| 9070XT | fixed | water_pme_0384 | 384000 | all_gpu | 2 | 8 | 90.4 | 1.9 | 308 | 29.4 | 101 |
| 9070XT | fixed | water_pme_0768 | 768000 | all_gpu | 2 | 8 | 45.2 | 1.8 | 302 | 15.0 | 103 |
| 9070XT | fixed | water_pme_1536 | 1536000 | all_gpu | 2 | 8 | 22.3 | 0.7 | 297 | 7.5 | 102 |
| 9070XT | fixed | water_pme_3072 | 3072000 | all_gpu | 2 | 8 | 10.6 | 0.7 | 288 | 3.7 | 99 |
| 9070XT | fixed | water_rf_0003 | 3000 | all_gpu | 2 | 8 | 604.7 | 13.3 | 134 | 449.6 | 70 |
| 9070XT | fixed | water_rf_0048 | 48000 | all_gpu | 8 | 8 | 544.0 | 0.3 | 260 | 209.2 | 92 |
| 9070XT | fixed | water_rf_0384 | 384000 | all_gpu | 8 | 8 | 81.3 | 6.4 | 173 | 47.0 | 88 |
| 9070XT | fixed | water_rf_1536 | 1536000 | all_gpu | 2 | 8 | 21.1 | 2.6 | 226 | 9.3 | 101 |
| 9070XT | fixed | benchSNC | 3363 | bonded_cpu | 2 | 8 | 433.0 | 0.1 | 132 | 329.3 | 70 |
| 9070XT | fixed | benchBNC | 43952 | bonded_cpu | 2 | 8 | 190.4 | 0.5 | 114 | 166.3 | 70 |
| 9070XT | fixed | benchMEM | 81743 | bonded_cpu | 1 | 8 | 192.7 | 0.6 | 161 | 119.7 | 77 |
| 9070XT | fixed | benchRIB | 2037824 | upd_cpu | 2 | 8 | 8.7 | 0.0 | 97 | 9.0 | 63 |
| 9070XT | fixed | benchPEP-h | 12495503 | all_gpu | 1 | 8 | 2.0 | 0.2 | 286 | 0.7 | 104 |
| 9070XT | fixed-fw97 | water_pme_0001.5 | 1533 | all_gpu | 2 | 8 | 484.3 | 0.2 | 106 | 456.9 | 65 |
| 9070XT | fixed-fw97 | water_pme_0003 | 3000 | all_gpu | 2 | 8 | 660.7 | 0.0 | 143 | 462.0 | 62 |
| 9070XT | fixed-fw97 | water_pme_0048 | 48000 | all_gpu | 2 | 8 | 528.1 | 0.0 | 249 | 212.1 | 78 |
| 9070XT | fixed-fw97 | water_pme_0384 | 384000 | all_gpu | 2 | 8 | 87.7 | 0.0 | 238 | 36.9 | 79 |
| 9070XT | fixed-fw97 | benchSNC | 3363 | upd_cpu | 2 | 8 | 371.3 | 0.8 | 122 | 303.1 | 65 |
| 9070XT | fixed-fw97 | benchBNC | 43952 | upd_cpu | 2 | 8 | 185.0 | 0.5 | 138 | 133.5 | 64 |
| 9070XT | fixed-fw97 | benchMEM | 81743 | upd_cpu | 2 | 8 | 167.4 | 0.4 | 166 | 100.8 | 65 |
| 9070XT | fixed-fw97 | benchRIB | 2037824 | upd_cpu | 2 | 8 | 8.0 | 0.1 | 74 | 10.9 | 60 |
| 9070XT | hip-default | water_pme_0003 | 3000 | all_gpu | 2 | 8 | 685.2 | 3.9 | 145 | 472.5 | 63 |
| 9070XT | hip-default | water_pme_0048 | 48000 | all_gpu | 2 | 8 | 150.2 | 0.1 | 184 | 81.6 | 67 |
| 9070XT | hip-default | water_pme_0384 | 384000 | all_gpu | 2 | 8 | 21.5 | 0.1 | 181 | 11.9 | 68 |
| 9070XT | hip-default | benchSNC | 3363 | upd_cpu | 2 | 8 | 385.0 | 0.2 | 123 | 313.0 | 64 |
| 9070XT | hip-default | benchBNC | 43952 | upd_cpu | 2 | 8 | 101.2 | 0.2 | 165 | 61.4 | 65 |
| 9070XT | hip-default | benchMEM | 81743 | upd_cpu | 2 | 8 | 77.2 | 0.1 | 162 | 47.7 | 65 |
| 9070XT | hip-default | benchRIB | 2037824 | upd_cpu | 2 | 8 | 5.0 | 0.0 | 105 | 4.8 | 63 |

## 2. Efecto de GPU_MAX_HW_QUEUES (% vs por defecto)

| GPU | build | sistema | modo | hilos | default ns/día | HWQ=1 | HWQ=2 | HWQ=4 | HWQ=8 |
|---|---|---|---|---|---|---|---|---|---|
| 7800XT | fixed | water_pme_0003 | all_gpu | 8 | 1565.8 | — | -4.2% | — | — |
| 7800XT | fixed | water_pme_0003 | upd_cpu | 8 | 1252.2 | — | -10.4% | — | — |
| 7800XT | fixed | water_pme_0006 | all_gpu | 8 | 1324.5 | — | — | — | — |
| 7800XT | fixed | water_pme_0012 | all_gpu | 8 | 986.1 | — | — | — | — |
| 7800XT | fixed | water_pme_0024 | all_gpu | 8 | 734.3 | — | — | — | — |
| 7800XT | fixed | water_pme_0048 | all_gpu | 8 | 500.7 | — | -2.0% | — | — |
| 7800XT | fixed | water_pme_0048 | upd_cpu | 8 | 353.4 | — | -3.2% | — | — |
| 7800XT | fixed | water_pme_0096 | all_gpu | 8 | 287.7 | — | — | — | — |
| 7800XT | fixed | water_pme_0192 | all_gpu | 8 | 148.2 | — | — | — | — |
| 7800XT | fixed | water_pme_0384 | all_gpu | 8 | 70.0 | — | -1.3% | — | — |
| 7800XT | fixed | water_pme_0384 | upd_cpu | 8 | 51.3 | — | -2.0% | — | — |
| 7800XT | fixed | water_pme_0768 | all_gpu | 8 | 35.2 | — | — | — | — |
| 7800XT | fixed | water_pme_1536 | all_gpu | 8 | 16.7 | — | -0.5% | — | — |
| 7800XT | fixed | water_pme_1536 | upd_cpu | 8 | 9.0 | — | -0.6% | — | — |
| 7800XT | fixed | water_rf_0003 | all_gpu | 8 | 2212.0 | — | — | — | — |
| 7800XT | fixed | water_rf_0048 | all_gpu | 8 | 560.9 | — | -0.8% | — | — |
| 7800XT | fixed | water_rf_0048 | upd_cpu | 8 | 427.7 | — | -0.3% | — | — |
| 7800XT | fixed | water_rf_0384 | all_gpu | 8 | 75.9 | — | — | — | — |
| 7800XT | fixed | benchSNC | upd_cpu | 8 | 767.7 | — | — | — | — |
| 7800XT | fixed | benchBNC | upd_cpu | 8 | 181.0 | — | — | — | — |
| 7800XT | fixed | benchMEM | upd_cpu | 8 | 184.9 | — | -2.0% | — | — |
| 7800XT | fixed | benchRIB | upd_cpu | 8 | 8.5 | — | — | — | — |
| 7800XT | hip-default | water_pme_0001.5 | all_gpu | 16 | 741.6 | -6.3% | -3.5% | +0.1% | +14.9% |
| 7800XT | hip-default | water_pme_0001.5 | all_gpu | 8 | 1662.0 | -19.9% | -6.5% | -0.0% | +0.2% |
| 7800XT | hip-default | water_pme_0001.5 | nb_only | 16 | 326.4 | +9.2% | +0.7% | +1.8% | +1.3% |
| 7800XT | hip-default | water_pme_0001.5 | nb_only | 8 | 1526.0 | -0.2% | -1.5% | +0.1% | -1.3% |
| 7800XT | hip-default | water_pme_0001.5 | upd_cpu | 16 | 259.2 | -1.5% | -5.8% | -1.3% | +21.8% |
| 7800XT | hip-default | water_pme_0001.5 | upd_cpu | 8 | 1361.5 | -10.8% | -12.1% | -0.0% | -0.6% |
| 7800XT | hip-default | water_pme_0003 | all_gpu | 16 | 722.0 | -6.1% | -2.3% | -0.6% | +15.7% |
| 7800XT | hip-default | water_pme_0003 | all_gpu | 8 | 1640.3 | -20.4% | -5.3% | -0.0% | +0.6% |
| 7800XT | hip-default | water_pme_0003 | nb_only | 16 | 328.1 | +10.5% | +5.6% | +11.8% | -5.1% |
| 7800XT | hip-default | water_pme_0003 | nb_only | 8 | 1282.2 | +0.7% | -3.2% | -0.7% | -2.4% |
| 7800XT | hip-default | water_pme_0003 | upd_cpu | 16 | 241.3 | +1.5% | -0.3% | +2.2% | +27.3% |
| 7800XT | hip-default | water_pme_0003 | upd_cpu | 8 | 1310.4 | -10.7% | -11.3% | -0.8% | +0.3% |
| 7800XT | hip-default | water_pme_0006 | all_gpu | 16 | 691.8 | -9.9% | -0.4% | -2.4% | +7.8% |
| 7800XT | hip-default | water_pme_0006 | all_gpu | 8 | 1328.6 | -14.6% | -2.4% | -0.3% | -0.1% |
| 7800XT | hip-default | water_pme_0006 | nb_only | 16 | 292.0 | +0.7% | -3.6% | +0.1% | +0.2% |
| 7800XT | hip-default | water_pme_0006 | nb_only | 8 | 901.1 | +3.0% | -0.0% | +0.1% | -1.7% |
| 7800XT | hip-default | water_pme_0006 | upd_cpu | 16 | 235.4 | -0.5% | -3.5% | -1.6% | +23.2% |
| 7800XT | hip-default | water_pme_0006 | upd_cpu | 8 | 1071.8 | -4.4% | -5.7% | -0.8% | -1.4% |
| 7800XT | hip-default | water_pme_0012 | all_gpu | 16 | 611.6 | -10.8% | -0.6% | +2.9% | +0.7% |
| 7800XT | hip-default | water_pme_0012 | all_gpu | 8 | 1006.2 | -13.4% | -3.5% | -0.2% | -0.6% |
| 7800XT | hip-default | water_pme_0012 | nb_only | 16 | 259.5 | +7.7% | -0.9% | +3.7% | -1.7% |
| 7800XT | hip-default | water_pme_0012 | nb_only | 8 | 566.5 | +1.1% | -0.3% | -0.1% | -0.6% |
| 7800XT | hip-default | water_pme_0012 | upd_cpu | 16 | 232.0 | -2.1% | +5.9% | +2.8% | +15.0% |
| 7800XT | hip-default | water_pme_0012 | upd_cpu | 8 | 805.6 | -4.7% | -5.3% | -0.8% | +0.6% |
| 7800XT | hip-default | water_pme_0024 | all_gpu | 16 | 526.5 | -8.6% | -3.3% | -0.6% | +0.7% |
| 7800XT | hip-default | water_pme_0024 | all_gpu | 8 | 743.6 | -10.3% | -2.9% | +0.1% | -0.4% |
| 7800XT | hip-default | water_pme_0024 | nb_only | 16 | 212.5 | -12.6% | -1.2% | +4.1% | +4.2% |
| 7800XT | hip-default | water_pme_0024 | nb_only | 8 | 364.2 | +0.8% | -0.3% | -0.1% | -1.1% |
| 7800XT | hip-default | water_pme_0024 | upd_cpu | 16 | 268.1 | -5.4% | -4.2% | +0.4% | -9.7% |
| 7800XT | hip-default | water_pme_0024 | upd_cpu | 8 | 560.8 | -5.3% | -5.0% | +0.1% | +0.5% |
| 7800XT | hip-default | water_pme_0048 | all_gpu | 16 | 429.5 | -8.6% | -1.5% | +0.8% | +1.9% |
| 7800XT | hip-default | water_pme_0048 | all_gpu | 8 | 505.3 | -7.7% | -2.4% | -0.1% | -0.0% |
| 7800XT | hip-default | water_pme_0048 | nb_only | 16 | 116.1 | -4.4% | +10.9% | +1.3% | +0.9% |
| 7800XT | hip-default | water_pme_0048 | nb_only | 8 | 215.0 | +0.5% | +1.3% | -1.2% | -0.2% |
| 7800XT | hip-default | water_pme_0048 | upd_cpu | 16 | 250.4 | -1.3% | -2.5% | +0.7% | +6.9% |
| 7800XT | hip-default | water_pme_0048 | upd_cpu | 8 | 356.1 | -2.9% | -3.0% | +1.4% | +2.1% |
| 7800XT | hip-default | water_pme_0096 | all_gpu | 16 | 249.4 | +0.6% | +5.2% | +0.4% | +8.4% |
| 7800XT | hip-default | water_pme_0096 | all_gpu | 8 | 287.5 | -5.5% | -1.7% | -0.1% | +0.0% |
| 7800XT | hip-default | water_pme_0096 | nb_only | 16 | 83.3 | -0.9% | +0.4% | +0.7% | +4.4% |
| 7800XT | hip-default | water_pme_0096 | nb_only | 8 | 125.7 | -3.0% | -0.4% | +0.8% | +0.5% |
| 7800XT | hip-default | water_pme_0096 | upd_cpu | 16 | 151.9 | +7.8% | +8.7% | +14.0% | +15.6% |
| 7800XT | hip-default | water_pme_0096 | upd_cpu | 8 | 209.1 | -2.9% | -2.3% | +0.1% | -0.1% |
| 7800XT | hip-default | water_pme_0192 | all_gpu | 16 | 138.6 | -0.6% | -2.0% | +0.4% | +0.6% |
| 7800XT | hip-default | water_pme_0192 | all_gpu | 8 | 148.5 | -2.3% | -0.8% | +0.8% | +0.4% |
| 7800XT | hip-default | water_pme_0192 | nb_only | 16 | 36.6 | +3.8% | +3.8% | +4.6% | +5.4% |
| 7800XT | hip-default | water_pme_0192 | nb_only | 8 | 49.5 | +0.4% | +0.3% | +0.7% | +1.3% |
| 7800XT | hip-default | water_pme_0192 | upd_cpu | 16 | 87.3 | +2.6% | -14.6% | +0.6% | +6.5% |
| 7800XT | hip-default | water_pme_0192 | upd_cpu | 8 | 111.7 | -2.4% | -2.5% | -0.4% | +0.2% |
| 7800XT | hip-default | water_pme_0384 | all_gpu | 16 | 69.4 | -3.7% | -1.4% | +0.2% | +0.8% |
| 7800XT | hip-default | water_pme_0384 | all_gpu | 8 | 70.5 | -3.6% | -1.5% | +0.0% | +0.8% |
| 7800XT | hip-default | water_pme_0384 | nb_only | 16 | 10.1 | +0.7% | +0.5% | +0.1% | -16.2% |
| 7800XT | hip-default | water_pme_0384 | nb_only | 8 | 11.9 | +1.2% | +1.3% | +1.1% | -17.3% |
| 7800XT | hip-default | water_pme_0384 | upd_cpu | 16 | 49.4 | -1.3% | -0.7% | -2.3% | +2.8% |
| 7800XT | hip-default | water_pme_0384 | upd_cpu | 8 | 51.5 | -0.7% | -1.9% | +1.3% | +2.5% |
| 7800XT | hip-default | water_pme_0768 | all_gpu | 16 | 34.7 | -2.3% | -1.4% | -0.1% | +0.5% |
| 7800XT | hip-default | water_pme_0768 | all_gpu | 8 | 34.7 | -2.5% | -1.3% | -0.1% | +0.2% |
| 7800XT | hip-default | water_pme_0768 | nb_only | 16 | 3.4 | -0.1% | -0.4% | +0.2% | +1.4% |
| 7800XT | hip-default | water_pme_0768 | nb_only | 8 | 3.9 | +0.2% | +0.3% | +0.1% | +0.2% |
| 7800XT | hip-default | water_pme_0768 | upd_cpu | 16 | 24.8 | -2.4% | -1.1% | -0.9% | +1.5% |
| 7800XT | hip-default | water_pme_0768 | upd_cpu | 8 | 25.5 | -1.6% | -1.9% | -0.1% | -0.6% |
| 7800XT | hip-default | water_pme_1536 | all_gpu | 16 | 17.0 | -1.9% | -0.7% | -0.2% | +0.2% |
| 7800XT | hip-default | water_pme_1536 | all_gpu | 8 | 16.9 | -1.4% | -0.7% | -0.2% | +0.0% |
| 7800XT | hip-default | water_pme_1536 | nb_only | 16 | 1.4 | -0.1% | +0.0% | -0.2% | +0.1% |
| 7800XT | hip-default | water_pme_1536 | nb_only | 8 | 1.6 | +0.1% | +0.1% | -0.1% | -0.5% |
| 7800XT | hip-default | water_pme_1536 | upd_cpu | 16 | 9.0 | +0.3% | -0.1% | +0.2% | +4.7% |
| 7800XT | hip-default | water_pme_1536 | upd_cpu | 8 | 9.5 | -0.4% | -0.4% | -0.2% | +4.0% |
| 7800XT | hip-default | water_pme_3072 | all_gpu | 16 | 7.9 | -0.7% | -1.2% | -0.0% | +0.1% |
| 7800XT | hip-default | water_pme_3072 | all_gpu | 8 | 7.9 | -0.7% | -1.1% | -0.2% | -0.3% |
| 7800XT | hip-default | water_pme_3072 | nb_only | 16 | 0.7 | +0.2% | -0.1% | +0.0% | +0.6% |
| 7800XT | hip-default | water_pme_3072 | nb_only | 8 | 0.8 | +0.3% | +0.1% | +0.2% | -0.1% |
| 7800XT | hip-default | water_pme_3072 | upd_cpu | 16 | 3.9 | +0.3% | +0.2% | +0.1% | +3.7% |
| 7800XT | hip-default | water_pme_3072 | upd_cpu | 8 | 4.0 | +0.4% | +0.1% | +0.1% | +3.7% |
| 7800XT | hip-default | water_rf_0003 | all_gpu | 16 | 945.6 | -4.7% | -0.1% | +0.1% | +1.9% |
| 7800XT | hip-default | water_rf_0003 | all_gpu | 8 | 2221.7 | -8.6% | -0.3% | -0.4% | -1.3% |
| 7800XT | hip-default | water_rf_0003 | upd_cpu | 16 | 620.0 | +1.8% | +0.2% | +0.0% | +4.2% |
| 7800XT | hip-default | water_rf_0003 | upd_cpu | 8 | 1780.6 | -2.3% | -0.2% | -0.1% | +0.5% |
| 7800XT | hip-default | water_rf_0048 | all_gpu | 16 | 410.4 | +6.0% | -0.2% | +6.0% | +13.1% |
| 7800XT | hip-default | water_rf_0048 | all_gpu | 8 | 578.2 | -4.1% | -0.3% | -0.5% | -0.2% |
| 7800XT | hip-default | water_rf_0048 | upd_cpu | 16 | 222.7 | -0.4% | -0.3% | +11.5% | +4.1% |
| 7800XT | hip-default | water_rf_0048 | upd_cpu | 8 | 435.4 | +0.1% | +0.2% | +0.2% | +0.1% |
| 7800XT | hip-default | water_rf_0384 | all_gpu | 16 | 79.9 | -2.1% | -0.4% | +0.2% | +3.1% |
| 7800XT | hip-default | water_rf_0384 | all_gpu | 8 | 78.2 | -0.6% | +0.5% | +1.1% | +3.7% |
| 7800XT | hip-default | water_rf_0384 | upd_cpu | 16 | 56.0 | +0.1% | -0.4% | -0.6% | +5.5% |
| 7800XT | hip-default | water_rf_0384 | upd_cpu | 8 | 57.0 | +0.3% | -0.1% | -0.0% | +3.9% |
| 7800XT | hip-default | water_rf_1536 | all_gpu | 16 | 19.8 | -1.8% | -0.4% | -0.2% | +1.7% |
| 7800XT | hip-default | water_rf_1536 | all_gpu | 8 | 18.9 | -1.1% | -0.4% | -0.3% | +0.9% |
| 7800XT | hip-default | water_rf_1536 | upd_cpu | 16 | 10.1 | +0.5% | -0.2% | +0.6% | +1.2% |
| 7800XT | hip-default | water_rf_1536 | upd_cpu | 8 | 10.5 | -0.0% | -0.2% | -0.1% | +3.8% |
| 7800XT | hip-default | benchSNC | bonded_cpu | 16 | 176.0 | -4.6% | -4.8% | -5.2% | -2.6% |
| 7800XT | hip-default | benchSNC | bonded_cpu | 8 | 697.6 | -4.2% | +2.4% | +3.0% | +3.5% |
| 7800XT | hip-default | benchSNC | nb_only | 16 | 155.8 | +0.3% | +11.4% | +1.7% | +2.8% |
| 7800XT | hip-default | benchSNC | nb_only | 8 | 618.2 | +2.0% | -2.0% | -0.4% | +0.4% |
| 7800XT | hip-default | benchSNC | upd_cpu | 16 | 216.5 | -0.3% | -0.2% | -0.3% | -1.3% |
| 7800XT | hip-default | benchSNC | upd_cpu | 8 | 758.6 | -5.9% | +3.9% | +4.1% | +4.9% |
| 7800XT | hip-default | benchBNC | bonded_cpu | 16 | 119.9 | -6.6% | +0.8% | +0.6% | +6.0% |
| 7800XT | hip-default | benchBNC | bonded_cpu | 8 | 190.7 | -2.1% | +1.2% | +0.9% | +5.7% |
| 7800XT | hip-default | benchBNC | nb_only | 16 | 70.6 | +8.3% | +1.9% | +3.1% | +5.7% |
| 7800XT | hip-default | benchBNC | nb_only | 8 | 120.8 | +0.1% | +0.0% | -0.5% | -2.2% |
| 7800XT | hip-default | benchBNC | upd_cpu | 16 | 122.7 | -2.0% | -0.9% | +1.0% | +5.7% |
| 7800XT | hip-default | benchBNC | upd_cpu | 8 | 186.0 | +1.7% | -1.0% | +5.9% | +10.3% |
| 7800XT | hip-default | benchMEM | bonded_cpu | 16 | 126.6 | -5.0% | -4.2% | -2.2% | +9.0% |
| 7800XT | hip-default | benchMEM | bonded_cpu | 8 | 192.9 | -2.7% | -2.0% | -2.1% | +2.0% |
| 7800XT | hip-default | benchMEM | nb_only | 16 | 66.7 | +6.7% | +9.2% | +3.3% | -10.3% |
| 7800XT | hip-default | benchMEM | nb_only | 8 | 111.0 | -0.1% | -0.8% | -2.0% | -0.8% |
| 7800XT | hip-default | benchMEM | upd_cpu | 16 | 148.1 | -2.7% | -7.8% | -5.6% | +8.3% |
| 7800XT | hip-default | benchMEM | upd_cpu | 8 | 185.7 | +2.5% | +0.1% | +6.2% | +7.8% |
| 7800XT | hip-default | benchRIB | bonded_cpu | 16 | 8.3 | -0.8% | -0.8% | -0.1% | +3.7% |
| 7800XT | hip-default | benchRIB | bonded_cpu | 8 | 8.6 | -0.9% | -0.6% | -0.0% | +2.7% |
| 7800XT | hip-default | benchRIB | nb_only | 16 | 1.2 | +0.1% | +0.3% | +0.1% | +0.5% |
| 7800XT | hip-default | benchRIB | nb_only | 8 | 1.3 | +0.3% | +0.4% | +0.3% | +0.0% |
| 7800XT | hip-default | benchRIB | upd_cpu | 16 | 8.2 | -1.6% | -0.7% | +0.4% | +4.1% |
| 7800XT | hip-default | benchRIB | upd_cpu | 8 | 8.5 | +1.3% | -1.1% | +2.1% | +4.7% |
| 7800XT | hip-default | benchPEP-h | all_gpu | 16 | 1.5 | +0.3% | -0.4% | -0.1% | -0.0% |
| 7800XT | hip-default | benchPEP-h | all_gpu | 8 | 1.4 | +0.9% | +0.1% | +0.4% | +0.5% |
| 7800XT | hip-default | benchPEP-h | bonded_cpu | 16 | 0.7 | +0.4% | +0.0% | -0.3% | +0.3% |
| 7800XT | hip-default | benchPEP-h | bonded_cpu | 8 | 0.8 | +0.4% | +0.5% | -0.3% | +0.8% |
| 7800XT | hip-default | benchPEP-h | nb_only | 16 | 0.2 | -0.2% | -0.2% | -0.2% | +0.2% |
| 7800XT | hip-default | benchPEP-h | nb_only | 8 | 0.2 | -0.2% | -0.2% | -0.4% | -0.4% |
| 7800XT | hip-default | benchPEP-h | upd_cpu | 16 | 0.8 | +0.3% | +0.5% | +0.1% | +0.6% |
| 7800XT | hip-default | benchPEP-h | upd_cpu | 8 | 0.8 | +0.1% | +0.3% | -0.1% | +0.4% |
| 7800XT | no-unsafe | water_pme_0001.5 | all_gpu | 8 | 1608.2 | — | -5.0% | — | — |
| 7800XT | no-unsafe | water_pme_0001.5 | nb_only | 8 | 1409.7 | — | -5.6% | — | — |
| 7800XT | no-unsafe | water_pme_0001.5 | upd_cpu | 8 | 1318.6 | — | -20.9% | — | — |
| 7800XT | no-unsafe | water_pme_0003 | all_gpu | 8 | 1442.5 | — | -5.0% | — | — |
| 7800XT | no-unsafe | water_pme_0003 | nb_only | 8 | 1161.8 | — | +4.9% | — | — |
| 7800XT | no-unsafe | water_pme_0003 | upd_cpu | 8 | 1196.1 | — | -18.5% | — | — |
| 7800XT | no-unsafe | water_pme_0006 | all_gpu | 8 | 1194.4 | — | +1.4% | — | — |
| 7800XT | no-unsafe | water_pme_0006 | nb_only | 8 | 894.1 | — | +1.6% | — | — |
| 7800XT | no-unsafe | water_pme_0006 | upd_cpu | 8 | 968.8 | — | -10.5% | — | — |
| 7800XT | no-unsafe | water_pme_0012 | all_gpu | 8 | 875.2 | — | -3.2% | — | — |
| 7800XT | no-unsafe | water_pme_0012 | nb_only | 8 | 570.4 | — | -0.0% | — | — |
| 7800XT | no-unsafe | water_pme_0012 | upd_cpu | 8 | 717.4 | — | -9.1% | — | — |
| 7800XT | no-unsafe | water_pme_0024 | all_gpu | 8 | 628.5 | — | -2.7% | — | — |
| 7800XT | no-unsafe | water_pme_0024 | nb_only | 8 | 363.1 | — | -0.0% | — | — |
| 7800XT | no-unsafe | water_pme_0024 | upd_cpu | 8 | 486.4 | — | -5.6% | — | — |
| 7800XT | no-unsafe | water_pme_0048 | all_gpu | 8 | 418.2 | — | -2.7% | — | — |
| 7800XT | no-unsafe | water_pme_0048 | nb_only | 8 | 217.7 | — | -0.0% | — | — |
| 7800XT | no-unsafe | water_pme_0048 | upd_cpu | 8 | 310.0 | — | -4.0% | — | — |
| 7800XT | no-unsafe | water_pme_0096 | all_gpu | 8 | 235.6 | — | -1.3% | — | — |
| 7800XT | no-unsafe | water_pme_0096 | nb_only | 8 | 120.2 | — | +0.4% | — | — |
| 7800XT | no-unsafe | water_pme_0096 | upd_cpu | 8 | 180.6 | — | -3.3% | — | — |
| 7800XT | no-unsafe | water_pme_0192 | all_gpu | 8 | 120.9 | — | -1.5% | — | — |
| 7800XT | no-unsafe | water_pme_0192 | nb_only | 8 | 46.3 | — | +1.1% | — | — |
| 7800XT | no-unsafe | water_pme_0192 | upd_cpu | 8 | 94.7 | — | -2.3% | — | — |
| 7800XT | no-unsafe | water_pme_0384 | all_gpu | 8 | 56.5 | — | -1.1% | — | — |
| 7800XT | no-unsafe | water_pme_0384 | nb_only | 8 | 9.8 | — | +0.0% | — | — |
| 7800XT | no-unsafe | water_pme_0384 | upd_cpu | 8 | 43.6 | — | -1.3% | — | — |
| 7800XT | no-unsafe | water_pme_0768 | all_gpu | 8 | 27.8 | — | -1.4% | — | — |
| 7800XT | no-unsafe | water_pme_0768 | nb_only | 8 | 3.9 | — | -0.3% | — | — |
| 7800XT | no-unsafe | water_pme_0768 | upd_cpu | 8 | 21.4 | — | -0.7% | — | — |
| 7800XT | no-unsafe | water_pme_1536 | all_gpu | 8 | 13.5 | — | -0.7% | — | — |
| 7800XT | no-unsafe | water_pme_1536 | nb_only | 8 | 1.6 | — | -0.1% | — | — |
| 7800XT | no-unsafe | water_pme_1536 | upd_cpu | 8 | 8.3 | — | -0.3% | — | — |
| 7800XT | no-unsafe | water_rf_0003 | all_gpu | 8 | 1758.4 | — | -0.5% | — | — |
| 7800XT | no-unsafe | water_rf_0003 | upd_cpu | 8 | 1458.5 | — | -0.6% | — | — |
| 7800XT | no-unsafe | water_rf_0048 | all_gpu | 8 | 508.0 | — | -2.4% | — | — |
| 7800XT | no-unsafe | water_rf_0048 | upd_cpu | 8 | 407.4 | — | -1.5% | — | — |
| 7800XT | no-unsafe | water_rf_0384 | all_gpu | 8 | 71.3 | — | -4.5% | — | — |
| 7800XT | no-unsafe | water_rf_0384 | upd_cpu | 8 | 51.2 | — | -2.2% | — | — |
| 7800XT | no-unsafe | benchSNC | bonded_cpu | 8 | 700.7 | — | -4.6% | — | — |
| 7800XT | no-unsafe | benchSNC | nb_only | 8 | 603.3 | — | +1.8% | — | — |
| 7800XT | no-unsafe | benchSNC | upd_cpu | 8 | 725.0 | — | +2.7% | — | — |
| 7800XT | no-unsafe | benchBNC | bonded_cpu | 8 | 178.2 | — | +1.6% | — | — |
| 7800XT | no-unsafe | benchBNC | nb_only | 8 | 121.5 | — | -1.4% | — | — |
| 7800XT | no-unsafe | benchBNC | upd_cpu | 8 | 180.2 | — | -0.1% | — | — |
| 7800XT | no-unsafe | benchMEM | bonded_cpu | 8 | 178.6 | — | -3.8% | — | — |
| 7800XT | no-unsafe | benchMEM | nb_only | 8 | 110.1 | — | +1.2% | — | — |
| 7800XT | no-unsafe | benchMEM | upd_cpu | 8 | 172.7 | — | -3.5% | — | — |
| 7800XT | no-unsafe | benchRIB | bonded_cpu | 8 | 7.6 | — | -0.3% | — | — |
| 7800XT | no-unsafe | benchRIB | nb_only | 8 | 1.4 | — | +0.1% | — | — |
| 7800XT | no-unsafe | benchRIB | upd_cpu | 8 | 7.6 | — | -0.2% | — | — |
| 9070XT | cas | water_pme_0001.5 | all_gpu | 8 | 523.0 | +23.1% | +47.3% | -7.7% | -14.9% |
| 9070XT | cas | water_pme_0001.5 | nb_only | 8 | 679.5 | +10.0% | +8.8% | -0.3% | +9.3% |
| 9070XT | cas | water_pme_0001.5 | upd_cpu | 8 | 412.9 | +46.0% | +23.4% | +20.9% | +21.6% |
| 9070XT | cas | water_pme_0003 | all_gpu | 8 | 447.8 | +24.8% | +45.8% | -16.8% | -6.4% |
| 9070XT | cas | water_pme_0003 | nb_only | 8 | 534.6 | +23.4% | +17.9% | +14.7% | +12.3% |
| 9070XT | cas | water_pme_0003 | upd_cpu | 8 | 413.6 | +17.2% | +29.9% | -3.0% | -17.7% |
| 9070XT | cas | water_pme_0006 | all_gpu | 8 | 425.1 | +55.3% | +83.8% | -1.0% | +7.1% |
| 9070XT | cas | water_pme_0006 | nb_only | 8 | 689.8 | +7.2% | +15.1% | +5.8% | +1.5% |
| 9070XT | cas | water_pme_0006 | upd_cpu | 8 | 386.3 | +58.8% | +56.3% | +3.7% | +1.2% |
| 9070XT | cas | water_pme_0012 | all_gpu | 8 | 499.2 | +23.9% | +42.1% | -20.9% | -10.6% |
| 9070XT | cas | water_pme_0012 | nb_only | 8 | 592.4 | +1.4% | +0.9% | +0.3% | -4.6% |
| 9070XT | cas | water_pme_0012 | upd_cpu | 8 | 415.3 | +31.1% | +32.0% | -4.4% | -1.8% |
| 9070XT | cas | water_pme_0024 | all_gpu | 8 | 359.8 | +30.6% | +43.9% | -9.2% | -1.1% |
| 9070XT | cas | water_pme_0024 | nb_only | 8 | 376.1 | +0.8% | +0.8% | +0.1% | -3.1% |
| 9070XT | cas | water_pme_0024 | upd_cpu | 8 | 304.0 | +31.4% | +31.5% | +0.4% | -0.3% |
| 9070XT | cas | water_pme_0048 | all_gpu | 8 | 261.3 | +13.0% | +20.7% | -12.0% | -6.6% |
| 9070XT | cas | water_pme_0048 | nb_only | 8 | 219.8 | +0.8% | +1.2% | -0.4% | -1.4% |
| 9070XT | cas | water_pme_0048 | upd_cpu | 8 | 197.3 | +24.1% | +23.6% | -0.8% | -0.6% |
| 9070XT | cas | water_pme_0096 | all_gpu | 8 | 149.3 | +11.8% | +16.0% | -5.7% | -4.6% |
| 9070XT | cas | water_pme_0096 | nb_only | 8 | 127.1 | -0.2% | +0.3% | -0.4% | -3.0% |
| 9070XT | cas | water_pme_0096 | upd_cpu | 8 | 113.8 | +16.9% | +17.0% | +0.1% | -0.0% |
| 9070XT | cas | water_pme_0192 | all_gpu | 8 | 84.8 | +13.9% | +15.4% | -0.2% | +0.1% |
| 9070XT | cas | water_pme_0192 | nb_only | 8 | 50.6 | +1.0% | -3.6% | +0.6% | +0.0% |
| 9070XT | cas | water_pme_0192 | upd_cpu | 8 | 70.7 | +6.3% | +6.5% | -0.2% | -0.3% |
| 9070XT | cas | water_pme_0384 | all_gpu | 8 | 44.7 | +5.7% | +6.7% | -1.4% | -3.2% |
| 9070XT | cas | water_pme_0384 | nb_only | 8 | 9.7 | +0.0% | +0.2% | +0.1% | -1.2% |
| 9070XT | cas | water_pme_0384 | upd_cpu | 8 | 35.6 | +5.8% | +5.6% | -0.0% | -0.1% |
| 9070XT | cas | water_pme_0768 | all_gpu | 8 | 22.8 | +2.6% | +3.1% | -0.6% | -1.9% |
| 9070XT | cas | water_pme_0768 | nb_only | 8 | 3.9 | -0.1% | -1.3% | +0.2% | +0.1% |
| 9070XT | cas | water_pme_0768 | upd_cpu | 8 | 17.7 | +2.9% | +2.9% | -0.2% | -0.2% |
| 9070XT | cas | water_pme_1536 | all_gpu | 8 | 11.6 | +1.5% | +1.9% | -0.3% | -2.0% |
| 9070XT | cas | water_pme_1536 | nb_only | 8 | 1.6 | +0.0% | -0.1% | -0.5% | -0.4% |
| 9070XT | cas | water_pme_1536 | upd_cpu | 8 | 7.2 | +2.1% | +2.3% | +0.0% | +0.0% |
| 9070XT | cas | water_pme_3072 | all_gpu | 8 | 5.6 | +1.8% | +2.0% | -0.9% | +1.8% |
| 9070XT | cas | water_pme_3072 | nb_only | 8 | 0.8 | -0.2% | -0.1% | +0.3% | +0.1% |
| 9070XT | cas | water_pme_3072 | upd_cpu | 8 | 3.2 | +1.2% | +1.4% | +0.0% | -0.0% |
| 9070XT | cas | water_rf_0003 | all_gpu | 8 | 447.0 | +44.5% | +47.8% | -1.1% | +47.7% |
| 9070XT | cas | water_rf_0003 | upd_cpu | 8 | 571.2 | +8.8% | +7.3% | -0.3% | +7.2% |
| 9070XT | cas | water_rf_0048 | all_gpu | 8 | 380.1 | +40.3% | +43.5% | +0.2% | +44.2% |
| 9070XT | cas | water_rf_0048 | upd_cpu | 8 | 402.7 | +2.9% | +2.9% | +0.1% | +2.8% |
| 9070XT | cas | water_rf_0384 | all_gpu | 8 | 78.9 | +7.0% | +8.2% | +0.6% | +8.7% |
| 9070XT | cas | water_rf_0384 | upd_cpu | 8 | 59.7 | +1.1% | +1.0% | +0.4% | +1.4% |
| 9070XT | cas | water_rf_1536 | all_gpu | 8 | 20.9 | +2.4% | +3.3% | +0.2% | +3.5% |
| 9070XT | cas | water_rf_1536 | upd_cpu | 8 | 10.6 | +0.2% | -0.5% | -0.5% | +0.7% |
| 9070XT | cas | benchSNC | bonded_cpu | 8 | 355.9 | +9.1% | +19.2% | -0.8% | -2.0% |
| 9070XT | cas | benchSNC | nb_only | 8 | 344.1 | +20.9% | +21.1% | +0.5% | +9.9% |
| 9070XT | cas | benchSNC | upd_cpu | 8 | 356.7 | +12.9% | +22.1% | -1.0% | +2.0% |
| 9070XT | cas | benchBNC | bonded_cpu | 8 | 162.6 | +2.6% | +8.6% | -0.1% | -1.2% |
| 9070XT | cas | benchBNC | nb_only | 8 | 123.5 | +0.8% | +1.0% | -3.2% | -0.5% |
| 9070XT | cas | benchBNC | upd_cpu | 8 | 156.6 | +3.1% | +10.4% | +0.4% | -0.3% |
| 9070XT | cas | benchMEM | bonded_cpu | 8 | 144.8 | +9.4% | +9.1% | +9.0% | -9.2% |
| 9070XT | cas | benchMEM | nb_only | 8 | 113.1 | +1.3% | +1.4% | -0.6% | -23.9% |
| 9070XT | cas | benchMEM | upd_cpu | 8 | 124.1 | +12.9% | +12.4% | -0.4% | +6.0% |
| 9070XT | cas | benchRIB | bonded_cpu | 8 | 7.7 | +3.3% | +3.1% | +0.1% | -0.0% |
| 9070XT | cas | benchRIB | nb_only | 8 | 1.4 | -0.7% | -0.1% | -0.3% | -0.6% |
| 9070XT | cas | benchRIB | upd_cpu | 8 | 7.6 | +3.9% | +3.8% | -0.4% | +2.0% |
| 9070XT | cas | benchPEP-h | all_gpu | 8 | 1.3 | +0.8% | +0.5% | +0.0% | +1.0% |
| 9070XT | cas | benchPEP-h | bonded_cpu | 8 | 0.7 | +2.3% | +2.0% | -0.1% | +2.3% |
| 9070XT | cas | benchPEP-h | nb_only | 8 | 0.2 | -0.2% | +0.2% | +0.4% | +0.4% |
| 9070XT | cas | benchPEP-h | upd_cpu | 8 | 0.7 | +1.9% | +2.3% | +0.0% | +2.1% |
| 9070XT | fixed | water_pme_0001.5 | all_gpu | 8 | 359.2 | +44.2% | +72.1% | +3.4% | +1.5% |
| 9070XT | fixed | water_pme_0001.5 | nb_only | 8 | 527.0 | -0.5% | -1.0% | -7.3% | +12.6% |
| 9070XT | fixed | water_pme_0001.5 | upd_cpu | 8 | 370.7 | +21.9% | +32.8% | +11.1% | +0.5% |
| 9070XT | fixed | water_pme_0003 | all_gpu | 8 | 365.9 | +48.3% | +67.5% | +1.7% | +11.1% |
| 9070XT | fixed | water_pme_0003 | nb_only | 8 | 563.9 | +18.0% | +16.5% | +5.7% | +4.6% |
| 9070XT | fixed | water_pme_0003 | upd_cpu | 8 | 436.1 | +33.5% | +28.9% | -3.3% | -4.2% |
| 9070XT | fixed | water_pme_0006 | all_gpu | 8 | 483.5 | +53.3% | +83.2% | -8.4% | -0.7% |
| 9070XT | fixed | water_pme_0006 | nb_only | 8 | 730.3 | +5.8% | +0.9% | +0.1% | +3.7% |
| 9070XT | fixed | water_pme_0006 | upd_cpu | 8 | 433.4 | +51.9% | +48.3% | -0.4% | +5.1% |
| 9070XT | fixed | water_pme_0012 | all_gpu | 8 | 533.1 | +42.3% | +67.2% | -23.6% | -23.9% |
| 9070XT | fixed | water_pme_0012 | nb_only | 8 | 595.7 | -1.4% | -0.8% | -0.5% | -4.9% |
| 9070XT | fixed | water_pme_0012 | upd_cpu | 8 | 489.0 | +34.4% | +32.8% | -1.0% | -0.8% |
| 9070XT | fixed | water_pme_0024 | all_gpu | 8 | 420.5 | +59.4% | +84.4% | -7.5% | +5.0% |
| 9070XT | fixed | water_pme_0024 | nb_only | 8 | 374.7 | +1.1% | +0.7% | -0.3% | -3.8% |
| 9070XT | fixed | water_pme_0024 | upd_cpu | 8 | 413.6 | +29.3% | +28.9% | -0.2% | -3.1% |
| 9070XT | fixed | water_pme_0048 | all_gpu | 8 | 363.7 | +35.5% | +49.5% | -10.9% | -5.1% |
| 9070XT | fixed | water_pme_0048 | nb_only | 8 | 217.9 | +1.1% | +1.0% | +0.0% | -0.9% |
| 9070XT | fixed | water_pme_0048 | upd_cpu | 8 | 298.3 | +23.4% | +22.9% | -0.4% | -1.4% |
| 9070XT | fixed | water_pme_0096 | all_gpu | 8 | 242.1 | +31.1% | +39.8% | -2.1% | -1.6% |
| 9070XT | fixed | water_pme_0096 | nb_only | 8 | 125.0 | +0.4% | -0.2% | -0.6% | -2.5% |
| 9070XT | fixed | water_pme_0096 | upd_cpu | 8 | 183.4 | +20.1% | +20.4% | +0.1% | +0.2% |
| 9070XT | fixed | water_pme_0192 | all_gpu | 8 | 147.8 | +21.6% | +24.5% | -1.9% | -0.5% |
| 9070XT | fixed | water_pme_0192 | nb_only | 8 | 49.6 | +0.5% | +0.1% | +0.5% | -1.4% |
| 9070XT | fixed | water_pme_0192 | upd_cpu | 8 | 108.5 | +12.4% | +12.4% | +0.1% | +0.3% |
| 9070XT | fixed | water_pme_0384 | all_gpu | 8 | 79.4 | +12.5% | +13.8% | -0.3% | -0.4% |
| 9070XT | fixed | water_pme_0384 | nb_only | 8 | 9.7 | +0.2% | +0.0% | +0.1% | -2.7% |
| 9070XT | fixed | water_pme_0384 | upd_cpu | 8 | 57.2 | +8.8% | +9.4% | -1.0% | +0.2% |
| 9070XT | fixed | water_pme_0768 | all_gpu | 8 | 43.4 | +3.4% | +4.3% | -1.6% | -2.0% |
| 9070XT | fixed | water_pme_0768 | nb_only | 8 | 3.8 | +0.1% | -0.2% | +0.1% | +0.1% |
| 9070XT | fixed | water_pme_0768 | upd_cpu | 8 | 28.2 | +3.8% | +3.3% | -0.2% | -0.1% |
| 9070XT | fixed | water_pme_1536 | all_gpu | 8 | 21.4 | +2.7% | +4.2% | +0.9% | -3.3% |
| 9070XT | fixed | water_pme_1536 | nb_only | 8 | 1.6 | +0.1% | -0.2% | -0.4% | -0.1% |
| 9070XT | fixed | water_pme_1536 | upd_cpu | 8 | 9.5 | +1.7% | +2.5% | -0.1% | -0.1% |
| 9070XT | fixed | water_pme_3072 | all_gpu | 8 | 10.6 | -0.2% | +0.1% | -5.0% | -0.1% |
| 9070XT | fixed | water_pme_3072 | nb_only | 8 | 0.8 | +0.0% | -0.2% | +0.0% | +0.3% |
| 9070XT | fixed | water_pme_3072 | upd_cpu | 8 | 4.2 | +1.8% | +1.7% | +0.2% | +0.3% |
| 9070XT | fixed | water_rf_0003 | all_gpu | 8 | 410.7 | +44.1% | +47.2% | +0.2% | +44.5% |
| 9070XT | fixed | water_rf_0003 | upd_cpu | 8 | 524.2 | +8.2% | +7.9% | +0.3% | +7.9% |
| 9070XT | fixed | water_rf_0048 | all_gpu | 8 | 380.9 | +40.2% | +42.8% | -0.5% | +42.8% |
| 9070XT | fixed | water_rf_0048 | upd_cpu | 8 | 399.5 | +2.6% | +2.7% | +0.1% | +2.4% |
| 9070XT | fixed | water_rf_0384 | all_gpu | 8 | 75.6 | +6.5% | +7.3% | +0.0% | +7.6% |
| 9070XT | fixed | water_rf_0384 | upd_cpu | 8 | 56.7 | -1.9% | +0.5% | +2.6% | +2.4% |
| 9070XT | fixed | water_rf_1536 | all_gpu | 8 | 20.6 | +2.0% | +2.5% | -0.4% | +2.5% |
| 9070XT | fixed | water_rf_1536 | upd_cpu | 8 | 10.0 | +0.8% | -0.2% | -0.7% | -0.1% |
| 9070XT | fixed | benchSNC | bonded_cpu | 8 | 336.8 | +16.7% | +28.6% | +1.0% | +4.6% |
| 9070XT | fixed | benchSNC | nb_only | 8 | 413.7 | +0.4% | +0.0% | -17.4% | -17.5% |
| 9070XT | fixed | benchSNC | upd_cpu | 8 | 285.9 | +39.3% | +44.1% | +9.4% | +27.5% |
| 9070XT | fixed | benchBNC | bonded_cpu | 8 | 179.2 | +2.2% | +6.2% | -0.1% | +0.4% |
| 9070XT | fixed | benchBNC | nb_only | 8 | 120.9 | +3.0% | +6.1% | -1.4% | +2.7% |
| 9070XT | fixed | benchBNC | upd_cpu | 8 | 170.3 | +4.0% | +10.1% | -0.2% | +0.4% |
| 9070XT | fixed | benchMEM | bonded_cpu | 8 | 190.4 | +1.3% | -0.1% | +0.3% | -17.3% |
| 9070XT | fixed | benchMEM | nb_only | 8 | 112.9 | -0.4% | -0.3% | -0.8% | -2.2% |
| 9070XT | fixed | benchMEM | upd_cpu | 8 | 143.9 | +16.1% | +16.9% | +0.1% | +8.8% |
| 9070XT | fixed | benchRIB | bonded_cpu | 8 | 8.1 | +4.6% | +4.6% | -0.1% | +0.2% |
| 9070XT | fixed | benchRIB | nb_only | 8 | 1.3 | +1.3% | -0.1% | -0.0% | -0.1% |
| 9070XT | fixed | benchRIB | upd_cpu | 8 | 8.3 | +4.7% | +4.8% | -0.3% | +0.4% |
| 9070XT | fixed | benchPEP-h | all_gpu | 8 | 2.0 | +0.5% | -0.3% | +0.3% | +0.3% |
| 9070XT | fixed | benchPEP-h | bonded_cpu | 8 | 0.9 | +1.8% | +3.5% | +0.9% | +1.8% |
| 9070XT | fixed | benchPEP-h | nb_only | 8 | 0.2 | -0.2% | -1.1% | -1.1% | -0.9% |
| 9070XT | fixed | benchPEP-h | upd_cpu | 8 | 0.9 | +0.6% | +1.0% | +0.0% | +1.1% |
| 9070XT | fixed-fw97 | water_pme_0003 | all_gpu | 8 | 305.0 | — | +116.6% | — | — |
| 9070XT | fixed-fw97 | water_pme_0048 | all_gpu | 8 | 323.8 | — | +63.1% | — | — |
| 9070XT | fixed-fw97 | water_pme_0384 | all_gpu | 8 | 76.7 | — | +14.4% | — | — |
| 9070XT | hip-default | water_pme_0003 | all_gpu | 8 | 333.9 | — | +105.2% | — | — |
| 9070XT | hip-default | water_pme_0003 | upd_cpu | 8 | 227.0 | — | +126.9% | — | — |
| 9070XT | hip-default | water_pme_0048 | all_gpu | 8 | 129.6 | — | +15.9% | — | — |
| 9070XT | hip-default | water_pme_0048 | upd_cpu | 8 | 127.9 | — | +4.8% | — | — |
| 9070XT | hip-default | water_pme_0384 | all_gpu | 8 | 20.8 | — | +3.5% | — | — |
| 9070XT | hip-default | water_pme_0384 | upd_cpu | 8 | 18.5 | — | +3.0% | — | — |
| 9070XT | hip-default | benchSNC | upd_cpu | 8 | 290.4 | — | +32.6% | — | — |
| 9070XT | hip-default | benchBNC | upd_cpu | 8 | 97.8 | — | +3.5% | — | — |
| 9070XT | hip-default | benchMEM | upd_cpu | 8 | 74.7 | — | +3.4% | — | — |
| 9070XT | hip-default | benchRIB | upd_cpu | 8 | 5.0 | — | +0.6% | — | — |

## 3. Modos de offload (HWQ por defecto)

| GPU | build | sistema | hilos | all_gpu | upd_cpu | bonded_cpu | nb_only | pmefft_cpu | sep_pme |
|---|---|---|---|---|---|---|---|---|---|
| 7800XT | fixed | water_pme_0003 | 8 | 1565.8 | 1252.2 | — | — | — | — |
| 7800XT | fixed | water_pme_0006 | 8 | 1324.5 | — | — | — | — | — |
| 7800XT | fixed | water_pme_0012 | 8 | 986.1 | — | — | — | — | — |
| 7800XT | fixed | water_pme_0024 | 8 | 734.3 | — | — | — | — | — |
| 7800XT | fixed | water_pme_0048 | 8 | 500.7 | 353.4 | — | — | — | — |
| 7800XT | fixed | water_pme_0096 | 8 | 287.7 | — | — | — | — | — |
| 7800XT | fixed | water_pme_0192 | 8 | 148.2 | — | — | — | — | — |
| 7800XT | fixed | water_pme_0384 | 8 | 70.0 | 51.3 | — | — | — | — |
| 7800XT | fixed | water_pme_0768 | 8 | 35.2 | — | — | — | — | — |
| 7800XT | fixed | water_pme_1536 | 8 | 16.7 | 9.0 | — | — | — | — |
| 7800XT | fixed | water_rf_0003 | 8 | 2212.0 | — | — | — | — | — |
| 7800XT | fixed | water_rf_0048 | 8 | 560.9 | 427.7 | — | — | — | — |
| 7800XT | fixed | water_rf_0384 | 8 | 75.9 | — | — | — | — | — |
| 7800XT | fixed | benchSNC | 8 | — | 767.7 | — | — | — | — |
| 7800XT | fixed | benchBNC | 8 | — | 181.0 | — | — | — | — |
| 7800XT | fixed | benchMEM | 8 | — | 184.9 | — | — | — | — |
| 7800XT | fixed | benchRIB | 8 | — | 8.5 | — | — | — | — |
| 7800XT | hip-default | water_pme_0001.5 | 16 | 741.6 | 259.2 | — | 326.4 | — | — |
| 7800XT | hip-default | water_pme_0001.5 | 8 | 1662.0 | 1361.5 | — | 1526.0 | — | — |
| 7800XT | hip-default | water_pme_0003 | 16 | 722.0 | 241.3 | — | 328.1 | — | — |
| 7800XT | hip-default | water_pme_0003 | 8 | 1640.3 | 1310.4 | — | 1282.2 | — | — |
| 7800XT | hip-default | water_pme_0006 | 16 | 691.8 | 235.4 | — | 292.0 | — | — |
| 7800XT | hip-default | water_pme_0006 | 8 | 1328.6 | 1071.8 | — | 901.1 | — | — |
| 7800XT | hip-default | water_pme_0012 | 16 | 611.6 | 232.0 | — | 259.5 | — | — |
| 7800XT | hip-default | water_pme_0012 | 8 | 1006.2 | 805.6 | — | 566.5 | — | — |
| 7800XT | hip-default | water_pme_0024 | 16 | 526.5 | 268.1 | — | 212.5 | — | — |
| 7800XT | hip-default | water_pme_0024 | 8 | 743.6 | 560.8 | — | 364.2 | — | — |
| 7800XT | hip-default | water_pme_0048 | 16 | 429.5 | 250.4 | — | 116.1 | — | — |
| 7800XT | hip-default | water_pme_0048 | 8 | 505.3 | 356.1 | — | 215.0 | — | — |
| 7800XT | hip-default | water_pme_0096 | 16 | 249.4 | 151.9 | — | 83.3 | — | — |
| 7800XT | hip-default | water_pme_0096 | 8 | 287.5 | 209.1 | — | 125.7 | — | — |
| 7800XT | hip-default | water_pme_0192 | 16 | 138.6 | 87.3 | — | 36.6 | — | — |
| 7800XT | hip-default | water_pme_0192 | 8 | 148.5 | 111.7 | — | 49.5 | — | — |
| 7800XT | hip-default | water_pme_0384 | 16 | 69.4 | 49.4 | — | 10.1 | — | — |
| 7800XT | hip-default | water_pme_0384 | 8 | 70.5 | 51.5 | — | 11.9 | — | — |
| 7800XT | hip-default | water_pme_0768 | 16 | 34.7 | 24.8 | — | 3.4 | — | — |
| 7800XT | hip-default | water_pme_0768 | 8 | 34.7 | 25.5 | — | 3.9 | — | — |
| 7800XT | hip-default | water_pme_1536 | 16 | 17.0 | 9.0 | — | 1.4 | — | — |
| 7800XT | hip-default | water_pme_1536 | 8 | 16.9 | 9.5 | — | 1.6 | — | — |
| 7800XT | hip-default | water_pme_3072 | 16 | 7.9 | 3.9 | — | 0.7 | — | — |
| 7800XT | hip-default | water_pme_3072 | 8 | 7.9 | 4.0 | — | 0.8 | — | — |
| 7800XT | hip-default | water_rf_0003 | 16 | 945.6 | 620.0 | — | — | — | — |
| 7800XT | hip-default | water_rf_0003 | 8 | 2221.7 | 1780.6 | — | — | — | — |
| 7800XT | hip-default | water_rf_0048 | 16 | 410.4 | 222.7 | — | — | — | — |
| 7800XT | hip-default | water_rf_0048 | 8 | 578.2 | 435.4 | — | — | — | — |
| 7800XT | hip-default | water_rf_0384 | 16 | 79.9 | 56.0 | — | — | — | — |
| 7800XT | hip-default | water_rf_0384 | 8 | 78.2 | 57.0 | — | — | — | — |
| 7800XT | hip-default | water_rf_1536 | 16 | 19.8 | 10.1 | — | — | — | — |
| 7800XT | hip-default | water_rf_1536 | 8 | 18.9 | 10.5 | — | — | — | — |
| 7800XT | hip-default | benchSNC | 16 | — | 216.5 | 176.0 | 155.8 | — | — |
| 7800XT | hip-default | benchSNC | 8 | — | 758.6 | 697.6 | 618.2 | — | — |
| 7800XT | hip-default | benchBNC | 16 | — | 122.7 | 119.9 | 70.6 | — | — |
| 7800XT | hip-default | benchBNC | 8 | — | 186.0 | 190.7 | 120.8 | — | — |
| 7800XT | hip-default | benchMEM | 16 | — | 148.1 | 126.6 | 66.7 | — | — |
| 7800XT | hip-default | benchMEM | 8 | — | 185.7 | 192.9 | 111.0 | — | — |
| 7800XT | hip-default | benchRIB | 16 | — | 8.2 | 8.3 | 1.2 | — | — |
| 7800XT | hip-default | benchRIB | 8 | — | 8.5 | 8.6 | 1.3 | — | — |
| 7800XT | hip-default | benchPEP-h | 16 | 1.5 | 0.8 | 0.7 | 0.2 | — | — |
| 7800XT | hip-default | benchPEP-h | 8 | 1.4 | 0.8 | 0.8 | 0.2 | — | — |
| 7800XT | no-unsafe | water_pme_0001.5 | 8 | 1608.2 | 1318.6 | — | 1409.7 | — | — |
| 7800XT | no-unsafe | water_pme_0003 | 8 | 1442.5 | 1196.1 | — | 1161.8 | — | — |
| 7800XT | no-unsafe | water_pme_0006 | 8 | 1194.4 | 968.8 | — | 894.1 | — | — |
| 7800XT | no-unsafe | water_pme_0012 | 8 | 875.2 | 717.4 | — | 570.4 | — | — |
| 7800XT | no-unsafe | water_pme_0024 | 8 | 628.5 | 486.4 | — | 363.1 | — | — |
| 7800XT | no-unsafe | water_pme_0048 | 8 | 418.2 | 310.0 | — | 217.7 | — | — |
| 7800XT | no-unsafe | water_pme_0096 | 8 | 235.6 | 180.6 | — | 120.2 | — | — |
| 7800XT | no-unsafe | water_pme_0192 | 8 | 120.9 | 94.7 | — | 46.3 | — | — |
| 7800XT | no-unsafe | water_pme_0384 | 8 | 56.5 | 43.6 | — | 9.8 | — | — |
| 7800XT | no-unsafe | water_pme_0768 | 8 | 27.8 | 21.4 | — | 3.9 | — | — |
| 7800XT | no-unsafe | water_pme_1536 | 8 | 13.5 | 8.3 | — | 1.6 | — | — |
| 7800XT | no-unsafe | water_rf_0003 | 8 | 1758.4 | 1458.5 | — | — | — | — |
| 7800XT | no-unsafe | water_rf_0048 | 8 | 508.0 | 407.4 | — | — | — | — |
| 7800XT | no-unsafe | water_rf_0384 | 8 | 71.3 | 51.2 | — | — | — | — |
| 7800XT | no-unsafe | benchSNC | 8 | — | 725.0 | 700.7 | 603.3 | — | — |
| 7800XT | no-unsafe | benchBNC | 8 | — | 180.2 | 178.2 | 121.5 | — | — |
| 7800XT | no-unsafe | benchMEM | 8 | — | 172.7 | 178.6 | 110.1 | — | — |
| 7800XT | no-unsafe | benchRIB | 8 | — | 7.6 | 7.6 | 1.4 | — | — |
| 9070XT | cas | water_pme_0001.5 | 8 | 523.0 | 412.9 | — | 679.5 | — | — |
| 9070XT | cas | water_pme_0003 | 8 | 447.8 | 413.6 | — | 534.6 | — | — |
| 9070XT | cas | water_pme_0006 | 8 | 425.1 | 386.3 | — | 689.8 | — | — |
| 9070XT | cas | water_pme_0012 | 8 | 499.2 | 415.3 | — | 592.4 | — | — |
| 9070XT | cas | water_pme_0024 | 8 | 359.8 | 304.0 | — | 376.1 | — | — |
| 9070XT | cas | water_pme_0048 | 8 | 261.3 | 197.3 | — | 219.8 | — | — |
| 9070XT | cas | water_pme_0096 | 8 | 149.3 | 113.8 | — | 127.1 | — | — |
| 9070XT | cas | water_pme_0192 | 8 | 84.8 | 70.7 | — | 50.6 | — | — |
| 9070XT | cas | water_pme_0384 | 8 | 44.7 | 35.6 | — | 9.7 | — | — |
| 9070XT | cas | water_pme_0768 | 8 | 22.8 | 17.7 | — | 3.9 | — | — |
| 9070XT | cas | water_pme_1536 | 8 | 11.6 | 7.2 | — | 1.6 | — | — |
| 9070XT | cas | water_pme_3072 | 8 | 5.6 | 3.2 | — | 0.8 | — | — |
| 9070XT | cas | water_rf_0003 | 8 | 447.0 | 571.2 | — | — | — | — |
| 9070XT | cas | water_rf_0048 | 8 | 380.1 | 402.7 | — | — | — | — |
| 9070XT | cas | water_rf_0384 | 8 | 78.9 | 59.7 | — | — | — | — |
| 9070XT | cas | water_rf_1536 | 8 | 20.9 | 10.6 | — | — | — | — |
| 9070XT | cas | benchSNC | 8 | — | 356.7 | 355.9 | 344.1 | — | — |
| 9070XT | cas | benchBNC | 8 | — | 156.6 | 162.6 | 123.5 | — | — |
| 9070XT | cas | benchMEM | 8 | — | 124.1 | 144.8 | 113.1 | — | — |
| 9070XT | cas | benchRIB | 8 | — | 7.6 | 7.7 | 1.4 | — | — |
| 9070XT | cas | benchPEP-h | 8 | 1.3 | 0.7 | 0.7 | 0.2 | — | — |
| 9070XT | fixed | water_pme_0001.5 | 8 | 359.2 | 370.7 | — | 527.0 | — | — |
| 9070XT | fixed | water_pme_0003 | 8 | 365.9 | 436.1 | — | 563.9 | — | — |
| 9070XT | fixed | water_pme_0006 | 8 | 483.5 | 433.4 | — | 730.3 | — | — |
| 9070XT | fixed | water_pme_0012 | 8 | 533.1 | 489.0 | — | 595.7 | — | — |
| 9070XT | fixed | water_pme_0024 | 8 | 420.5 | 413.6 | — | 374.7 | — | — |
| 9070XT | fixed | water_pme_0048 | 8 | 363.7 | 298.3 | — | 217.9 | — | — |
| 9070XT | fixed | water_pme_0096 | 8 | 242.1 | 183.4 | — | 125.0 | — | — |
| 9070XT | fixed | water_pme_0192 | 8 | 147.8 | 108.5 | — | 49.6 | — | — |
| 9070XT | fixed | water_pme_0384 | 8 | 79.4 | 57.2 | — | 9.7 | — | — |
| 9070XT | fixed | water_pme_0768 | 8 | 43.4 | 28.2 | — | 3.8 | — | — |
| 9070XT | fixed | water_pme_1536 | 8 | 21.4 | 9.5 | — | 1.6 | — | — |
| 9070XT | fixed | water_pme_3072 | 8 | 10.6 | 4.2 | — | 0.8 | — | — |
| 9070XT | fixed | water_rf_0003 | 8 | 410.7 | 524.2 | — | — | — | — |
| 9070XT | fixed | water_rf_0048 | 8 | 380.9 | 399.5 | — | — | — | — |
| 9070XT | fixed | water_rf_0384 | 8 | 75.6 | 56.7 | — | — | — | — |
| 9070XT | fixed | water_rf_1536 | 8 | 20.6 | 10.0 | — | — | — | — |
| 9070XT | fixed | benchSNC | 8 | — | 285.9 | 336.8 | 413.7 | — | — |
| 9070XT | fixed | benchBNC | 8 | — | 170.3 | 179.2 | 120.9 | — | — |
| 9070XT | fixed | benchMEM | 8 | — | 143.9 | 190.4 | 112.9 | — | — |
| 9070XT | fixed | benchRIB | 8 | — | 8.3 | 8.1 | 1.3 | — | — |
| 9070XT | fixed | benchPEP-h | 8 | 2.0 | 0.9 | 0.9 | 0.2 | — | — |
| 9070XT | fixed-fw97 | water_pme_0003 | 8 | 305.0 | — | — | — | — | — |
| 9070XT | fixed-fw97 | water_pme_0048 | 8 | 323.8 | — | — | — | — | — |
| 9070XT | fixed-fw97 | water_pme_0384 | 8 | 76.7 | — | — | — | — | — |
| 9070XT | hip-default | water_pme_0003 | 8 | 333.9 | 227.0 | — | — | — | — |
| 9070XT | hip-default | water_pme_0048 | 8 | 129.6 | 127.9 | — | — | — | — |
| 9070XT | hip-default | water_pme_0384 | 8 | 20.8 | 18.5 | — | — | — | — |
| 9070XT | hip-default | benchSNC | 8 | — | 290.4 | — | — | — | — |
| 9070XT | hip-default | benchBNC | 8 | — | 97.8 | — | — | — | — |
| 9070XT | hip-default | benchMEM | 8 | — | 74.7 | — | — | — | — |
| 9070XT | hip-default | benchRIB | 8 | — | 5.0 | — | — | — | — |

## 4. Comparación 9070XT vs 7800XT (misma configuración)

| build | sistema | modo | HWQ | hilos | 7800XT | 9070XT | 9070XT/7800XT |
|---|---|---|---|---|---|---|---|
| fixed | water_pme_0003 | all_gpu | 2 | 8 | 1499.9 | 612.8 | 0.41x |
| fixed | water_pme_0003 | all_gpu | default | 8 | 1565.8 | 365.9 | 0.23x |
| fixed | water_pme_0003 | upd_cpu | 2 | 8 | 1121.3 | 562.2 | 0.50x |
| fixed | water_pme_0003 | upd_cpu | default | 8 | 1252.2 | 436.1 | 0.35x |
| fixed | water_pme_0006 | all_gpu | default | 8 | 1324.5 | 483.5 | 0.37x |
| fixed | water_pme_0012 | all_gpu | default | 8 | 986.1 | 533.1 | 0.54x |
| fixed | water_pme_0024 | all_gpu | default | 8 | 734.3 | 420.5 | 0.57x |
| fixed | water_pme_0048 | all_gpu | 2 | 8 | 490.7 | 543.7 | 1.11x |
| fixed | water_pme_0048 | all_gpu | default | 8 | 500.7 | 363.7 | 0.73x |
| fixed | water_pme_0048 | upd_cpu | 2 | 8 | 341.9 | 366.7 | 1.07x |
| fixed | water_pme_0048 | upd_cpu | default | 8 | 353.4 | 298.3 | 0.84x |
| fixed | water_pme_0096 | all_gpu | default | 8 | 287.7 | 242.1 | 0.84x |
| fixed | water_pme_0192 | all_gpu | default | 8 | 148.2 | 147.8 | 1.00x |
| fixed | water_pme_0384 | all_gpu | 2 | 8 | 69.1 | 90.4 | 1.31x |
| fixed | water_pme_0384 | all_gpu | default | 8 | 70.0 | 79.4 | 1.13x |
| fixed | water_pme_0384 | upd_cpu | 2 | 8 | 50.2 | 62.6 | 1.25x |
| fixed | water_pme_0384 | upd_cpu | default | 8 | 51.3 | 57.2 | 1.12x |
| fixed | water_pme_0768 | all_gpu | default | 8 | 35.2 | 43.4 | 1.23x |
| fixed | water_pme_1536 | all_gpu | 2 | 8 | 16.7 | 22.3 | 1.34x |
| fixed | water_pme_1536 | all_gpu | default | 8 | 16.7 | 21.4 | 1.28x |
| fixed | water_pme_1536 | upd_cpu | 2 | 8 | 8.9 | 9.8 | 1.10x |
| fixed | water_pme_1536 | upd_cpu | default | 8 | 9.0 | 9.5 | 1.06x |
| fixed | water_rf_0003 | all_gpu | default | 8 | 2212.0 | 410.7 | 0.19x |
| fixed | water_rf_0048 | all_gpu | 2 | 8 | 556.4 | 543.7 | 0.98x |
| fixed | water_rf_0048 | all_gpu | default | 8 | 560.9 | 380.9 | 0.68x |
| fixed | water_rf_0048 | upd_cpu | 2 | 8 | 426.5 | 410.2 | 0.96x |
| fixed | water_rf_0048 | upd_cpu | default | 8 | 427.7 | 399.5 | 0.93x |
| fixed | water_rf_0384 | all_gpu | default | 8 | 75.9 | 75.6 | 1.00x |
| fixed | benchSNC | upd_cpu | default | 8 | 767.7 | 285.9 | 0.37x |
| fixed | benchBNC | upd_cpu | default | 8 | 181.0 | 170.3 | 0.94x |
| fixed | benchMEM | upd_cpu | 2 | 8 | 181.2 | 168.2 | 0.93x |
| fixed | benchMEM | upd_cpu | default | 8 | 184.9 | 143.9 | 0.78x |
| fixed | benchRIB | upd_cpu | default | 8 | 8.5 | 8.3 | 0.97x |
| hip-default | water_pme_0003 | all_gpu | 2 | 8 | 1553.4 | 685.2 | 0.44x |
| hip-default | water_pme_0003 | all_gpu | default | 8 | 1640.3 | 333.9 | 0.20x |
| hip-default | water_pme_0003 | upd_cpu | 2 | 8 | 1161.8 | 515.1 | 0.44x |
| hip-default | water_pme_0003 | upd_cpu | default | 8 | 1310.4 | 227.0 | 0.17x |
| hip-default | water_pme_0048 | all_gpu | 2 | 8 | 493.0 | 150.2 | 0.30x |
| hip-default | water_pme_0048 | all_gpu | default | 8 | 505.3 | 129.6 | 0.26x |
| hip-default | water_pme_0048 | upd_cpu | 2 | 8 | 345.5 | 134.1 | 0.39x |
| hip-default | water_pme_0048 | upd_cpu | default | 8 | 356.1 | 127.9 | 0.36x |
| hip-default | water_pme_0384 | all_gpu | 2 | 8 | 69.4 | 21.5 | 0.31x |
| hip-default | water_pme_0384 | all_gpu | default | 8 | 70.5 | 20.8 | 0.29x |
| hip-default | water_pme_0384 | upd_cpu | 2 | 8 | 50.5 | 19.0 | 0.38x |
| hip-default | water_pme_0384 | upd_cpu | default | 8 | 51.5 | 18.5 | 0.36x |
| hip-default | benchSNC | upd_cpu | 2 | 8 | 787.9 | 385.0 | 0.49x |
| hip-default | benchSNC | upd_cpu | default | 8 | 758.6 | 290.4 | 0.38x |
| hip-default | benchBNC | upd_cpu | 2 | 8 | 184.2 | 101.2 | 0.55x |
| hip-default | benchBNC | upd_cpu | default | 8 | 186.0 | 97.8 | 0.53x |
| hip-default | benchMEM | upd_cpu | 2 | 8 | 186.0 | 77.2 | 0.42x |
| hip-default | benchMEM | upd_cpu | default | 8 | 185.7 | 74.7 | 0.40x |
| hip-default | benchRIB | upd_cpu | 2 | 8 | 8.4 | 5.0 | 0.60x |
| hip-default | benchRIB | upd_cpu | default | 8 | 8.5 | 5.0 | 0.59x |

## Nota: configuraciones medidas con -notunepme

El ajuste automático de PME no terminaba a tiempo; se midieron sin él (puede subestimar algo el rendimiento).

- 7800XT water_pme_1536 upd_cpu HWQ=2 hilos=8 (2/3 corridas)
- 7800XT water_pme_1536 upd_cpu HWQ=default hilos=8 (2/3 corridas)
- 7800XT benchRIB upd_cpu HWQ=default hilos=8 (2/2 corridas)
- 7800XT water_pme_0384 nb_only HWQ=1 hilos=16 (1/2 corridas)
- 7800XT water_pme_0384 nb_only HWQ=1 hilos=8 (1/2 corridas)
- 7800XT water_pme_0384 nb_only HWQ=2 hilos=16 (1/2 corridas)
- 7800XT water_pme_0384 nb_only HWQ=2 hilos=8 (1/2 corridas)
- 7800XT water_pme_0384 nb_only HWQ=4 hilos=16 (1/2 corridas)
- 7800XT water_pme_0384 nb_only HWQ=4 hilos=8 (1/2 corridas)
- 7800XT water_pme_0384 nb_only HWQ=8 hilos=16 (2/2 corridas)
- 7800XT water_pme_0384 nb_only HWQ=8 hilos=8 (2/2 corridas)
- 7800XT water_pme_0384 nb_only HWQ=default hilos=16 (1/2 corridas)
- 7800XT water_pme_0384 nb_only HWQ=default hilos=8 (1/2 corridas)
- 7800XT water_pme_0768 nb_only HWQ=1 hilos=16 (2/2 corridas)
- 7800XT water_pme_0768 nb_only HWQ=1 hilos=8 (2/2 corridas)
- 7800XT water_pme_0768 nb_only HWQ=2 hilos=16 (2/2 corridas)
- 7800XT water_pme_0768 nb_only HWQ=2 hilos=8 (2/2 corridas)
- 7800XT water_pme_0768 nb_only HWQ=4 hilos=16 (2/2 corridas)
- 7800XT water_pme_0768 nb_only HWQ=4 hilos=8 (2/2 corridas)
- 7800XT water_pme_0768 nb_only HWQ=8 hilos=16 (2/2 corridas)
- 7800XT water_pme_0768 nb_only HWQ=8 hilos=8 (2/2 corridas)
- 7800XT water_pme_0768 nb_only HWQ=default hilos=16 (2/2 corridas)
- 7800XT water_pme_0768 nb_only HWQ=default hilos=8 (2/2 corridas)
- 7800XT water_pme_1536 nb_only HWQ=1 hilos=16 (2/2 corridas)
- 7800XT water_pme_1536 nb_only HWQ=1 hilos=8 (2/2 corridas)
- 7800XT water_pme_1536 nb_only HWQ=2 hilos=16 (2/2 corridas)
- 7800XT water_pme_1536 nb_only HWQ=2 hilos=8 (2/2 corridas)
- 7800XT water_pme_1536 nb_only HWQ=4 hilos=16 (2/2 corridas)
- 7800XT water_pme_1536 nb_only HWQ=4 hilos=8 (2/2 corridas)
- 7800XT water_pme_1536 nb_only HWQ=8 hilos=16 (2/2 corridas)
- 7800XT water_pme_1536 nb_only HWQ=8 hilos=8 (2/2 corridas)
- 7800XT water_pme_1536 nb_only HWQ=default hilos=16 (2/2 corridas)
- 7800XT water_pme_1536 nb_only HWQ=default hilos=8 (2/2 corridas)
- 7800XT water_pme_3072 all_gpu HWQ=1 hilos=16 (2/2 corridas)
- 7800XT water_pme_3072 all_gpu HWQ=2 hilos=16 (2/2 corridas)
- 7800XT water_pme_3072 all_gpu HWQ=4 hilos=16 (2/2 corridas)
- 7800XT water_pme_3072 all_gpu HWQ=8 hilos=16 (2/2 corridas)
- 7800XT water_pme_3072 all_gpu HWQ=default hilos=16 (1/2 corridas)
- 7800XT water_pme_3072 nb_only HWQ=1 hilos=16 (2/2 corridas)
- 7800XT water_pme_3072 nb_only HWQ=1 hilos=8 (2/2 corridas)
- 7800XT water_pme_3072 nb_only HWQ=2 hilos=16 (2/2 corridas)
- 7800XT water_pme_3072 nb_only HWQ=2 hilos=8 (2/2 corridas)
- 7800XT water_pme_3072 nb_only HWQ=4 hilos=16 (2/2 corridas)
- 7800XT water_pme_3072 nb_only HWQ=4 hilos=8 (2/2 corridas)
- 7800XT water_pme_3072 nb_only HWQ=8 hilos=16 (2/2 corridas)
- 7800XT water_pme_3072 nb_only HWQ=8 hilos=8 (2/2 corridas)
- 7800XT water_pme_3072 nb_only HWQ=default hilos=16 (2/2 corridas)
- 7800XT water_pme_3072 nb_only HWQ=default hilos=8 (2/2 corridas)
- 7800XT water_pme_3072 upd_cpu HWQ=1 hilos=16 (2/2 corridas)
- 7800XT water_pme_3072 upd_cpu HWQ=1 hilos=8 (2/2 corridas)
- 7800XT water_pme_3072 upd_cpu HWQ=2 hilos=16 (2/2 corridas)
- 7800XT water_pme_3072 upd_cpu HWQ=2 hilos=8 (2/2 corridas)
- 7800XT water_pme_3072 upd_cpu HWQ=4 hilos=16 (2/2 corridas)
- 7800XT water_pme_3072 upd_cpu HWQ=4 hilos=8 (2/2 corridas)
- 7800XT water_pme_3072 upd_cpu HWQ=8 hilos=16 (2/2 corridas)
- 7800XT water_pme_3072 upd_cpu HWQ=8 hilos=8 (2/2 corridas)
- 7800XT water_pme_3072 upd_cpu HWQ=default hilos=16 (2/2 corridas)
- 7800XT water_pme_3072 upd_cpu HWQ=default hilos=8 (2/2 corridas)
- 7800XT benchMEM nb_only HWQ=8 hilos=16 (1/2 corridas)
- 7800XT benchRIB bonded_cpu HWQ=1 hilos=16 (2/2 corridas)
- 7800XT benchRIB bonded_cpu HWQ=1 hilos=8 (2/2 corridas)
- 7800XT benchRIB bonded_cpu HWQ=2 hilos=16 (2/2 corridas)
- 7800XT benchRIB bonded_cpu HWQ=2 hilos=8 (2/2 corridas)
- 7800XT benchRIB bonded_cpu HWQ=4 hilos=16 (2/2 corridas)
- 7800XT benchRIB bonded_cpu HWQ=4 hilos=8 (2/2 corridas)
- 7800XT benchRIB bonded_cpu HWQ=8 hilos=16 (2/2 corridas)
- 7800XT benchRIB bonded_cpu HWQ=8 hilos=8 (2/2 corridas)
- 7800XT benchRIB bonded_cpu HWQ=default hilos=16 (2/2 corridas)
- 7800XT benchRIB bonded_cpu HWQ=default hilos=8 (2/2 corridas)
- 7800XT benchRIB nb_only HWQ=1 hilos=16 (2/2 corridas)
- 7800XT benchRIB nb_only HWQ=1 hilos=8 (2/2 corridas)
- 7800XT benchRIB nb_only HWQ=2 hilos=16 (2/2 corridas)
- 7800XT benchRIB nb_only HWQ=2 hilos=8 (2/2 corridas)
- 7800XT benchRIB nb_only HWQ=4 hilos=16 (2/2 corridas)
- 7800XT benchRIB nb_only HWQ=4 hilos=8 (2/2 corridas)
- 7800XT benchRIB nb_only HWQ=8 hilos=16 (2/2 corridas)
- 7800XT benchRIB nb_only HWQ=8 hilos=8 (2/2 corridas)
- 7800XT benchRIB nb_only HWQ=default hilos=16 (2/2 corridas)
- 7800XT benchRIB nb_only HWQ=default hilos=8 (2/2 corridas)
- 7800XT benchRIB upd_cpu HWQ=1 hilos=16 (2/2 corridas)
- 7800XT benchRIB upd_cpu HWQ=1 hilos=8 (2/2 corridas)
- 7800XT benchRIB upd_cpu HWQ=2 hilos=16 (2/2 corridas)
- 7800XT benchRIB upd_cpu HWQ=2 hilos=8 (3/3 corridas)
- 7800XT benchRIB upd_cpu HWQ=4 hilos=16 (2/2 corridas)
- 7800XT benchRIB upd_cpu HWQ=4 hilos=8 (2/2 corridas)
- 7800XT benchRIB upd_cpu HWQ=8 hilos=16 (2/2 corridas)
- 7800XT benchRIB upd_cpu HWQ=8 hilos=8 (2/2 corridas)
- 7800XT benchRIB upd_cpu HWQ=default hilos=16 (2/2 corridas)
- 7800XT benchRIB upd_cpu HWQ=default hilos=8 (3/3 corridas)
- 7800XT benchPEP-h all_gpu HWQ=1 hilos=16 (2/2 corridas)
- 7800XT benchPEP-h all_gpu HWQ=1 hilos=8 (2/2 corridas)
- 7800XT benchPEP-h all_gpu HWQ=2 hilos=16 (2/2 corridas)
- 7800XT benchPEP-h all_gpu HWQ=2 hilos=8 (2/2 corridas)
- 7800XT benchPEP-h all_gpu HWQ=4 hilos=16 (2/2 corridas)
- 7800XT benchPEP-h all_gpu HWQ=4 hilos=8 (2/2 corridas)
- 7800XT benchPEP-h all_gpu HWQ=8 hilos=16 (2/2 corridas)
- 7800XT benchPEP-h all_gpu HWQ=8 hilos=8 (2/2 corridas)
- 7800XT benchPEP-h all_gpu HWQ=default hilos=16 (2/2 corridas)
- 7800XT benchPEP-h all_gpu HWQ=default hilos=8 (2/2 corridas)
- 7800XT benchPEP-h bonded_cpu HWQ=1 hilos=16 (2/2 corridas)
- 7800XT benchPEP-h bonded_cpu HWQ=1 hilos=8 (2/2 corridas)
- 7800XT benchPEP-h bonded_cpu HWQ=2 hilos=16 (2/2 corridas)
- 7800XT benchPEP-h bonded_cpu HWQ=2 hilos=8 (2/2 corridas)
- 7800XT benchPEP-h bonded_cpu HWQ=4 hilos=16 (2/2 corridas)
- 7800XT benchPEP-h bonded_cpu HWQ=4 hilos=8 (2/2 corridas)
- 7800XT benchPEP-h bonded_cpu HWQ=8 hilos=16 (2/2 corridas)
- 7800XT benchPEP-h bonded_cpu HWQ=8 hilos=8 (2/2 corridas)
- 7800XT benchPEP-h bonded_cpu HWQ=default hilos=16 (2/2 corridas)
- 7800XT benchPEP-h bonded_cpu HWQ=default hilos=8 (2/2 corridas)
- 7800XT benchPEP-h nb_only HWQ=1 hilos=16 (2/2 corridas)
- 7800XT benchPEP-h nb_only HWQ=1 hilos=8 (2/2 corridas)
- 7800XT benchPEP-h nb_only HWQ=2 hilos=16 (2/2 corridas)
- 7800XT benchPEP-h nb_only HWQ=2 hilos=8 (2/2 corridas)
- 7800XT benchPEP-h nb_only HWQ=4 hilos=16 (2/2 corridas)
- 7800XT benchPEP-h nb_only HWQ=4 hilos=8 (2/2 corridas)
- 7800XT benchPEP-h nb_only HWQ=8 hilos=16 (2/2 corridas)
- 7800XT benchPEP-h nb_only HWQ=8 hilos=8 (2/2 corridas)
- 7800XT benchPEP-h nb_only HWQ=default hilos=16 (2/2 corridas)
- 7800XT benchPEP-h nb_only HWQ=default hilos=8 (2/2 corridas)
- 7800XT benchPEP-h upd_cpu HWQ=1 hilos=16 (2/2 corridas)
- 7800XT benchPEP-h upd_cpu HWQ=1 hilos=8 (2/2 corridas)
- 7800XT benchPEP-h upd_cpu HWQ=2 hilos=16 (2/2 corridas)
- 7800XT benchPEP-h upd_cpu HWQ=2 hilos=8 (2/2 corridas)
- 7800XT benchPEP-h upd_cpu HWQ=4 hilos=16 (2/2 corridas)
- 7800XT benchPEP-h upd_cpu HWQ=4 hilos=8 (2/2 corridas)
- 7800XT benchPEP-h upd_cpu HWQ=8 hilos=16 (2/2 corridas)
- 7800XT benchPEP-h upd_cpu HWQ=8 hilos=8 (2/2 corridas)
- 7800XT benchPEP-h upd_cpu HWQ=default hilos=16 (2/2 corridas)
- 7800XT benchPEP-h upd_cpu HWQ=default hilos=8 (2/2 corridas)
- 7800XT water_pme_0384 nb_only HWQ=2 hilos=8 (2/2 corridas)
- 7800XT water_pme_0384 nb_only HWQ=default hilos=8 (2/2 corridas)
- 7800XT water_pme_0768 nb_only HWQ=2 hilos=8 (2/2 corridas)
- 7800XT water_pme_0768 nb_only HWQ=default hilos=8 (2/2 corridas)
- 7800XT water_pme_1536 nb_only HWQ=2 hilos=8 (2/2 corridas)
- 7800XT water_pme_1536 nb_only HWQ=default hilos=8 (2/2 corridas)
- 7800XT water_pme_1536 upd_cpu HWQ=2 hilos=8 (1/2 corridas)
- 7800XT water_pme_1536 upd_cpu HWQ=default hilos=8 (1/2 corridas)
- 7800XT benchRIB bonded_cpu HWQ=2 hilos=8 (2/2 corridas)
- 7800XT benchRIB bonded_cpu HWQ=default hilos=8 (2/2 corridas)
- 7800XT benchRIB nb_only HWQ=2 hilos=8 (2/2 corridas)
- 7800XT benchRIB nb_only HWQ=default hilos=8 (2/2 corridas)
- 7800XT benchRIB upd_cpu HWQ=2 hilos=8 (2/2 corridas)
- 7800XT benchRIB upd_cpu HWQ=default hilos=8 (2/2 corridas)
- 9070XT water_pme_0384 nb_only HWQ=1 hilos=8 (2/2 corridas)
- 9070XT water_pme_0384 nb_only HWQ=2 hilos=8 (2/2 corridas)
- 9070XT water_pme_0384 nb_only HWQ=4 hilos=8 (2/2 corridas)
- 9070XT water_pme_0384 nb_only HWQ=8 hilos=8 (2/2 corridas)
- 9070XT water_pme_0384 nb_only HWQ=default hilos=8 (2/2 corridas)
- 9070XT water_pme_0768 nb_only HWQ=1 hilos=8 (2/2 corridas)
- 9070XT water_pme_0768 nb_only HWQ=2 hilos=8 (2/2 corridas)
- 9070XT water_pme_0768 nb_only HWQ=4 hilos=8 (2/2 corridas)
- 9070XT water_pme_0768 nb_only HWQ=8 hilos=8 (2/2 corridas)
- 9070XT water_pme_0768 nb_only HWQ=default hilos=8 (2/2 corridas)
- 9070XT water_pme_0768 upd_cpu HWQ=default hilos=8 (1/2 corridas)
- 9070XT water_pme_1536 nb_only HWQ=1 hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 nb_only HWQ=2 hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 nb_only HWQ=4 hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 nb_only HWQ=8 hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 nb_only HWQ=default hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 pmefft_cpu HWQ=1 hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 pmefft_cpu HWQ=2 hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 upd_cpu HWQ=1 hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 upd_cpu HWQ=2 hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 upd_cpu HWQ=4 hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 upd_cpu HWQ=8 hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 upd_cpu HWQ=default hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 all_gpu HWQ=1 hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 all_gpu HWQ=2 hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 all_gpu HWQ=4 hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 all_gpu HWQ=8 hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 all_gpu HWQ=default hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 nb_only HWQ=1 hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 nb_only HWQ=2 hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 nb_only HWQ=4 hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 nb_only HWQ=8 hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 nb_only HWQ=default hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 upd_cpu HWQ=1 hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 upd_cpu HWQ=2 hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 upd_cpu HWQ=4 hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 upd_cpu HWQ=8 hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 upd_cpu HWQ=default hilos=8 (2/2 corridas)
- 9070XT benchMEM bonded_cpu HWQ=4 hilos=8 (1/2 corridas)
- 9070XT benchMEM bonded_cpu HWQ=default hilos=8 (1/2 corridas)
- 9070XT benchMEM nb_only HWQ=8 hilos=8 (1/2 corridas)
- 9070XT benchMEM upd_cpu HWQ=1 hilos=8 (1/2 corridas)
- 9070XT benchMEM upd_cpu HWQ=8 hilos=8 (1/2 corridas)
- 9070XT benchMEM upd_cpu HWQ=default hilos=8 (1/2 corridas)
- 9070XT benchRIB bonded_cpu HWQ=1 hilos=8 (2/2 corridas)
- 9070XT benchRIB bonded_cpu HWQ=2 hilos=8 (2/2 corridas)
- 9070XT benchRIB bonded_cpu HWQ=4 hilos=8 (2/2 corridas)
- 9070XT benchRIB bonded_cpu HWQ=8 hilos=8 (2/2 corridas)
- 9070XT benchRIB bonded_cpu HWQ=default hilos=8 (2/2 corridas)
- 9070XT benchRIB nb_only HWQ=1 hilos=8 (2/2 corridas)
- 9070XT benchRIB nb_only HWQ=2 hilos=8 (2/2 corridas)
- 9070XT benchRIB nb_only HWQ=4 hilos=8 (2/2 corridas)
- 9070XT benchRIB nb_only HWQ=8 hilos=8 (2/2 corridas)
- 9070XT benchRIB nb_only HWQ=default hilos=8 (2/2 corridas)
- 9070XT benchRIB upd_cpu HWQ=1 hilos=8 (2/2 corridas)
- 9070XT benchRIB upd_cpu HWQ=2 hilos=8 (2/2 corridas)
- 9070XT benchRIB upd_cpu HWQ=4 hilos=8 (2/2 corridas)
- 9070XT benchRIB upd_cpu HWQ=8 hilos=8 (2/2 corridas)
- 9070XT benchRIB upd_cpu HWQ=default hilos=8 (2/2 corridas)
- 9070XT benchPEP-h all_gpu HWQ=1 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h all_gpu HWQ=2 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h all_gpu HWQ=4 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h all_gpu HWQ=8 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h all_gpu HWQ=default hilos=8 (2/2 corridas)
- 9070XT benchPEP-h bonded_cpu HWQ=1 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h bonded_cpu HWQ=2 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h bonded_cpu HWQ=4 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h bonded_cpu HWQ=8 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h bonded_cpu HWQ=default hilos=8 (2/2 corridas)
- 9070XT benchPEP-h nb_only HWQ=1 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h nb_only HWQ=2 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h nb_only HWQ=4 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h nb_only HWQ=8 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h nb_only HWQ=default hilos=8 (2/2 corridas)
- 9070XT benchPEP-h upd_cpu HWQ=1 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h upd_cpu HWQ=2 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h upd_cpu HWQ=4 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h upd_cpu HWQ=8 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h upd_cpu HWQ=default hilos=8 (2/2 corridas)
- 9070XT water_pme_0384 nb_only HWQ=1 hilos=8 (2/2 corridas)
- 9070XT water_pme_0384 nb_only HWQ=2 hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 nb_only HWQ=1 hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 nb_only HWQ=2 hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 pmefft_cpu HWQ=1 hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 pmefft_cpu HWQ=2 hilos=8 (2/2 corridas)
- 9070XT water_pme_0384 nb_only HWQ=1 hilos=8 (2/2 corridas)
- 9070XT water_pme_0384 nb_only HWQ=2 hilos=8 (2/2 corridas)
- 9070XT water_pme_0384 nb_only HWQ=4 hilos=8 (2/2 corridas)
- 9070XT water_pme_0384 nb_only HWQ=8 hilos=8 (2/2 corridas)
- 9070XT water_pme_0384 nb_only HWQ=default hilos=8 (2/2 corridas)
- 9070XT water_pme_0768 nb_only HWQ=1 hilos=8 (2/2 corridas)
- 9070XT water_pme_0768 nb_only HWQ=2 hilos=8 (2/2 corridas)
- 9070XT water_pme_0768 nb_only HWQ=4 hilos=8 (2/2 corridas)
- 9070XT water_pme_0768 nb_only HWQ=8 hilos=8 (2/2 corridas)
- 9070XT water_pme_0768 nb_only HWQ=default hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 nb_only HWQ=1 hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 nb_only HWQ=2 hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 nb_only HWQ=4 hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 nb_only HWQ=8 hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 nb_only HWQ=default hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 upd_cpu HWQ=1 hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 upd_cpu HWQ=2 hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 upd_cpu HWQ=4 hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 upd_cpu HWQ=8 hilos=8 (2/2 corridas)
- 9070XT water_pme_1536 upd_cpu HWQ=default hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 nb_only HWQ=1 hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 nb_only HWQ=2 hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 nb_only HWQ=4 hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 nb_only HWQ=8 hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 nb_only HWQ=default hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 upd_cpu HWQ=1 hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 upd_cpu HWQ=2 hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 upd_cpu HWQ=4 hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 upd_cpu HWQ=8 hilos=8 (2/2 corridas)
- 9070XT water_pme_3072 upd_cpu HWQ=default hilos=8 (2/2 corridas)
- 9070XT benchMEM bonded_cpu HWQ=2 hilos=8 (1/2 corridas)
- 9070XT benchMEM bonded_cpu HWQ=8 hilos=8 (2/2 corridas)
- 9070XT benchMEM bonded_cpu HWQ=default hilos=8 (1/2 corridas)
- 9070XT benchMEM upd_cpu HWQ=4 hilos=8 (1/2 corridas)
- 9070XT benchMEM upd_cpu HWQ=8 hilos=8 (1/2 corridas)
- 9070XT benchMEM upd_cpu HWQ=default hilos=8 (2/2 corridas)
- 9070XT benchRIB bonded_cpu HWQ=1 hilos=8 (2/2 corridas)
- 9070XT benchRIB bonded_cpu HWQ=2 hilos=8 (2/2 corridas)
- 9070XT benchRIB bonded_cpu HWQ=4 hilos=8 (2/2 corridas)
- 9070XT benchRIB bonded_cpu HWQ=8 hilos=8 (2/2 corridas)
- 9070XT benchRIB bonded_cpu HWQ=default hilos=8 (2/2 corridas)
- 9070XT benchRIB nb_only HWQ=1 hilos=8 (1/1 corridas)
- 9070XT benchRIB nb_only HWQ=2 hilos=8 (2/2 corridas)
- 9070XT benchRIB nb_only HWQ=4 hilos=8 (2/2 corridas)
- 9070XT benchRIB nb_only HWQ=8 hilos=8 (2/2 corridas)
- 9070XT benchRIB nb_only HWQ=default hilos=8 (2/2 corridas)
- 9070XT benchRIB upd_cpu HWQ=1 hilos=8 (2/2 corridas)
- 9070XT benchRIB upd_cpu HWQ=2 hilos=8 (2/2 corridas)
- 9070XT benchRIB upd_cpu HWQ=4 hilos=8 (2/2 corridas)
- 9070XT benchRIB upd_cpu HWQ=8 hilos=8 (2/2 corridas)
- 9070XT benchRIB upd_cpu HWQ=default hilos=8 (2/2 corridas)
- 9070XT benchPEP-h all_gpu HWQ=1 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h all_gpu HWQ=2 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h all_gpu HWQ=4 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h all_gpu HWQ=8 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h all_gpu HWQ=default hilos=8 (2/2 corridas)
- 9070XT benchPEP-h bonded_cpu HWQ=1 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h bonded_cpu HWQ=2 hilos=8 (1/1 corridas)
- 9070XT benchPEP-h bonded_cpu HWQ=4 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h bonded_cpu HWQ=8 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h bonded_cpu HWQ=default hilos=8 (1/1 corridas)
- 9070XT benchPEP-h nb_only HWQ=1 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h nb_only HWQ=2 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h nb_only HWQ=4 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h nb_only HWQ=8 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h nb_only HWQ=default hilos=8 (2/2 corridas)
- 9070XT benchPEP-h upd_cpu HWQ=1 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h upd_cpu HWQ=2 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h upd_cpu HWQ=4 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h upd_cpu HWQ=8 hilos=8 (2/2 corridas)
- 9070XT benchPEP-h upd_cpu HWQ=default hilos=8 (2/2 corridas)
- 9070XT benchRIB upd_cpu HWQ=2 hilos=8 (2/2 corridas)
- 9070XT benchMEM upd_cpu HWQ=2 hilos=8 (1/3 corridas)
- 9070XT benchRIB upd_cpu HWQ=2 hilos=8 (3/3 corridas)
- 9070XT benchRIB upd_cpu HWQ=default hilos=8 (3/3 corridas)

## 5. Configuraciones con mucha variación (CV > 5 %)

- 7800XT water_pme_0001.5 nb_only HWQ=1 hilos=16: CV 9.6 %
- 7800XT water_pme_0001.5 nb_only HWQ=4 hilos=16: CV 7.7 %
- 7800XT water_pme_0003 nb_only HWQ=1 hilos=16: CV 9.2 %
- 7800XT water_pme_0003 nb_only HWQ=2 hilos=16: CV 12.1 %
- 7800XT water_pme_0003 nb_only HWQ=4 hilos=16: CV 6.5 %
- 7800XT water_pme_0003 nb_only HWQ=default hilos=16: CV 10.4 %
- 7800XT water_pme_0006 all_gpu HWQ=4 hilos=16: CV 5.2 %
- 7800XT water_pme_0006 all_gpu HWQ=8 hilos=8: CV 5.5 %
- 7800XT water_pme_0006 nb_only HWQ=2 hilos=16: CV 6.8 %
- 7800XT water_pme_0012 all_gpu HWQ=default hilos=16: CV 6.8 %
- 7800XT water_pme_0012 nb_only HWQ=1 hilos=16: CV 13.4 %
- 7800XT water_pme_0012 nb_only HWQ=2 hilos=16: CV 6.7 %
- 7800XT water_pme_0012 nb_only HWQ=8 hilos=16: CV 6.3 %
- 7800XT water_pme_0012 upd_cpu HWQ=1 hilos=16: CV 12.3 %
- 7800XT water_pme_0012 upd_cpu HWQ=2 hilos=16: CV 10.1 %
- 7800XT water_pme_0012 upd_cpu HWQ=4 hilos=16: CV 17.3 %
- 7800XT water_pme_0012 upd_cpu HWQ=default hilos=16: CV 15.4 %
- 7800XT water_pme_0024 nb_only HWQ=1 hilos=16: CV 12.0 %
- 7800XT water_pme_0024 nb_only HWQ=2 hilos=16: CV 15.7 %
- 7800XT water_pme_0024 nb_only HWQ=4 hilos=16: CV 7.0 %
- 7800XT water_pme_0024 upd_cpu HWQ=1 hilos=16: CV 8.7 %
- 7800XT water_pme_0024 upd_cpu HWQ=2 hilos=16: CV 8.7 %
- 7800XT water_pme_0024 upd_cpu HWQ=4 hilos=16: CV 13.2 %
- 7800XT water_pme_0024 upd_cpu HWQ=default hilos=16: CV 13.9 %
- 7800XT water_pme_0048 all_gpu HWQ=default hilos=16: CV 6.3 %
- 7800XT water_pme_0048 nb_only HWQ=1 hilos=16: CV 9.3 %
- 7800XT water_pme_0048 nb_only HWQ=2 hilos=16: CV 14.1 %
- 7800XT water_pme_0048 nb_only HWQ=default hilos=16: CV 16.7 %
- 7800XT water_pme_0048 upd_cpu HWQ=1 hilos=16: CV 7.1 %
- 7800XT water_pme_0048 upd_cpu HWQ=2 hilos=16: CV 7.6 %
- 7800XT water_pme_0048 upd_cpu HWQ=4 hilos=16: CV 9.6 %
- 7800XT water_pme_0048 upd_cpu HWQ=default hilos=16: CV 9.4 %
- 7800XT water_pme_0096 all_gpu HWQ=default hilos=16: CV 10.3 %
- 7800XT water_pme_0096 nb_only HWQ=1 hilos=16: CV 6.5 %
- 7800XT water_pme_0096 nb_only HWQ=1 hilos=8: CV 5.5 %
- 7800XT water_pme_0096 nb_only HWQ=4 hilos=16: CV 7.6 %
- 7800XT water_pme_0096 nb_only HWQ=default hilos=16: CV 5.2 %
- 7800XT water_pme_0096 upd_cpu HWQ=1 hilos=16: CV 10.0 %
- 7800XT water_pme_0096 upd_cpu HWQ=2 hilos=16: CV 8.9 %
- 7800XT water_pme_0096 upd_cpu HWQ=4 hilos=16: CV 7.0 %
- 7800XT water_pme_0096 upd_cpu HWQ=default hilos=16: CV 13.1 %
- 7800XT water_pme_0192 nb_only HWQ=default hilos=16: CV 6.6 %
- 7800XT water_pme_0192 upd_cpu HWQ=1 hilos=16: CV 7.3 %
- 7800XT water_pme_0192 upd_cpu HWQ=2 hilos=16: CV 8.9 %
- 7800XT water_pme_0192 upd_cpu HWQ=4 hilos=16: CV 12.1 %
- 7800XT water_pme_0192 upd_cpu HWQ=default hilos=16: CV 9.1 %
- 7800XT water_pme_0384 nb_only HWQ=1 hilos=16: CV 22.8 %
- 7800XT water_pme_0384 nb_only HWQ=1 hilos=8: CV 26.2 %
- 7800XT water_pme_0384 nb_only HWQ=2 hilos=16: CV 23.0 %
- 7800XT water_pme_0384 nb_only HWQ=2 hilos=8: CV 26.1 %
- 7800XT water_pme_0384 nb_only HWQ=4 hilos=16: CV 23.6 %
- 7800XT water_pme_0384 nb_only HWQ=4 hilos=8: CV 25.8 %
- 7800XT water_pme_0384 nb_only HWQ=default hilos=16: CV 22.7 %
- 7800XT water_pme_0384 nb_only HWQ=default hilos=8: CV 24.7 %
- 7800XT water_pme_0384 upd_cpu HWQ=4 hilos=16: CV 7.7 %
- 7800XT water_pme_1536 upd_cpu HWQ=1 hilos=16: CV 7.2 %
- 7800XT water_pme_1536 upd_cpu HWQ=1 hilos=8: CV 6.5 %
- 7800XT water_pme_1536 upd_cpu HWQ=2 hilos=16: CV 7.2 %
- 7800XT water_pme_1536 upd_cpu HWQ=2 hilos=8: CV 6.7 %
- 7800XT water_pme_1536 upd_cpu HWQ=4 hilos=16: CV 6.4 %
- 7800XT water_pme_1536 upd_cpu HWQ=4 hilos=8: CV 6.1 %
- 7800XT water_pme_1536 upd_cpu HWQ=default hilos=16: CV 6.6 %
- 7800XT water_pme_1536 upd_cpu HWQ=default hilos=8: CV 5.9 %
- 7800XT water_pme_3072 upd_cpu HWQ=1 hilos=16: CV 5.5 %
- 7800XT water_pme_3072 upd_cpu HWQ=1 hilos=8: CV 5.1 %
- 7800XT water_pme_3072 upd_cpu HWQ=2 hilos=16: CV 5.4 %
- 7800XT water_pme_3072 upd_cpu HWQ=4 hilos=16: CV 5.6 %
- 7800XT water_pme_3072 upd_cpu HWQ=default hilos=16: CV 5.5 %
- 7800XT water_pme_3072 upd_cpu HWQ=default hilos=8: CV 5.2 %
- 7800XT water_rf_0048 all_gpu HWQ=default hilos=16: CV 19.0 %
- 7800XT water_rf_0048 upd_cpu HWQ=1 hilos=16: CV 6.1 %
- 7800XT water_rf_0048 upd_cpu HWQ=2 hilos=16: CV 6.7 %
- 7800XT water_rf_0048 upd_cpu HWQ=4 hilos=16: CV 16.0 %
- 7800XT water_rf_0048 upd_cpu HWQ=default hilos=16: CV 6.1 %
- 7800XT water_rf_0384 upd_cpu HWQ=1 hilos=16: CV 7.7 %
- 7800XT water_rf_0384 upd_cpu HWQ=1 hilos=8: CV 6.5 %
- 7800XT water_rf_0384 upd_cpu HWQ=2 hilos=16: CV 7.3 %
- 7800XT water_rf_0384 upd_cpu HWQ=4 hilos=16: CV 8.3 %
- 7800XT water_rf_0384 upd_cpu HWQ=4 hilos=8: CV 5.9 %
- 7800XT water_rf_0384 upd_cpu HWQ=default hilos=16: CV 7.8 %
- 7800XT water_rf_0384 upd_cpu HWQ=default hilos=8: CV 5.9 %
- 7800XT water_rf_1536 upd_cpu HWQ=1 hilos=16: CV 6.2 %
- 7800XT water_rf_1536 upd_cpu HWQ=1 hilos=8: CV 5.4 %
- 7800XT water_rf_1536 upd_cpu HWQ=2 hilos=16: CV 6.7 %
- 7800XT water_rf_1536 upd_cpu HWQ=2 hilos=8: CV 5.8 %
- 7800XT water_rf_1536 upd_cpu HWQ=4 hilos=16: CV 6.2 %
- 7800XT water_rf_1536 upd_cpu HWQ=4 hilos=8: CV 5.6 %
- 7800XT water_rf_1536 upd_cpu HWQ=8 hilos=16: CV 5.5 %
- 7800XT water_rf_1536 upd_cpu HWQ=default hilos=16: CV 6.1 %
- 7800XT water_rf_1536 upd_cpu HWQ=default hilos=8: CV 5.1 %
- 7800XT benchSNC bonded_cpu HWQ=1 hilos=16: CV 10.7 %
- 7800XT benchSNC bonded_cpu HWQ=4 hilos=16: CV 11.6 %
- 7800XT benchSNC nb_only HWQ=1 hilos=16: CV 9.8 %
- 7800XT benchSNC nb_only HWQ=8 hilos=16: CV 5.8 %
- 7800XT benchBNC bonded_cpu HWQ=1 hilos=16: CV 18.3 %
- 7800XT benchBNC bonded_cpu HWQ=2 hilos=16: CV 7.6 %
- 7800XT benchBNC bonded_cpu HWQ=2 hilos=8: CV 8.3 %
- 7800XT benchBNC bonded_cpu HWQ=4 hilos=16: CV 7.1 %
- 7800XT benchBNC bonded_cpu HWQ=4 hilos=8: CV 8.9 %
- 7800XT benchBNC bonded_cpu HWQ=default hilos=16: CV 6.6 %
- 7800XT benchBNC bonded_cpu HWQ=default hilos=8: CV 5.3 %
- 7800XT benchBNC upd_cpu HWQ=1 hilos=16: CV 8.2 %
- 7800XT benchBNC upd_cpu HWQ=1 hilos=8: CV 5.2 %
- 7800XT benchBNC upd_cpu HWQ=2 hilos=16: CV 7.4 %
- 7800XT benchBNC upd_cpu HWQ=2 hilos=8: CV 7.0 %
- 7800XT benchBNC upd_cpu HWQ=4 hilos=16: CV 5.7 %
- 7800XT benchBNC upd_cpu HWQ=4 hilos=8: CV 7.7 %
- 7800XT benchBNC upd_cpu HWQ=default hilos=16: CV 8.5 %
- 7800XT benchBNC upd_cpu HWQ=default hilos=8: CV 5.6 %
- 7800XT benchMEM bonded_cpu HWQ=1 hilos=16: CV 9.1 %
- 7800XT benchMEM bonded_cpu HWQ=2 hilos=16: CV 9.0 %
- 7800XT benchMEM bonded_cpu HWQ=4 hilos=16: CV 10.4 %
- 7800XT benchMEM bonded_cpu HWQ=default hilos=16: CV 14.4 %
- 7800XT benchMEM nb_only HWQ=1 hilos=16: CV 6.1 %
- 7800XT benchMEM nb_only HWQ=4 hilos=16: CV 7.2 %
- 7800XT benchMEM nb_only HWQ=8 hilos=16: CV 34.7 %
- 7800XT benchMEM upd_cpu HWQ=1 hilos=16: CV 17.3 %
- 7800XT benchMEM upd_cpu HWQ=2 hilos=16: CV 20.7 %
- 7800XT benchMEM upd_cpu HWQ=4 hilos=16: CV 19.9 %
- 7800XT benchMEM upd_cpu HWQ=default hilos=16: CV 12.5 %
- 7800XT benchRIB bonded_cpu HWQ=1 hilos=16: CV 5.3 %
- 7800XT benchRIB bonded_cpu HWQ=2 hilos=16: CV 5.5 %
- 7800XT benchRIB bonded_cpu HWQ=4 hilos=16: CV 5.5 %
- 7800XT benchRIB upd_cpu HWQ=1 hilos=16: CV 5.7 %
- 7800XT benchRIB upd_cpu HWQ=2 hilos=16: CV 6.2 %
- 7800XT benchRIB upd_cpu HWQ=4 hilos=16: CV 5.4 %
- 7800XT benchRIB upd_cpu HWQ=default hilos=16: CV 5.4 %
- 7800XT water_pme_0001.5 nb_only HWQ=default hilos=8: CV 6.0 %
- 7800XT water_pme_0003 nb_only HWQ=default hilos=8: CV 11.0 %
- 9070XT water_pme_0001.5 all_gpu HWQ=8 hilos=8: CV 12.1 %
- 9070XT water_pme_0001.5 all_gpu HWQ=default hilos=8: CV 10.1 %
- 9070XT water_pme_0001.5 upd_cpu HWQ=2 hilos=8: CV 26.7 %
- 9070XT water_pme_0001.5 upd_cpu HWQ=default hilos=8: CV 28.5 %
- 9070XT water_pme_0003 all_gpu HWQ=4 hilos=8: CV 9.8 %
- 9070XT water_pme_0003 all_gpu HWQ=8 hilos=8: CV 9.8 %
- 9070XT water_pme_0003 nb_only HWQ=2 hilos=8: CV 6.0 %
- 9070XT water_pme_0003 nb_only HWQ=8 hilos=8: CV 5.9 %
- 9070XT water_pme_0003 nb_only HWQ=default hilos=8: CV 13.2 %
- 9070XT water_pme_0003 upd_cpu HWQ=1 hilos=8: CV 16.2 %
- 9070XT water_pme_0003 upd_cpu HWQ=8 hilos=8: CV 28.3 %
- 9070XT water_pme_0006 all_gpu HWQ=8 hilos=8: CV 11.7 %
- 9070XT water_pme_0006 nb_only HWQ=1 hilos=8: CV 8.3 %
- 9070XT water_pme_0006 nb_only HWQ=8 hilos=8: CV 7.3 %
- 9070XT water_pme_0006 nb_only HWQ=default hilos=8: CV 9.8 %
- 9070XT water_pme_0012 all_gpu HWQ=8 hilos=8: CV 17.8 %
- 9070XT water_pme_0012 sep_pme HWQ=2 hilos=8: CV 6.2 %
- 9070XT water_pme_0024 all_gpu HWQ=8 hilos=8: CV 7.3 %
- 9070XT water_pme_0024 all_gpu HWQ=default hilos=8: CV 13.7 %
- 9070XT water_pme_0048 all_gpu HWQ=8 hilos=8: CV 8.5 %
- 9070XT water_pme_0096 all_gpu HWQ=default hilos=8: CV 5.1 %
- 9070XT water_pme_1536 sep_pme HWQ=2 hilos=8: CV 7.2 %
- 9070XT benchSNC nb_only HWQ=8 hilos=8: CV 13.1 %
- 9070XT benchBNC nb_only HWQ=8 hilos=8: CV 5.4 %
- 9070XT benchMEM bonded_cpu HWQ=default hilos=8: CV 12.5 %
- 9070XT benchMEM nb_only HWQ=8 hilos=8: CV 40.9 %
- 9070XT benchMEM upd_cpu HWQ=8 hilos=8: CV 9.2 %
- 9070XT water_pme_0001.5 all_gpu HWQ=1 hilos=8: CV 5.2 %
- 9070XT water_pme_0001.5 all_gpu HWQ=2 hilos=8: CV 30.7 %
- 9070XT water_pme_0001.5 all_gpu HWQ=4 hilos=8: CV 21.1 %
- 9070XT water_pme_0001.5 all_gpu HWQ=8 hilos=8: CV 13.8 %
- 9070XT water_pme_0001.5 all_gpu HWQ=default hilos=8: CV 18.0 %
- 9070XT water_pme_0001.5 nb_only HWQ=1 hilos=8: CV 18.4 %
- 9070XT water_pme_0001.5 nb_only HWQ=2 hilos=8: CV 17.9 %
- 9070XT water_pme_0001.5 nb_only HWQ=4 hilos=8: CV 15.2 %
- 9070XT water_pme_0001.5 upd_cpu HWQ=1 hilos=8: CV 16.8 %
- 9070XT water_pme_0001.5 upd_cpu HWQ=2 hilos=8: CV 19.0 %
- 9070XT water_pme_0001.5 upd_cpu HWQ=8 hilos=8: CV 15.3 %
- 9070XT water_pme_0001.5 upd_cpu HWQ=default hilos=8: CV 5.2 %
- 9070XT water_pme_0003 all_gpu HWQ=1 hilos=8: CV 8.7 %
- 9070XT water_pme_0003 all_gpu HWQ=4 hilos=8: CV 12.5 %
- 9070XT water_pme_0003 all_gpu HWQ=8 hilos=8: CV 10.2 %
- 9070XT water_pme_0003 all_gpu HWQ=default hilos=8: CV 10.6 %
- 9070XT water_pme_0003 nb_only HWQ=8 hilos=8: CV 8.2 %
- 9070XT water_pme_0003 nb_only HWQ=default hilos=8: CV 12.2 %
- 9070XT water_pme_0003 upd_cpu HWQ=4 hilos=8: CV 6.6 %
- 9070XT water_pme_0003 upd_cpu HWQ=8 hilos=8: CV 8.7 %
- 9070XT water_pme_0006 all_gpu HWQ=8 hilos=8: CV 9.8 %
- 9070XT water_pme_0006 all_gpu HWQ=default hilos=8: CV 9.4 %
- 9070XT water_pme_0006 nb_only HWQ=2 hilos=8: CV 8.9 %
- 9070XT water_pme_0006 upd_cpu HWQ=1 hilos=8: CV 8.4 %
- 9070XT water_pme_0006 upd_cpu HWQ=2 hilos=8: CV 9.1 %
- 9070XT water_pme_0006 upd_cpu HWQ=default hilos=8: CV 6.1 %
- 9070XT water_pme_0012 all_gpu HWQ=8 hilos=8: CV 9.8 %
- 9070XT water_pme_0012 all_gpu HWQ=default hilos=8: CV 5.5 %
- 9070XT water_pme_0024 all_gpu HWQ=8 hilos=8: CV 19.6 %
- 9070XT water_pme_0024 all_gpu HWQ=default hilos=8: CV 10.4 %
- 9070XT water_pme_0048 all_gpu HWQ=8 hilos=8: CV 10.7 %
- 9070XT water_pme_0048 all_gpu HWQ=default hilos=8: CV 15.6 %
- 9070XT water_pme_1536 upd_cpu HWQ=1 hilos=8: CV 13.6 %
- 9070XT water_pme_1536 upd_cpu HWQ=2 hilos=8: CV 12.8 %
- 9070XT water_pme_1536 upd_cpu HWQ=4 hilos=8: CV 12.2 %
- 9070XT water_pme_1536 upd_cpu HWQ=8 hilos=8: CV 12.6 %
- 9070XT water_pme_1536 upd_cpu HWQ=default hilos=8: CV 11.7 %
- 9070XT water_pme_3072 upd_cpu HWQ=1 hilos=8: CV 10.5 %
- 9070XT water_pme_3072 upd_cpu HWQ=2 hilos=8: CV 10.6 %
- 9070XT water_pme_3072 upd_cpu HWQ=4 hilos=8: CV 10.2 %
- 9070XT water_pme_3072 upd_cpu HWQ=8 hilos=8: CV 9.8 %
- 9070XT water_pme_3072 upd_cpu HWQ=default hilos=8: CV 10.1 %
- 9070XT water_rf_0003 all_gpu HWQ=1 hilos=8: CV 13.2 %
- 9070XT water_rf_0003 all_gpu HWQ=2 hilos=8: CV 13.3 %
- 9070XT water_rf_0003 all_gpu HWQ=4 hilos=8: CV 11.5 %
- 9070XT water_rf_0003 all_gpu HWQ=8 hilos=8: CV 15.9 %
- 9070XT water_rf_0003 all_gpu HWQ=default hilos=8: CV 11.3 %
- 9070XT water_rf_0003 upd_cpu HWQ=1 hilos=8: CV 12.4 %
- 9070XT water_rf_0003 upd_cpu HWQ=2 hilos=8: CV 12.9 %
- 9070XT water_rf_0003 upd_cpu HWQ=4 hilos=8: CV 12.5 %
- 9070XT water_rf_0003 upd_cpu HWQ=8 hilos=8: CV 12.9 %
- 9070XT water_rf_0003 upd_cpu HWQ=default hilos=8: CV 11.6 %
- 9070XT water_rf_0384 all_gpu HWQ=1 hilos=8: CV 7.3 %
- 9070XT water_rf_0384 all_gpu HWQ=2 hilos=8: CV 7.0 %
- 9070XT water_rf_0384 all_gpu HWQ=4 hilos=8: CV 5.7 %
- 9070XT water_rf_0384 all_gpu HWQ=8 hilos=8: CV 6.4 %
- 9070XT water_rf_0384 all_gpu HWQ=default hilos=8: CV 6.6 %
- 9070XT water_rf_0384 upd_cpu HWQ=1 hilos=8: CV 12.3 %
- 9070XT water_rf_0384 upd_cpu HWQ=2 hilos=8: CV 8.6 %
- 9070XT water_rf_0384 upd_cpu HWQ=default hilos=8: CV 7.8 %
- 9070XT water_rf_1536 upd_cpu HWQ=1 hilos=8: CV 9.0 %
- 9070XT water_rf_1536 upd_cpu HWQ=2 hilos=8: CV 9.7 %
- 9070XT water_rf_1536 upd_cpu HWQ=4 hilos=8: CV 10.0 %
- 9070XT water_rf_1536 upd_cpu HWQ=8 hilos=8: CV 8.2 %
- 9070XT water_rf_1536 upd_cpu HWQ=default hilos=8: CV 8.8 %
- 9070XT benchSNC upd_cpu HWQ=1 hilos=8: CV 5.1 %
- 9070XT benchSNC upd_cpu HWQ=2 hilos=8: CV 14.4 %
- 9070XT benchSNC upd_cpu HWQ=4 hilos=8: CV 12.2 %
- 9070XT benchSNC upd_cpu HWQ=8 hilos=8: CV 16.2 %
- 9070XT benchSNC upd_cpu HWQ=default hilos=8: CV 25.9 %
- 9070XT benchBNC nb_only HWQ=default hilos=8: CV 7.8 %
- 9070XT benchMEM upd_cpu HWQ=8 hilos=8: CV 12.2 %
- 9070XT benchRIB bonded_cpu HWQ=1 hilos=8: CV 5.9 %
- 9070XT benchRIB bonded_cpu HWQ=2 hilos=8: CV 6.0 %
- 9070XT benchRIB bonded_cpu HWQ=4 hilos=8: CV 5.7 %
- 9070XT benchRIB bonded_cpu HWQ=8 hilos=8: CV 5.8 %
- 9070XT benchRIB bonded_cpu HWQ=default hilos=8: CV 5.4 %
- 9070XT benchRIB upd_cpu HWQ=8 hilos=8: CV 6.7 %
- 9070XT water_pme_0003 all_gpu HWQ=default hilos=8: CV 37.3 %
- 9070XT water_pme_0003 upd_cpu HWQ=2 hilos=8: CV 9.7 %
- 9070XT water_pme_0003 all_gpu HWQ=default hilos=8: CV 10.8 %
- 9070XT water_pme_0003 upd_cpu HWQ=default hilos=8: CV 20.7 %
- 9070XT benchSNC upd_cpu HWQ=default hilos=8: CV 8.6 %

## 6. Corridas fallidas

- 7800XT benchMEM all_gpu: Inconsistency in user input: Update task can not run on the GPU because the following condition(s) were not satisfied: The number of coupled constraints is high
- 7800XT benchSNC all_gpu: Inconsistency in user input: Update task can not run on the GPU because the following condition(s) were not satisfied: The SD integrator cannot be used with Par
- 7800XT benchBNC all_gpu: Inconsistency in user input: Update task can not run on the GPU because the following condition(s) were not satisfied: The SD integrator cannot be used with Par
- 7800XT benchRIB all_gpu: Inconsistency in user input: Update task can not run on the GPU because the following condition(s) were not satisfied: Virtual sites are not supported. Non-conn
- 9070XT benchSNC all_gpu: Inconsistency in user input: Update task can not run on the GPU because the following condition(s) were not satisfied: The SD integrator cannot be used with Par
- 9070XT benchBNC all_gpu: Inconsistency in user input: Update task can not run on the GPU because the following condition(s) were not satisfied: The SD integrator cannot be used with Par
- 9070XT benchMEM all_gpu: Inconsistency in user input: Update task can not run on the GPU because the following condition(s) were not satisfied: The number of coupled constraints is high
- 9070XT benchRIB all_gpu: Inconsistency in user input: Update task can not run on the GPU because the following condition(s) were not satisfied: Virtual sites are not supported. Non-conn
- 9070XT water_pme_0006 sep_pme: Fatal error: Environment variable OMP_NUM_THREADS (8) and the number of threads requested on the command line (4) have different values. Either omit one or set 
- 9070XT water_pme_0012 sep_pme: Fatal error: Environment variable OMP_NUM_THREADS (8) and the number of threads requested on the command line (4) have different values. Either omit one or set 
- 9070XT water_pme_0048 sep_pme: Fatal error: Environment variable OMP_NUM_THREADS (8) and the number of threads requested on the command line (4) have different values. Either omit one or set 
- 9070XT water_pme_0192 sep_pme: Fatal error: Environment variable OMP_NUM_THREADS (8) and the number of threads requested on the command line (4) have different values. Either omit one or set 
- 9070XT water_pme_0384 sep_pme: Fatal error: Environment variable OMP_NUM_THREADS (8) and the number of threads requested on the command line (4) have different values. Either omit one or set 
- 9070XT water_pme_1536 sep_pme: Fatal error: Environment variable OMP_NUM_THREADS (8) and the number of threads requested on the command line (4) have different values. Either omit one or set 
- 9070XT benchRIB nb_only: rc=139 sin linea Performance
- 9070XT benchPEP-h bonded_cpu: rc=134 sin linea Performance
- 9070XT benchSNC upd_cpu: rc=1 sin linea Performance
