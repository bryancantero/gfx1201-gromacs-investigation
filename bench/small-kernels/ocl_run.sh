#!/usr/bin/env bash
# Hallazgos A y B con OpenCL (sin HIP). ~5 min, sin sudo (energía en auto).
# Uso: bash ocl_run.sh
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
log() { printf '\033[1;36m[%s]\033[0m %s\n' "$(date +%H:%M:%S)" "$*"; }
for p in "correlacion.sh" "sk2_run.sh" "sk_run.sh" "hw-bench.sh" "lat_relojes.sh" "run_gromacs_bench.sh run"; do
  while pgrep -f "$p" >/dev/null; do log "esperando a que termine $p..."; sleep 20; done
done
GFX=$(/opt/rocm/bin/rocminfo 2>/dev/null | awk '/Name: *gfx1/ {print $2; exit}') || true
OUT="$PWD/ocl_${GFX:-x}_$(date +%Y%m%d_%H%M)"; mkdir -p "$OUT"
log "Compilando ocl_sk"
gcc -O2 ocl_sk.c -lOpenCL -lm -o ocl_sk 2>&1 | tee "$OUT/build.log" | tail -5
[[ -x ./ocl_sk ]] || { echo "No compiló ocl_sk (¿falta opencl-headers / ocl-icd-opencl-dev?)"; exit 1; }
log "B (una cola, HWQ default)"
env -u GPU_MAX_HW_QUEUES ./ocl_sk gap default | tee "$OUT/gap_default.txt" | grep -v '^OCL'
for v in default 2; do
  log "A (S colas, HWQ=$v)"
  if [[ $v == default ]]; then env -u GPU_MAX_HW_QUEUES ./ocl_sk lat hwq_default; else GPU_MAX_HW_QUEUES=2 ./ocl_sk lat hwq2; fi \
    | tee "$OUT/lat_hwq$v.txt" | grep -v '^OCL'
done
log "Listo: $OUT"
