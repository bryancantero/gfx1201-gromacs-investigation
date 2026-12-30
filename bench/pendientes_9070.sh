#!/usr/bin/env bash
# Pendientes rápidos en la RX 9070 XT (~35 min), mismas condiciones que hoy (kernel -44, fw 0x97, CWSR=1, 250 W).
#   1) Segfault rc=139: agua 3k upd_cpu, build stock, 8 corridas, guarda core dump        (~8 min)
#   2) Rellenar las repeticiones que fallaron en la corrida "tal cual"                    (~5 min)
#   3) Build fixed el mismo día (agua upd_cpu + Kutzner, HWQ=2) para la tabla del foro    (~15 min)
#   4) OpenMM, una configuración (HIP, PME stream on), para ver el efecto del límite de 250 W (~3 min)
# Uso:  bash ~/Documents/gromacs-bench/pendientes_9070.sh
# Test del crash: bash pendientes_9070.sh crash-test   (~32 min; variantes A-D + F minimizado)
# Antes de formatear: bash pendientes_9070.sh antes-de-formatear   (~40 min; atomic_race + 5 variantes del crash)
# Prueba CWSR=0 (opcional, requiere 2 reinicios):
#       bash pendientes_9070.sh cwsr-on    -> pone amdgpu.cwsr_enable=0 en GRUB; luego: sudo reboot
#       bash pendientes_9070.sh cwsr-test  -> (tras reiniciar) hsa_run.sh con CWSR=0 y revierte GRUB; luego: sudo reboot
set -uo pipefail
B=$HOME/Documents/gromacs-bench
log()  { printf '\n\033[1;36m[%s] === %s ===\033[0m\n' "$(date +%H:%M:%S)" "$*" | tee -a "$OUT/resumen.txt"; }
nota() { echo "   $*" | tee -a "$OUT/resumen.txt"; }

