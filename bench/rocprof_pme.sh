#!/usr/bin/env bash
# Perfilado por kernel de GROMACS con rocprofv3: agua 48k con PME y con RF (control).
# Uso: ./rocprof_pme.sh            (usa el build cas y GPU_MAX_HW_QUEUES=2)
#      GMXRC=... LABEL=... HWQ=... ./rocprof_pme.sh
# Resultado: prof/<GPU>_<LABEL>_<sistema>/ con kernel_stats.csv y un .pftrace para Perfetto.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GMXRC="${GMXRC:-$HOME/gromacs-hip-cas/bin/GMXRC}"
LABEL="${LABEL:-cas}"
HWQ="${HWQ:-2}"
NSTEPS="${NSTEPS:-4000}"
SYSTEMS="${SYSTEMS:-water_pme_0048 water_rf_0048}"

set +u; source "$GMXRC"; set -u
command -v rocprofv3 >/dev/null || { echo "No encuentro rocprofv3 (busca en /opt/rocm/bin)"; exit 1; }
GPU=$(rocminfo 2>/dev/null | awk '/^ *Name: *gfx/ {print $2; exit}')

for sys in $SYSTEMS; do
  case $sys in water_rf_*) pme="";; *) pme="-pme gpu";; esac
  out="$HERE/prof/${GPU}_${LABEL}_${sys}"
  rm -rf "$out"; mkdir -p "$out"
  echo "== $sys en $GPU ($LABEL, HWQ=$HWQ) -> $out"
  ( cd "$out" && GPU_MAX_HW_QUEUES="$HWQ" OMP_NUM_THREADS=8 \
    rocprofv3 --kernel-trace --memory-copy-trace --stats \
      --output-format csv pftrace -d "$out/trace" -o run -- \
      gmx mdrun -s "$HERE/tprs/$sys.tpr" -ntmpi 1 -ntomp 8 -pin on \
        -nb gpu $pme -update gpu -nsteps "$NSTEPS" -notunepme \
        -noconfout -cpt -1 -g md.log ) >"$out/rocprof.log" 2>&1
  echo "   rc=$?  ns/día: $(awk '/^Performance:/{print $2}' "$out/md.log" 2>/dev/null)"
  find "$out/trace" -name '*kernel_stats.csv' -exec cp {} "$out/kernel_stats.csv" \; 2>/dev/null
  find "$out/trace" -name '*.pftrace' -exec cp {} "$out/" \; 2>/dev/null
  if [[ -f $out/kernel_stats.csv ]]; then
    echo "   Top kernels (tiempo total):"
    python3 - "$out/kernel_stats.csv" <<'EOF'
import csv, sys
rows = list(csv.DictReader(open(sys.argv[1])))
k = next(c for c in rows[0] if c.lower() in ("totaldurationns", "total_duration", "totalduration"))
tot = sum(float(r[k]) for r in rows)
for r in sorted(rows, key=lambda r: -float(r[k]))[:10]:
    name = r.get("Name") or r.get("KernelName") or list(r.values())[0]
    print(f"   {100*float(r[k])/tot:5.1f} %  {r.get('Calls','?'):>7} llamadas  {name[:90]}")
EOF
  else
    echo "   (no encontré kernel_stats.csv; revisa $out/rocprof.log)"
  fi
done
echo "Listo. Abre los .pftrace en https://ui.perfetto.dev para ver la línea de tiempo."
