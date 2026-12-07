#!/usr/bin/env bash
# Compila y corre el microbenchmark de lanzamiento con GPU_MAX_HW_QUEUES default/1/2/4/8,
# 3 repeticiones cada uno. Guarda todo en results_<gpu>_<fecha>.csv
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
/opt/rocm/bin/hipcc -O2 --offload-arch=gfx1101 --offload-arch=gfx1201 launch_latency.hip -o launch_latency
arch=$(rocminfo 2>/dev/null | awk '/^ *Name: *gfx/ {print $2; exit}')
out="results_${arch}_$(date +%Y%m%d_%H%M).csv"
echo "gpu,arch,hwq,A_1stream_us,B_roundtrip_us,C_4streams_us,D_eventchain_us,rep" >"$out"
for rep in 1 2 3; do
  for q in default 1 2 4 8; do
    if [[ $q == default ]]; then line=$(env -u GPU_MAX_HW_QUEUES ./launch_latency | tee /dev/stderr | grep ^CSV)
    else line=$(GPU_MAX_HW_QUEUES=$q ./launch_latency | tee /dev/stderr | grep ^CSV); fi
    echo "${line#CSV,},$rep" >>"$out"
  done
done
echo
echo "Resumen (mediana de 3, us):"
python3 - "$out" <<'EOF'
import csv, sys, statistics as st, collections
d = collections.defaultdict(list)
for r in csv.DictReader(open(sys.argv[1])):
    d[r["hwq"]].append(r)
print(f"{'HWQ':>8} {'A 1 stream':>11} {'B ida/vuelta':>13} {'C 4 streams':>12} {'D eventos':>10}")
for q in ["default", "1", "2", "4", "8"]:
    if q not in d: continue
    m = lambda k: st.median(float(r[k]) for r in d[q])
    print(f"{q:>8} {m('A_1stream_us'):11.2f} {m('B_roundtrip_us'):13.2f} {m('C_4streams_us'):12.2f} {m('D_eventchain_us'):10.2f}")
EOF
echo "Guardado en $out"