# ------------------------------------------------------------------ test del crash (memory fault en el spread)
# crash_runs <etiqueta> <N> <modo update: cpu|gpu> <GMXRC> [VAR=valor ...]
crash_runs() {
  local tag=$1 n=$2 upd=$3 rc_file=$4; shift 4
  local ok=0 bad=0
  (
    set +u; source "$rc_file"; set -u
    for i in $(seq "$n"); do
      wd="$OUT/crash_${tag}_r$i"; mkdir -p "$wd"
      ( cd "$wd" && env -u GPU_MAX_HW_QUEUES "$@" OMP_NUM_THREADS=8 gmx mdrun -s "${TPR:-$B/tprs/water_pme_0003.tpr}" \
          -ntmpi 1 -ntomp 8 -pin on -nb gpu -pme gpu -bonded auto -update "$upd" \
          -nsteps -1 -maxh 0.0125 -resethway -noconfout -cpt -1 -g md.log -e ener.edr ) >"$wd/stdout.txt" 2>&1
      rc=$?
      why=""; grep -q MEMORY_FAULT "$wd/stdout.txt" && why="memory fault"; grep -q "can not be settled" "$wd/stdout.txt" && why="SETTLE"
      ns=$(awk '/^Performance:/{print $2}' "$wd/md.log" 2>/dev/null | tail -n1)
      echo "   $tag r$i: rc=$rc ${ns:+$ns ns/día} $why" | tee -a "$OUT/resumen.txt"
      ls "$wd"/gpucore.* >/dev/null 2>&1 && [[ -n $(ls "$OUT"/crash_*/gpucore.* 2>/dev/null | head -2 | tail -n +2) ]] && rm -f "$wd"/gpucore.*
      rm -f "$wd/ener.edr" "$wd"/*.pdb; sleep 2
    done
  )
  echo "   >>> $tag: fallas $(grep -c "^   $tag r.*rc=[1-9]" "$OUT/resumen.txt") de $n" | tee -a "$OUT/resumen.txt"
}

GFX=$(/opt/rocm/bin/rocminfo 2>/dev/null | awk '/Name: *gfx1/ {print $2; exit}') || true
[[ $GFX == gfx1201 ]] || { echo "La GPU detectada es '$GFX', no gfx1201 (9070 XT)."; exit 1; }

# ------------------------------------------------------------------ modo CWSR (opcional)
if [[ ${1:-} == cwsr-on ]]; then
  grep -q cwsr_enable /etc/default/grub && { echo "Ya hay cwsr_enable en GRUB."; exit 0; }
  sudo sed -i 's/amdgpu.ppfeaturemask=0xfff7ffff/& amdgpu.cwsr_enable=0/' /etc/default/grub && sudo update-grub
  grep CMDLINE_LINUX_DEFAULT /etc/default/grub; echo "Listo. Ahora: sudo reboot  y después:  bash $0 cwsr-test"; exit 0
fi
if [[ ${1:-} == cwsr-test ]]; then
  OUT="$B/cwsr0_9070_$(date +%Y%m%d_%H%M)"; mkdir -p "$OUT"
  log "Prueba con CWSR=0"
  nota "cwsr_enable=$(cat /sys/module/amdgpu/parameters/cwsr_enable)  cmdline: $(grep -o 'amdgpu[^ ]*' /proc/cmdline | tr '\n' ' ')"
  [[ $(cat /sys/module/amdgpu/parameters/cwsr_enable) == 0 ]] || { nota "CWSR no está en 0: ¿reiniciaste?"; exit 1; }
  bash "$B/hw-bench/ventilador.sh" >"$OUT/ventilador.txt" 2>&1
  ( cd "$B/small-kernels" && bash hsa_run.sh ) 2>&1 | tee "$OUT/hsa.log" | grep -E "^ *[0-9]|^barrera|Listo"
  log "Crash con CWSR=0: agua 3k upd_cpu stock, 8 corridas (~6 min)"
  crash_runs cwsr0_upd_cpu 8 cpu "$HOME/gromacs-hip/bin/GMXRC"
  sudo sed -i 's/ amdgpu.cwsr_enable=0//' /etc/default/grub && sudo update-grub
  nota "GRUB revertido (sin cwsr_enable). Reinicia: sudo reboot"
  exit 0
fi

if [[ ${1:-} == crash-test ]]; then
  OUT="$B/crash_9070_$(date +%Y%m%d_%H%M)"; mkdir -p "$OUT"
  log "Test del crash (agua 3k, build stock, 8 corridas por variante, ~32 min)"
  bash "$B/hw-bench/ventilador.sh" >"$OUT/ventilador.txt" 2>&1
  nota "cwsr_enable=$(cat /sys/module/amdgpu/parameters/cwsr_enable)"
  log "A) Base: update en CPU (debería fallar ~1 de 3)"
  crash_runs base_upd_cpu 8 cpu "$HOME/gromacs-hip/bin/GMXRC"
  log "B) Update en CPU con kernels y copias serializados (si ya no falla: es una carrera de sincronización)"
  crash_runs serial_upd_cpu 8 cpu "$HOME/gromacs-hip/bin/GMXRC" AMD_SERIALIZE_KERNEL=3 AMD_SERIALIZE_COPY=3
  log "C) Update en GPU (control: nunca ha fallado)"
  crash_runs upd_gpu 8 gpu "$HOME/gromacs-hip/bin/GMXRC"
  log "D) Update en CPU con el build fixed (¿cambia algo el parche?)"
  crash_runs fixed_upd_cpu 8 cpu "$HOME/gromacs-hip-fixed/bin/GMXRC"
  log "F) Update en CPU con la caja de 3k minimizada primero (descarta que sea la estructura)"
  (
    set +u; source "$HOME/gromacs-hip/bin/GMXRC"; set -u
    W="$B/inputs/water-cut1.0_GMX50_bare/0003"; EM="$OUT/em"; mkdir -p "$EM"
    grep -viE '^ *(integrator|nsteps|tcoupl|pcoupl|tc[-_]grps|tau[-_]t|ref[-_]t|tau[-_]p|ref[-_]p|compressibility|gen[-_]vel|gen[-_]temp|continuation|dt) *=' "$W/pme.mdp" >"$EM/em.mdp"
    printf 'integrator = steep\nnsteps = 5000\nemtol = 100\nemstep = 0.01\n' >>"$EM/em.mdp"
    gmx grompp -f "$EM/em.mdp" -c "$W/conf.gro" -p "$W/topol.top" -o "$EM/em.tpr" -po "$EM/em_out.mdp" -maxwarn 2 >"$EM/grompp_em.log" 2>&1
    ( cd "$EM" && gmx mdrun -s em.tpr -deffnm em -ntmpi 1 -ntomp 8 -nb gpu ) >"$EM/mdrun_em.log" 2>&1
    gmx grompp -f "$W/pme.mdp" -c "$EM/em.gro" -p "$W/topol.top" -o "$EM/water_pme_0003_em.tpr" -po "$EM/md_out.mdp" -maxwarn 2 >"$EM/grompp_md.log" 2>&1
    grep -E "Steepest Descents converged|did not converge|Potential Energy|Maximum force" "$EM/em.log" 2>/dev/null | tail -3 | sed 's/^/   /' | tee -a "$OUT/resumen.txt"
  )
  if [[ -f "$OUT/em/water_pme_0003_em.tpr" ]]; then
    TPR="$OUT/em/water_pme_0003_em.tpr" crash_runs minimizado_upd_cpu 8 cpu "$HOME/gromacs-hip/bin/GMXRC"
  else
    nota "No se pudo armar el .tpr minimizado (ver $OUT/em/*.log); salto F."
  fi
  log "Listo. Resumen en $OUT/resumen.txt"
  exit 0
fi

# ------------------------------------------------------------------ antes de formatear (~40 min)
# 1) atomic_race: ¿la atómica FP32 suma exacto con trabajo concurrente? (sin GROMACS)      (~5 min)
# 2) Crash GROMACS, agua 3k upd_cpu, 8 corridas por variante:                               (~35 min)
#    base (control del día) · solo AMD_SERIALIZE_KERNEL=3 · solo AMD_SERIALIZE_COPY=3 ·
#    GPU_MAX_HW_QUEUES=1 · build CAS
if [[ ${1:-} == antes-de-formatear ]]; then
  OUT="$B/antes_formatear_9070_$(date +%Y%m%d_%H%M)"; mkdir -p "$OUT"
  log "Antes de formatear: estado"
  bash "$B/hw-bench/ventilador.sh" >"$OUT/ventilador.txt" 2>&1
  { uname -r; echo "cwsr_enable=$(cat /sys/module/amdgpu/parameters/cwsr_enable)"; amdgpu_top -d 2>/dev/null | grep -E "MES |GFX_MEC"; } | sed 's/^/   /' | tee -a "$OUT/resumen.txt"

  log "1) atomic_race: spread con valores enteros (la suma en float debe ser EXACTA)"
  AR="$B/atomic-race"
  if [[ ! -x $AR/atomic_race || $AR/atomic_race.hip -nt $AR/atomic_race ]]; then
    /opt/rocm/bin/hipcc -O3 --offload-arch=gfx1101 --offload-arch=gfx1201 "$AR/atomic_race.hip" -o "$AR/atomic_race" \
      >"$OUT/atomic_race_build.log" 2>&1 || { nota "No compiló atomic_race (ver $OUT/atomic_race_build.log); sigo con GROMACS."; }
  fi
  if [[ -x $AR/atomic_race ]]; then
    ar() {  # ar <etiqueta> "<VAR=valor ...>" <argumentos de atomic_race...>
      local tag=$1 envs=$2; shift 2
      local line; line=$(env -u GPU_MAX_HW_QUEUES $envs "$AR/atomic_race" "$@" 2>&1 | tail -n1)
      echo "$tag | $line" >>"$OUT/atomic_race.txt"
      echo "$line" | awk -v t="$tag" '{b=c=d="?"; for(i=1;i<=NF;i++){if($i~/^bad_iters=/)b=$i; if($i~/^bad_cells=/)c=$i; if($i~/^max_diff=/)d=$i}
                                      printf "   %-34s %s %s %s\n", t, b, c, d}' | tee -a "$OUT/resumen.txt"
    }
    for m in native cas int32; do
      for mo in solo conc shared; do ar "$m $mo HWQ=default" "" $m $mo 4 1000; done
    done
    ar "native conc HWQ=1"            "GPU_MAX_HW_QUEUES=1"    native conc   4 1000
    ar "native shared HWQ=1"          "GPU_MAX_HW_QUEUES=1"    native shared 4 1000
    ar "native conc HWQ=2"            "GPU_MAX_HW_QUEUES=2"    native conc   4 1000
    ar "native conc SERIALIZE_KERNEL" "AMD_SERIALIZE_KERNEL=3" native conc   4 1000
    ar "native conc SERIALIZE_COPY"   "AMD_SERIALIZE_COPY=3"   native conc   4 1000
    ar "native conc 8 streams"        ""                       native conc   8 500
    ar "native conc malla 384k"       ""                       native conc   4 300 384000 200 104 104
    nota "(bad_cells=0 en todo = la atómica suma exacto; cualquier valor > 0 en native = sumas erróneas)"
  fi

  log "2a) Base del día: stock upd_cpu"
  crash_runs af_base 8 cpu "$HOME/gromacs-hip/bin/GMXRC"
  log "2b) Solo kernels serializados (AMD_SERIALIZE_KERNEL=3)"
  crash_runs af_serial_kernel 8 cpu "$HOME/gromacs-hip/bin/GMXRC" AMD_SERIALIZE_KERNEL=3
  log "2c) Solo copias serializadas (AMD_SERIALIZE_COPY=3)"
  crash_runs af_serial_copy 8 cpu "$HOME/gromacs-hip/bin/GMXRC" AMD_SERIALIZE_COPY=3
  log "2d) Una sola cola de hardware (GPU_MAX_HW_QUEUES=1)"
  crash_runs af_hwq1 8 cpu "$HOME/gromacs-hip/bin/GMXRC" GPU_MAX_HW_QUEUES=1
  log "2e) Build CAS, update en CPU (control del mismo día)"
  crash_runs af_cas 8 cpu "$HOME/gromacs-hip-cas/bin/GMXRC"
  log "Listo. Resumen en $OUT/resumen.txt"
  exit 0
fi

# ------------------------------------------------------------------ corrida normal
OUT="$B/pendientes_9070_$(date +%Y%m%d_%H%M)"; mkdir -p "$OUT"
log "0) Estado, ventilador y potencia"
bash "$B/hw-bench/ventilador.sh" 2>&1 | tee "$OUT/ventilador.txt" | head -2
{ uname -r; echo "cwsr_enable=$(cat /sys/module/amdgpu/parameters/cwsr_enable)"; amdgpu_top -d 2>/dev/null | grep -E "MES |GFX_MEC"; } | tee -a "$OUT/resumen.txt"

log "1) Segfault: agua 3k upd_cpu, build stock, 4 corridas x HWQ default/2 (~8 min)"
ulimit -c unlimited
(
  set +u; source "$HOME/gromacs-hip/bin/GMXRC"; set -u
  for hwq in default 2; do
    for i in 1 2 3 4; do
      wd="$OUT/1_seg_hwq${hwq}_r$i"; mkdir -p "$wd"; start=$(date '+%Y-%m-%d %H:%M:%S')
      if [[ $hwq == default ]]; then e=(env -u GPU_MAX_HW_QUEUES); else e=(env GPU_MAX_HW_QUEUES=$hwq); fi
      ( cd "$wd" && "${e[@]}" OMP_NUM_THREADS=8 gmx mdrun -s "$B/tprs/water_pme_0003.tpr" \
          -ntmpi 1 -ntomp 8 -pin on -nb gpu -pme gpu -bonded auto -update cpu \
          -nsteps -1 -maxh 0.0125 -resethway -noconfout -cpt -1 -g md.log -e ener.edr ) >"$wd/stdout.txt" 2>&1
      rc=$?
      ns=$(awk '/^Performance:/{print $2}' "$wd/md.log" 2>/dev/null | tail -n1)
      nota "HWQ=$hwq r$i: rc=$rc  ${ns:-SIN RESULTADO} ns/día"
      if [[ $rc -ne 0 ]]; then
        tail -15 "$wd/stdout.txt" | sed 's/^/        /' | tee -a "$OUT/resumen.txt"
        command -v coredumpctl >/dev/null && coredumpctl info --since "$start" gmx >"$wd/coredump_info.txt" 2>&1 || true
      fi
      rm -f "$wd/ener.edr"; sleep 3
    done
  done
)

cd "$B"
log "2) Rellenar repeticiones de la corrida 'tal cual' (solo corre lo que falta, ~5 min)"
SYSTEMS="water_pme_0003 water_pme_0048 water_pme_0384 benchSNC benchBNC benchMEM benchRIB" MODES_LIST="all_gpu upd_cpu" \
  QUEUES="default 2" THREADS=8 REPS=3 ./run_gromacs_bench.sh run 2>&1 | tee "$OUT/2_talcual.log" | grep -E "ns/día|FALLÓ"

log "3) Build fixed el mismo día: agua upd_cpu + Kutzner, HWQ=2 (~15 min)"
FIX=(BUILD_LABEL=fixed-fw97 GMXRC="$HOME/gromacs-hip-fixed/bin/GMXRC" THREADS=8 QUEUES=2 REPS=2)
env "${FIX[@]}" SYSTEMS="water_pme_0003 water_pme_0048 water_pme_0384" MODES_LIST=upd_cpu \
    ./run_gromacs_bench.sh run 2>&1 | tee "$OUT/3_fixed_agua.log" | grep -E "ns/día|FALLÓ"
env "${FIX[@]}" SYSTEMS="benchSNC benchBNC benchMEM benchRIB" MODES_LIST=upd_cpu \
    ./run_gromacs_bench.sh run 2>&1 | tee "$OUT/3_fixed_kutzner.log" | grep -E "ns/día|FALLÓ"
./run_gromacs_bench.sh summary >"$OUT/3_summary.log" 2>&1
python3 - "$B/results/gromacs_runs.csv" <<'PY' | tee -a "$OUT/resumen.txt"
import csv, sys, statistics as st, collections
d = collections.defaultdict(list)
for x in csv.DictReader(open(sys.argv[1])):
    if x['status'] == 'ok' and x['ntomp'] == '8':
        d[(x['gpu'], x['build'], x['system'], x['mode'], x['hwq'])].append(float(x['ns_day']))
print("   sistema          modo     | 7800 stock def | 9070 stock HWQ2 | 9070 fixed-fw97 HWQ2 | fixed/7800")
for s in ['water_pme_0003', 'water_pme_0048', 'water_pme_0384', 'benchSNC', 'benchBNC', 'benchMEM', 'benchRIB']:
    for mo in ['all_gpu', 'upd_cpu']:
        r = d.get(('7800XT', 'hip-default', s, mo, 'default')); a = d.get(('9070XT', 'hip-default', s, mo, '2')); f = d.get(('9070XT', 'fixed-fw97', s, mo, '2'))
        if r and (a or f):
            R = st.median(r); A = st.median(a) if a else float('nan'); F = st.median(f) if f else float('nan')
            print(f"   {s:16s} {mo:8s} | {R:14.1f} | {A:15.1f} | {F:20.1f} | {F/R:.2f}")
PY

log "4) OpenMM, HIP, HWQ default, PME stream on (~3 min)"
(
  set +u; source "$HOME/openmm/env.sh"; set -u
  cd "$B/openmm-bench" && env -u GPU_MAX_HW_QUEUES "$HOME/venvs/openmm/bin/python" benchmark.py --platform=HIP \
    --test=pme,apoa1pme,amber20-cellulose,amber20-stmv --seconds=30 --precision=single --style=table \
    --outfile="$OUT/4_openmm.json" >"$OUT/4_openmm.log" 2>&1
)
grep -E "^(pme|apoa1pme|amber20)" "$OUT/4_openmm.log" | awk '{print "   "$1, $NF" ns/día"}' | tee -a "$OUT/resumen.txt"

log "Listo. Resumen en $OUT/resumen.txt"
