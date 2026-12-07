#!/usr/bin/env bash
# Siguientes tests del crash en la RX 9070 XT (~30 min), mismo sistema que hoy (kernel -44, fw 0x97, CWSR=1, 250 W).
#   1) Core dumps que ya existen: GPU (gpucore.*) con rocgdb y host (coredumpctl + gdb)     (~2 min)
#   2) coord_race: copia de coordenadas host->GPU en cada paso, como GROMACS con update en CPU (~2 min)
#   3) Crash GROMACS, agua 3k upd_cpu, 8 corridas: build nounsafe · stock -pmefft cpu · stock -pme cpu (~18 min)
#   4) Stock upd_cpu dentro de rocgdb hasta atrapar un crash (máx. 6 intentos)             (~1-8 min)
# Uso:  bash ~/Documents/gromacs-bench/siguientes_9070.sh            (todo)
#       bash ~/Documents/gromacs-bench/siguientes_9070.sh 2 4        (solo los pasos 2 y 4)
set -uo pipefail
B=$HOME/Documents/gromacs-bench
OUT="$B/siguientes_9070_$(date +%Y%m%d_%H%M)"; mkdir -p "$OUT"
PASOS=${*:-1 2 3 4}
quiero() { [[ " $PASOS " == *" $1 "* ]]; }
log()  { printf '\n\033[1;36m[%s] === %s ===\033[0m\n' "$(date +%H:%M:%S)" "$*" | tee -a "$OUT/resumen.txt"; }
nota() { echo "   $*" | tee -a "$OUT/resumen.txt"; }

GFX=$(/opt/rocm/bin/rocminfo 2>/dev/null | awk '/Name: *gfx1/ {print $2; exit}') || true
[[ $GFX == gfx1201 ]] || { echo "La GPU detectada es '$GFX', no gfx1201 (9070 XT)."; exit 1; }

