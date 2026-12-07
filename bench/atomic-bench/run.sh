#!/usr/bin/env bash
# Compila y corre el microbenchmark de spread con sumas atómicas.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
/opt/rocm/bin/hipcc -O3 --offload-arch=gfx1101 --offload-arch=gfx1201 \
  spread_atomic_bench.hip -o spread_atomic_bench
echo "=== agua 48k (malla 100x52x52, igual que el .tpr) ==="
./spread_atomic_bench 48000 100 52 52 200 | tee "result_$(date +%Y%m%d_%H%M)_48k.txt"
echo "=== agua 384k (malla 200x104x104) ==="
./spread_atomic_bench 384000 200 104 104 50 | tee "result_$(date +%Y%m%d_%H%M)_384k.txt"
