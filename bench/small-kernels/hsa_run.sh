#!/usr/bin/env bash
# Hallazgos A y B con HSA/ROCr directo (sin HIP/OpenCL/CLR). ~5 min, sin sudo.
# Uso: bash hsa_run.sh
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
log() { printf '\033[1;36m[%s]\033[0m %s\n' "$(date +%H:%M:%S)" "$*"; }
ROCM=/opt/rocm
GFX=$($ROCM/bin/rocminfo 2>/dev/null | awk '/Name: *gfx1/ {print $2; exit}') || true
GFX=${GFX:-gfx1201}
OUT="$PWD/hsa_${GFX}_$(date +%Y%m%d_%H%M)"; mkdir -p "$OUT"
log "Compilando el kernel (OpenCL C -> code object $GFX)"
$ROCM/llvm/bin/clang -x cl -cl-std=CL2.0 -Xclang -finclude-default-header -target amdgcn-amd-amdhsa \
  -mcpu="$GFX" -O3 hsa_busy.cl -o "busy_$GFX.co" 2>&1 | tee "$OUT/build.log" | tail -5
if [[ ! -f busy_$GFX.co ]]; then
  log "  reintentando con s_sendmsg_rtn (REALTIME)"
  $ROCM/llvm/bin/clang -x cl -cl-std=CL2.0 -Xclang -finclude-default-header -target amdgcn-amd-amdhsa \
    -mcpu="$GFX" -O3 -DUSE_SENDMSG hsa_busy.cl -o "busy_$GFX.co" 2>&1 | tee -a "$OUT/build.log" | tail -5
fi
[[ -f busy_$GFX.co ]] || { echo "No compiló el kernel (ver $OUT/build.log)"; exit 1; }
log "Compilando hsa_sk"
LIBDIRS="-L$ROCM/lib -Wl,-rpath,$ROCM/lib"
[[ -d $ROCM/core-10.2/lib ]] && LIBDIRS="$LIBDIRS -L$ROCM/core-10.2/lib -Wl,-rpath,$ROCM/core-10.2/lib"
gcc -O2 hsa_sk.c -I$ROCM/include $LIBDIRS -lhsa-runtime64 -o hsa_sk 2>&1 | tee -a "$OUT/build.log" | tail -5
[[ -x ./hsa_sk ]] || { echo "No compiló hsa_sk"; exit 1; }
log "B (una cola HSA, variantes de barrera/señal/caché)"
./hsa_sk "busy_$GFX.co" gap | tee "$OUT/gap.txt" | grep -v '^HSA[A-Z]*,'
log "A (Q colas HSA)"
./hsa_sk "busy_$GFX.co" lat | tee "$OUT/lat.txt" | grep -v '^HSA[A-Z]*,'
log "Listo: $OUT"