# crash_runs <etiqueta> <N> <update: cpu|gpu> <GMXRC> [VAR=valor ...]; PME_ARGS cambia los flags de PME
crash_runs() {
  local tag=$1 n=$2 upd=$3 rc_file=$4; shift 4
  (
    set +u; source "$rc_file"; set -u
    for i in $(seq "$n"); do
      wd="$OUT/crash_${tag}_r$i"; mkdir -p "$wd"
      ( cd "$wd" && env -u GPU_MAX_HW_QUEUES "$@" OMP_NUM_THREADS=8 gmx mdrun -s "$B/tprs/water_pme_0003.tpr" \
          -ntmpi 1 -ntomp 8 -pin on -nb gpu ${PME_ARGS:--pme gpu} -bonded auto -update "$upd" \
          -nsteps -1 -maxh 0.0125 -resethway -noconfout -cpt -1 -g md.log -e ener.edr ) >"$wd/stdout.txt" 2>&1
      rc=$?
      why=""; grep -q MEMORY_FAULT "$wd/stdout.txt" && why="memory fault"; grep -q "can not be settled" "$wd/stdout.txt" && why="SETTLE"
      grep -qiE "Inconsistency in user input|Fatal error" "$wd/stdout.txt" && [[ -z $why ]] && why="(error de GROMACS: ver stdout)"
      ns=$(awk '/^Performance:/{print $2}' "$wd/md.log" 2>/dev/null | tail -n1)
      echo "   $tag r$i: rc=$rc ${ns:+$ns ns/día} $why" | tee -a "$OUT/resumen.txt"
      rm -f "$wd"/gpucore.* "$wd/ener.edr" "$wd"/*.pdb; sleep 2
    done
  )
  echo "   >>> $tag: fallas $(grep -c "^   $tag r.*rc=[1-9]" "$OUT/resumen.txt") de $n" | tee -a "$OUT/resumen.txt"
}

ROCGDB=$(command -v rocgdb || ls /opt/rocm*/bin/rocgdb /opt/rocm/core-*/bin/rocgdb 2>/dev/null | head -1)
log "0) Estado"
bash "$B/hw-bench/ventilador.sh" >"$OUT/ventilador.txt" 2>&1
{ uname -r; echo "cwsr_enable=$(cat /sys/module/amdgpu/parameters/cwsr_enable)"; amdgpu_top -d 2>/dev/null | grep -E "MES |GFX_MEC"
  echo "rocgdb: ${ROCGDB:-NO ENCONTRADO}"; echo "gdb: $(command -v gdb || echo NO ENCONTRADO)"; } | sed 's/^/   /' | tee -a "$OUT/resumen.txt"

# ------------------------------------------------------------------ 1) core dumps existentes
if quiero 1; then
  log "1) Core dumps que ya existen"
  mapfile -t CORES < <(find "$B" -name 'gpucore.*' -size +1M 2>/dev/null | sort)
  nota "gpucore encontrados: ${#CORES[@]}"; printf '      %s\n' "${CORES[@]}" | tee -a "$OUT/resumen.txt"
  GMXBIN=$(set +u; source "$HOME/gromacs-hip/bin/GMXRC"; command -v gmx)
  if [[ -n ${ROCGDB:-} && ${#CORES[@]} -gt 0 ]]; then
    c=${CORES[0]}
    timeout 180 "$ROCGDB" -q -batch -ex "set pagination off" -ex "info agents" -ex "info threads" -ex "bt 20" \
      -ex "info registers pc" -ex "x/16i \$pc-32" -ex "info dispatches" "$GMXBIN" -c "$c" >"$OUT/1_rocgdb_gpucore.txt" 2>&1
    nota "rocgdb sobre $(basename "$c"): $(wc -l <"$OUT/1_rocgdb_gpucore.txt") líneas -> 1_rocgdb_gpucore.txt"
    grep -iE "AMDGPU Wave|signal|violation|fault|^#0|=>" "$OUT/1_rocgdb_gpucore.txt" | head -12 | sed 's/^/      /' | tee -a "$OUT/resumen.txt"
  fi
  if command -v coredumpctl >/dev/null; then
    coredumpctl list gmx --no-pager >"$OUT/1_coredumpctl_list.txt" 2>&1
    nota "Cores de host de gmx en el sistema: $(grep -c 'gmx' "$OUT/1_coredumpctl_list.txt" || true)"
    tail -n 6 "$OUT/1_coredumpctl_list.txt" | sed 's/^/      /' | tee -a "$OUT/resumen.txt"
    if command -v gdb >/dev/null; then
      for pid in $(awk '/gmx$/ || /gmx / {for(i=1;i<=NF;i++) if($i ~ /^[0-9]+$/ && $(i+1) ~ /^[0-9]+$/) {print $i; break}}' "$OUT/1_coredumpctl_list.txt" | tail -n 3); do
        coredumpctl debug "$pid" --no-pager --debugger-arguments="-q -batch -ex 'thread apply 1 bt 25' -ex 'info threads'" \
          >"$OUT/1_host_bt_$pid.txt" 2>&1 < /dev/null
        nota "backtrace host PID $pid -> 1_host_bt_$pid.txt"
        grep -E "^#[0-9]" "$OUT/1_host_bt_$pid.txt" | head -8 | sed 's/^/      /' | tee -a "$OUT/resumen.txt"
      done
    else
      nota "gdb no está instalado: para los backtrace del host -> sudo apt install gdb (y repetir: bash $0 1)"
    fi
  fi
fi

# ------------------------------------------------------------------ 2) coord_race
if quiero 2; then
  log "2) coord_race: coordenadas host->GPU en cada paso + spread + no enlazadas en paralelo"
  AR="$B/atomic-race"
  if [[ ! -x $AR/coord_race || $AR/coord_race.hip -nt $AR/coord_race ]]; then
    /opt/rocm/bin/hipcc -O3 --offload-arch=gfx1101 --offload-arch=gfx1201 "$AR/coord_race.hip" -o "$AR/coord_race" \
      >"$OUT/coord_race_build.log" 2>&1 || nota "No compiló coord_race (ver $OUT/coord_race_build.log)"
  fi
  if [[ -x $AR/coord_race ]]; then
    cr() {  # cr <etiqueta> "<VAR=valor ...>" <args>
      local tag=$1 envs=$2; shift 2
      local line; line=$(env -u GPU_MAX_HW_QUEUES $envs "$AR/coord_race" "$@" 2>&1 | tail -n1)
      echo "$tag | $line" >>"$OUT/coord_race.txt"
      echo "$line" | awk -v t="$tag" '{b=c=o=u="?"; for(i=1;i<=NF;i++){if($i~/^bad_iters=/)b=$i; if($i~/^bad_cells=/)c=$i; if($i~/^oob=/)o=$i; if($i=="us/paso")u=$(i-1)" us/paso"}
                                      printf "   %-30s %s %s %s  (%s)\n", t, b, c, o, u}' | tee -a "$OUT/resumen.txt"
    }
    cr "3k HWQ=default"            ""                       5000 3000 32 32 32
    cr "3k HWQ=1"                  "GPU_MAX_HW_QUEUES=1"    5000 3000 32 32 32
    cr "3k HWQ=2"                  "GPU_MAX_HW_QUEUES=2"    5000 3000 32 32 32
    cr "3k HWQ=8"                  "GPU_MAX_HW_QUEUES=8"    5000 3000 32 32 32
    cr "48k HWQ=default"           ""                       2000 48000 100 52 52
    cr "3k SERIALIZE_KERNEL"       "AMD_SERIALIZE_KERNEL=3" 2000 3000 32 32 32
    cr "3k SIN ESPERA (control -)" ""                       2000 3000 32 32 32 1
    nota "(lo normal: todo en 0 menos el control SIN ESPERA, que debe dar errores; si no, el test no es sensible)"
  fi
fi

# ------------------------------------------------------------------ 3) variantes de GROMACS
if quiero 3; then
  log "3a) Build nounsafe (sin -munsafe-fp-atomics), upd_cpu"
  if [[ -f $HOME/gromacs-hip-nounsafe/bin/GMXRC ]]; then
    crash_runs sg_nounsafe 8 cpu "$HOME/gromacs-hip-nounsafe/bin/GMXRC"
  else nota "No existe ~/gromacs-hip-nounsafe/bin/GMXRC; salto."; fi
  log "3b) Stock, FFT de PME en CPU (-pmefft cpu), upd_cpu"
  PME_ARGS="-pme gpu -pmefft cpu" crash_runs sg_pmefft_cpu 8 cpu "$HOME/gromacs-hip/bin/GMXRC"
  log "3c) Stock, PME completo en CPU (-pme cpu), upd_cpu"
  PME_ARGS="-pme cpu" crash_runs sg_pme_cpu 8 cpu "$HOME/gromacs-hip/bin/GMXRC"
fi

# ------------------------------------------------------------------ 4) crash dentro de rocgdb
if quiero 4; then
  log "4) Stock upd_cpu dentro de rocgdb hasta atrapar un crash (máx. 6 intentos)"
  if [[ -z ${ROCGDB:-} ]]; then
    nota "rocgdb no encontrado; salto."
  else
    (
      set +u; source "$HOME/gromacs-hip/bin/GMXRC"; set -u
      GMXBIN=$(command -v gmx)
      for i in 1 2 3 4 5 6; do
        wd="$OUT/rocgdb_r$i"; mkdir -p "$wd"; cd "$wd"
        env -u GPU_MAX_HW_QUEUES OMP_NUM_THREADS=8 timeout 300 "$ROCGDB" -q -batch \
          -ex "set pagination off" -ex "set confirm off" -ex "set amdgpu precise-memory on" -ex run \
          -ex "info inferiors" -ex "info agents" -ex "info threads" -ex "bt 30" -ex "info registers" \
          -ex "x/24i \$pc-48" -ex "info lanes" -ex "info dispatches" -ex "thread apply all bt 6" -ex kill \
          --args "$GMXBIN" mdrun -s "$B/tprs/water_pme_0003.tpr" -ntmpi 1 -ntomp 8 -pin on -nb gpu -pme gpu \
          -bonded auto -update cpu -nsteps -1 -maxh 0.0125 -resethway -noconfout -cpt -1 -g md.log -e ener.edr \
          >"$wd/rocgdb.txt" 2>&1
        rm -f "$wd/ener.edr" "$wd"/gpucore.*
        if grep -qE "received signal|Memory violation|SIGSEGV|SIGABRT|aborted" "$wd/rocgdb.txt"; then
          echo "   intento $i: CRASH ATRAPADO -> $wd/rocgdb.txt" | tee -a "$OUT/resumen.txt"
          grep -E "received signal|violation|^#[0-9]|=> |AMDGPU Wave|can not be settled" "$wd/rocgdb.txt" | head -20 | sed 's/^/      /' | tee -a "$OUT/resumen.txt"
          break
        fi
        ns=$(awk '/^Performance:/{print $2}' "$wd/md.log" 2>/dev/null | tail -n1)
        echo "   intento $i: sin crash ${ns:+($ns ns/día bajo rocgdb)}" | tee -a "$OUT/resumen.txt"
      done
    )
  fi
fi

log "Listo. Resumen en $OUT/resumen.txt"
