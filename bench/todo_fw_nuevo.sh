#!/usr/bin/env bash
# PASO 1 — repetir con el firmware nuevo (MES 0x97, MEC 0xDA2) lo que va al reporte. ~35 min.
#   1) ventilador/potencia  2) sk (A, HWQ default/2)  3) sk2 (B)  4) OpenCL  5) GROMACS corto
# Uso: bash ~/Documents/gromacs-bench/todo_fw_nuevo.sh      (pide sudo al inicio)
set -uo pipefail
B=$HOME/Documents/gromacs-bench
log() { printf '\n\033[1;36m[%s] === %s ===\033[0m\n' "$(date +%H:%M:%S)" "$*"; }
OUT="$B/fw_nuevo_$(date +%Y%m%d_%H%M)"; mkdir -p "$OUT"
sudo -v || exit 1
( while :; do sudo -n true 2>/dev/null; sleep 50; done ) & KEEP=$!
trap 'kill $KEEP 2>/dev/null' EXIT

log "0) Firmware y ventilador"
amdgpu_top -d 2>/dev/null | grep -A14 "Firmware info" | tee "$OUT/firmware.txt"
uname -r | tee -a "$OUT/firmware.txt"
bash "$B/hw-bench/ventilador.sh" | tee "$OUT/ventilador.txt"

log "1) sk — hallazgo A (auto; HWQ default y 2)"
( cd "$B/small-kernels" && LEVELS="auto" VARIANTS="default hwq2" bash sk_run.sh ) 2>&1 | tee "$OUT/sk.log" | tail -30

log "2) sk2 — hallazgo B (auto y COMPUTE)"
( cd "$B/small-kernels" && bash sk2_run.sh ) 2>&1 | tee "$OUT/sk2.log" | grep -E "^ +[01] +(1|64) +(1024|1536|4096|16384) " | head -24

log "3) OpenCL — A y B"
( cd "$B/small-kernels" && bash ocl_run.sh ) 2>&1 | tee "$OUT/ocl.log" | tail -30

log "4) GROMACS corto (build fixed, all_gpu, HWQ default y 2, 2 repeticiones)"
( cd "$B" && PROFILE=standard SYSTEMS="water_pme_0003 water_pme_0048 water_pme_0384" MODES_LIST="all_gpu" \
    QUEUES="default 2" THREADS="8" REPS=2 BUILD_LABEL=fixed-fw97 GMXRC="$HOME/gromacs-hip-fixed/bin/GMXRC" \
    bash run_gromacs_bench.sh run && bash run_gromacs_bench.sh summary ) 2>&1 | tee "$OUT/gromacs.log" | tail -15
python3 - "$B/results/summary_gromacs.csv" <<'EOF' | tee "$OUT/gromacs_comparacion.txt"
import csv, sys
rows = [r for r in csv.DictReader(open(sys.argv[1])) if r["gpu"] == "9070XT" and r["mode"] == "all_gpu" and r["ntomp"] == "8"
        and r["system"] in ("water_pme_0003", "water_pme_0048", "water_pme_0384") and r["hwq"] in ("default", "2")]
print("sistema          HWQ      fixed(fw viejo)  fixed-fw97")
for s in ("water_pme_0003", "water_pme_0048", "water_pme_0384"):
    for q in ("default", "2"):
        v = {r["build"]: r["median"] for r in rows if r["system"] == s and r["hwq"] == q}
        print(f"{s:16s} {q:8s} {v.get('fixed','-'):>15s}  {v.get('fixed-fw97','-'):>10s}")
EOF
log "Listo: $OUT"
