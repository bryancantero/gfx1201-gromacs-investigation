#!/usr/bin/env bash
# =============================================================================
#  Benchmark exhaustivo de GROMACS (HIP) para GPUs AMD — RX 7800 XT / RX 9070 XT
# =============================================================================
#  Uso (desde esta carpeta):
#     ./run_gromacs_bench.sh prepare            # descarga entradas y genera los .tpr
#     ./run_gromacs_bench.sh run                # corre la matriz (PROFILE=standard)
#     ./run_gromacs_bench.sh summary            # resume resultados (mediana, CV, etc.)
#     ./run_gromacs_bench.sh all                # prepare + run + summary
#     ./run_gromacs_bench.sh plan               # muestra cuántas corridas faltan y ETA
#
#  Perfiles (variable PROFILE):
#     quick     ~4 sistemas, 2 modos, HWQ {def,2}, 8 hilos, 2 rep      (~20-30 min)
#     standard  18 sistemas, 4 modos, HWQ {def,2}, 8 hilos, 3 rep      (varias horas)
#     full      21 sistemas, 4 modos, HWQ {def,1,2,4,8}, 8 y 16 hilos, 3 rep (más de un día)
#     pme       diagnóstico de PME: 6 cajas de agua PME, modos all_gpu / pmefft_cpu /
#               sep_pme / nb_only, HWQ {1,2}, 8 hilos, 2 rep  (~2-3 h)
#
#  Modos de offload:
#     all_gpu     todo en GPU            upd_cpu     update en CPU
#     bonded_cpu  bonded + update en CPU nb_only     PME en CPU (solo no enlazadas en GPU)
#     pmefft_cpu  PME en GPU pero la FFT en CPU (aísla VkFFT)
#     sep_pme     PME en un rango aparte (-ntmpi 2 -npme 1, los dos en la misma GPU)
#
#  Otras variables:
#     GMXRC=/ruta/a/GMXRC       build de GROMACS a usar (def: ~/gromacs-hip/bin/GMXRC)
#     BUILD_LABEL=nombre        etiqueta del build en el CSV (def: hip-default)
#     RUN_SECONDS=45            duración base de cada corrida (se escala en sistemas grandes)
#     COOLDOWN=5                pausa entre corridas (s)
#     REPS=3                    repeticiones (sobrescribe el perfil)
#     SYSTEMS="a b c"           lista de sistemas (sobrescribe el perfil)
#     THREADS="8"               hilos OpenMP a probar (sobrescribe el perfil)
#     QUEUES="default 2"        valores de GPU_MAX_HW_QUEUES (sobrescribe el perfil)
#     MODES_LIST="all_gpu upd_cpu"  modos de offload (sobrescribe el perfil)
#
#  Es REANUDABLE: si lo cortas con Ctrl+C y lo vuelves a lanzar, salta lo ya hecho.
#  Detecta sola la GPU instalada, así que el mismo script sirve para las dos tarjetas.
# =============================================================================
set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GMXRC="${GMXRC:-$HOME/gromacs-hip/bin/GMXRC}"
BUILD_LABEL="${BUILD_LABEL:-hip-default}"
PROFILE="${PROFILE:-standard}"
RUN_SECONDS="${RUN_SECONDS:-45}"
COOLDOWN="${COOLDOWN:-5}"

INPUTS="$HERE/inputs"
TPRS="$HERE/tprs"
RUNS="$HERE/runs"
LOGS="$HERE/logs"
RESULTS="$HERE/results"
CSV="$RESULTS/gromacs_runs.csv"
KEYS="$RESULTS/.done_keys"
UNSUP="$RESULTS/.unsupported"

WATER_URL="https://ftp.gromacs.org/pub/benchmarks/water_GMX50_bare.tar.gz"
declare -A KURL=(
  [benchMEM]="https://www.mpinat.mpg.de/benchMEM"
  [benchRIB]="https://www.mpinat.mpg.de/benchRIB"
  [benchPEP-h]="https://www.mpinat.mpg.de/benchPEP-h"
  [benchSNC]="https://www.mpinat.mpg.de/632213/benchSNC.zip"
  [benchBNC]="https://www.mpinat.mpg.de/632222/benchBNC.zip"
)

log()  { printf '\033[1;36m[%s]\033[0m %s\n' "$(date +%H:%M:%S)" "$*"; }
warn() { printf '\033[1;33m[AVISO]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[ERROR]\033[0m %s\n' "$*"; exit 1; }

# --------------------------------------------------------------------------- entorno
load_gmx() {
  [[ -f "$GMXRC" ]] || die "No encuentro GMXRC en $GMXRC"
  # GMXRC usa variables sin definir: desactivar 'set -u' mientras se carga
  set +u
  # shellcheck disable=SC1090
  source "$GMXRC"
  set -u
  command -v gmx >/dev/null || die "gmx no quedó en el PATH"
}

detect_gpu() {
  GPU_NAME=$(rocminfo 2>/dev/null | awk -F: '/Marketing Name/ && /Radeon/ {gsub(/^ +| +$/,"",$2); print $2; exit}')
  GPU_ARCH=$(rocminfo 2>/dev/null | awk '/^ *Name: *gfx/ {print $2; exit}')
  GPU_NAME=${GPU_NAME:-unknown}; GPU_ARCH=${GPU_ARCH:-unknown}
  GPU_LABEL=$(sed -E 's/.*RX ?//; s/ //g' <<<"$GPU_NAME")
  [[ -z $GPU_LABEL || $GPU_LABEL == unknown ]] && GPU_LABEL=$GPU_ARCH
  HWMON=""; GPUDEV=""
  for c in /sys/class/drm/card*; do
    [[ $(basename "$c") =~ ^card[0-9]+$ ]] || continue
    [[ -r $c/device/vendor && $(cat "$c/device/vendor") == 0x1002 ]] || continue
    for h in "$c"/device/hwmon/hwmon*; do
      [[ -d $h ]] && { HWMON=$h; GPUDEV=$c/device; break 2; }
    done
  done
  [[ -z $HWMON ]] && warn "No encontré sensores hwmon de la GPU: no habrá telemetría."
}

# --------------------------------------------------------------------------- perfiles
set_profile() {
  local std=(water_pme_0001.5 water_pme_0003 water_pme_0006 water_pme_0012 water_pme_0024
             water_pme_0048 water_pme_0096 water_pme_0192 water_pme_0384 water_pme_0768
             water_pme_1536 water_rf_0003 water_rf_0048 water_rf_0384
             benchSNC benchBNC benchMEM benchRIB)
  case "$PROFILE" in
    quick)
      SYSTEMS_A=(water_pme_0003 water_pme_0048 water_pme_0384 benchMEM)
      MODES=(all_gpu upd_cpu); HWQS=(default 2); NTOMPS=(8); REPS_P=2 ;;
    standard)
      SYSTEMS_A=("${std[@]}")
      MODES=(all_gpu upd_cpu bonded_cpu nb_only); HWQS=(default 2); NTOMPS=(8); REPS_P=3 ;;
    full)
      SYSTEMS_A=("${std[@]}" water_pme_3072 water_rf_1536 benchPEP-h)
      MODES=(all_gpu upd_cpu bonded_cpu nb_only); HWQS=(default 1 2 4 8); NTOMPS=(8 16); REPS_P=3 ;;
    pme)
      SYSTEMS_A=(water_pme_0006 water_pme_0012 water_pme_0048 water_pme_0192 water_pme_0384 water_pme_1536)
      MODES=(all_gpu pmefft_cpu sep_pme nb_only); HWQS=(1 2); NTOMPS=(8); REPS_P=2 ;;
    *) die "PROFILE desconocido: $PROFILE (usa quick, standard, full o pme)" ;;
  esac
  [[ -n ${SYSTEMS:-} ]] && read -r -a SYSTEMS_A <<<"$SYSTEMS"
  [[ -n ${THREADS:-} ]] && read -r -a NTOMPS <<<"$THREADS"
  [[ -n ${QUEUES:-}  ]] && read -r -a HWQS   <<<"$QUEUES"
  [[ -n ${MODES_LIST:-} ]] && read -r -a MODES <<<"$MODES_LIST"
  REPS_N=${REPS:-$REPS_P}
}

# Duración por sistema: los grandes necesitan más tiempo (arranque + ajuste de PME)
run_seconds_for() {
  case $1 in
    benchPEP-h)                     echo $(( RUN_SECONDS * 4 )) ;;
    benchRIB|water_*_3072)          echo $(( RUN_SECONDS * 2 )) ;;
    water_*_1536|water_*_0768)      echo $(( RUN_SECONDS * 3 / 2 )) ;;
    *)                              echo "$RUN_SECONDS" ;;
  esac
}

# Flags de mdrun por modo de offload
mode_flags() {
  local mode=$1 sys=$2 pme=gpu pmecpu=cpu bonded=gpu
  [[ $sys == water_rf_* ]] && { pme=auto; pmecpu=auto; }   # reaction-field: no hay PME
  [[ $sys == water_* ]] && bonded=auto                       # agua pura: no hay bonded
  case $mode in
    all_gpu)    echo "-nb gpu -pme $pme -bonded $bonded -update gpu" ;;
    upd_cpu)    echo "-nb gpu -pme $pme -bonded $bonded -update cpu" ;;
    bonded_cpu) echo "-nb gpu -pme $pme -bonded cpu -update cpu" ;;
    nb_only)    echo "-nb gpu -pme $pmecpu -bonded cpu -update cpu" ;;
    pmefft_cpu) echo "-nb gpu -pme gpu -pmefft cpu -bonded $bonded -update auto" ;;
    sep_pme)    echo "-nb gpu -pme gpu -npme 1 -bonded $bonded -update auto" ;;
  esac
}

# ¿Tiene sentido esta combinación? (evita duplicados obvios)
skip_combo() {
  local sys=$1 mode=$2
  # En agua pura no hay interacciones bonded: bonded_cpu == upd_cpu
  [[ $sys == water_* && $mode == bonded_cpu ]] && return 0
  # En RF no hay PME: nb_only == bonded_cpu/upd_cpu
  [[ $sys == water_rf_* && $mode == nb_only ]] && return 0
  # Los modos de diagnóstico de PME no tienen sentido sin PME
  [[ $sys == water_rf_* && ( $mode == pmefft_cpu || $mode == sep_pme ) ]] && return 0
  return 1
}

# --------------------------------------------------------------------------- preparar
prepare() {
  load_gmx
  command -v unzip >/dev/null || die "Falta unzip: sudo apt install unzip"
  command -v curl  >/dev/null || die "Falta curl: sudo apt install curl"
  mkdir -p "$INPUTS" "$TPRS"

  log "Cajas de agua (water_GMX50_bare, ~138 MB)"
  if [[ ! -d $INPUTS/water-cut1.0_GMX50_bare ]]; then
    [[ -f $INPUTS/water_GMX50_bare.tar.gz ]] || \
      curl -fL --retry 3 -o "$INPUTS/water_GMX50_bare.tar.gz" "$WATER_URL" || die "Falló la descarga del agua"
    tar -xzf "$INPUTS/water_GMX50_bare.tar.gz" -C "$INPUTS" || die "Falló al descomprimir el agua"
  fi
  for d in "$INPUTS"/water-cut1.0_GMX50_bare/*/; do
    local size; size=$(basename "$d")
    for scheme in pme rf; do
      local out="$TPRS/water_${scheme}_${size}.tpr"
      [[ -f $out ]] && continue
      log "  grompp water_${scheme}_${size}"
      ( cd "$d" && gmx grompp -f "$scheme.mdp" -c conf.gro -p topol.top -o "$out" \
            -po "mdout_$scheme.mdp" -maxwarn 2 ) >"$INPUTS/grompp_${scheme}_${size}.log" 2>&1 \
        || warn "grompp falló para water_${scheme}_${size} (ver $INPUTS/grompp_${scheme}_${size}.log)"
    done
  done

  local want=(benchMEM benchRIB benchSNC benchBNC)
  [[ $PROFILE == full || ${PEP:-0} == 1 ]] && want+=(benchPEP-h)
  for b in "${want[@]}"; do
    [[ -f $TPRS/$b.tpr ]] && continue
    log "Kutzner: $b"
    local f="$INPUTS/$b.download"
    [[ -f $f ]] || curl -fL --retry 3 -o "$f" "${KURL[$b]}" || { warn "No pude descargar $b"; rm -f "$f"; continue; }
    if unzip -o -q "$f" -d "$INPUTS/$b" 2>/dev/null; then
      local t; t=$(find "$INPUTS/$b" -name '*.tpr' | head -n1)
      [[ -n $t ]] && cp "$t" "$TPRS/$b.tpr" || warn "$b: no hay .tpr dentro del zip"
    else
      cp "$f" "$TPRS/$b.tpr"   # por si el enlace da el .tpr directo
    fi
  done

  log "Comprobando que todos los .tpr se puedan leer"
  for t in "$TPRS"/*.tpr; do
    gmx check -s1 "$t" >/dev/null 2>&1 || warn "No se puede leer $(basename "$t")"
  done
  log "Listo: $(ls "$TPRS" | wc -l) archivos .tpr en $TPRS"
}

# --------------------------------------------------------------------------- telemetría
telemetry_loop() {
  local out=$1
  echo "t,power_w,edge_c,junction_c,mem_c,sclk_mhz,mclk_mhz,busy_pct" >"$out"
  [[ -z $HWMON ]] && return 0
  local pfile="$HWMON/power1_average"; [[ -r $pfile ]] || pfile="$HWMON/power1_input"
  while :; do
    local p e j m s mc b
    p=$(cat "$pfile" 2>/dev/null || echo 0)
    e=$(cat "$HWMON/temp1_input" 2>/dev/null || echo 0)
    j=$(cat "$HWMON/temp2_input" 2>/dev/null || echo 0)
    m=$(cat "$HWMON/temp3_input" 2>/dev/null || echo 0)
    s=$(cat "$HWMON/freq1_input" 2>/dev/null || echo 0)
    mc=$(cat "$HWMON/freq2_input" 2>/dev/null || echo 0)
    b=$(cat "$GPUDEV/gpu_busy_percent" 2>/dev/null || echo 0)
    echo "$(date +%s.%N),$((p/1000000)),$((e/1000)),$((j/1000)),$((m/1000)),$((s/1000000)),$((mc/1000000)),$b" >>"$out"
    sleep 0.5
  done
}

# Estadísticas de la 2.ª mitad de la corrida (la que mide -resethway)
tel_stats() {
  awk -F, 'NR>1{n++;P[n]=$2;E[n]=$3;J[n]=$4;M[n]=$5;S[n]=$6;B[n]=$8}
    END{ if(n<2){print ",,,,,";exit}
         s=int(n/2)+1; c=0
         for(i=s;i<=n;i++){c++;p+=P[i];sc+=S[i];b+=B[i];
           if(E[i]>me)me=E[i]; if(J[i]>mj)mj=J[i]; if(M[i]>mm)mm=M[i]}
         printf "%.0f,%d,%d,%d,%.0f,%.0f", p/c,me,mj,mm,sc/c,b/c }' "$1"
}

# --------------------------------------------------------------------------- metadatos
write_meta() {
  local meta="$RESULTS/meta_${GPU_LABEL}_${BUILD_LABEL}.txt"
  [[ -f $meta ]] && return 0
  {
    echo "### Fecha: $(date -Is)"
    echo "### GPU: $GPU_NAME ($GPU_ARCH)  hwmon=$HWMON"
    echo "### Sistema"; lsb_release -ds 2>/dev/null; uname -r
    echo "### CPU"; lscpu | grep -E 'Model name|^CPU\(s\)|Thread|MHz'
    echo "### Governor: $(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null)"
    echo "### Perfil de energía: $(powerprofilesctl get 2>/dev/null)"
    echo "### GPU sysfs"
    for f in power_dpm_force_performance_level pp_dpm_sclk pp_dpm_mclk mem_info_vram_total current_link_speed current_link_width; do
      echo "--- $f"; cat "$GPUDEV/$f" 2>/dev/null
    done
    echo "--- power1_cap (W): $(( $(cat "$HWMON/power1_cap" 2>/dev/null || echo 0) / 1000000 ))"
    echo "### Paquetes ROCm"; dpkg-query -W 'amdrocm*' 2>/dev/null | sort | head -40
    echo "### gmx --version"; gmx --version 2>/dev/null
  } >"$meta" 2>&1
  log "Metadatos guardados en $meta"
}

# --------------------------------------------------------------------------- corrida
CSV_HEADER="timestamp,gpu,arch,build,system,natoms,mode,hwq,ntomp,rep,run_s,status,ns_day,avg_power_w,max_edge_c,max_junction_c,max_mem_c,avg_sclk_mhz,avg_busy_pct,note"

run_one() {
  local sys=$1 mode=$2 hwq=$3 nt=$4 rep=$5
  local key="$GPU_LABEL|$BUILD_LABEL|$sys|$mode|$hwq|$nt|$rep"
  local tag="${GPU_LABEL}_${BUILD_LABEL}_${sys}_${mode}_hwq${hwq}_nt${nt}_r${rep}"
  local wd="$RUNS/$tag" secs flags maxh
  secs=$(run_seconds_for "$sys")
  flags=$(mode_flags "$mode" "$sys")
  maxh=$(awk -v s="$secs" 'BEGIN{printf "%.6f", s/3600}')
  rm -rf "$wd"; mkdir -p "$wd"

  local envc=(env -u GPU_MAX_HW_QUEUES)
  [[ $hwq != default ]] && envc+=(GPU_MAX_HW_QUEUES="$hwq")

  local attempt rc nsday natoms status note="" tstats extra=""
  # sep_pme: 2 rangos thread-MPI (PP + PME) que se reparten los hilos
  local ntmpi=1 ntomp=$nt
  [[ $mode == sep_pme ]] && { ntmpi=2; ntomp=$(( nt / 2 )); }
  # benchPEP-h: el ajuste de PME nunca termina a tiempo; ir directo con -notunepme
  [[ $sys == benchPEP-h ]] && extra="-notunepme"
  for attempt in 1 2; do
    telemetry_loop "$wd/telemetry.csv" & local tpid=$!
    # shellcheck disable=SC2086
    ( cd "$wd" && "${envc[@]}" OMP_NUM_THREADS="$ntomp" gmx mdrun -s "$TPRS/$sys.tpr" \
          -ntmpi "$ntmpi" -ntomp "$ntomp" -pin on $flags $extra \
          -nsteps -1 -maxh "$maxh" -resethway -noconfout -cpt -1 \
          -g md.log -e ener.edr ) >"$wd/stdout.txt" 2>&1
    rc=$?
    kill "$tpid" 2>/dev/null; wait "$tpid" 2>/dev/null
    nsday=$(awk '/^Performance:/{print $2}' "$wd/md.log" 2>/dev/null | tail -n1)
    # Si el ajuste de PME no terminó antes del reset, repetir SIN ajuste de PME
    # (-notunepme) y con más tiempo; queda anotado en la columna 'note'
    if [[ -z $nsday && $attempt == 1 ]] && grep -q 'PME tuning was still active' "$wd/md.log" "$wd/stdout.txt" 2>/dev/null; then
      secs=$(( secs * 3 / 2 )); maxh=$(awk -v s="$secs" 'BEGIN{printf "%.6f", s/3600}')
      extra="-notunepme"
      printf '   (ajuste de PME sin terminar: repitiendo con -notunepme, %s s)\n' "$secs"
      rm -f "$wd"/md.log "$wd"/ener.edr "$wd"/*.cpt
      continue
    fi
    break
  done

  natoms=$(grep -m1 -oP 'There are:\s+\K[0-9]+(?=\s+Atoms)' "$wd/md.log" 2>/dev/null)
  tstats=$(tel_stats "$wd/telemetry.csv")
  if [[ -n $nsday ]]; then
    status=ok
    [[ -n $extra ]] && note="notunepme"
  else
    status=fail
    note=$(grep -h -A4 -m1 'Fatal error\|Inconsistency\|error:' "$wd/md.log" "$wd/stdout.txt" 2>/dev/null \
           | tr '\n,' '  ' | tr -s ' ' | cut -c1-220)
    [[ -z $note ]] && note="rc=$rc sin linea Performance"
    # Si all_gpu falla (p. ej. constraints=all-bonds), no repetir esa combinación
    [[ $mode == all_gpu ]] && echo "$GPU_LABEL|$BUILD_LABEL|$sys|$mode" >>"$UNSUP"
  fi

  gzip -c "$wd/md.log" >"$LOGS/$tag.log.gz" 2>/dev/null
  gzip -c "$wd/telemetry.csv" >"$LOGS/$tag.tel.csv.gz" 2>/dev/null
  [[ $status == fail ]] && cp "$wd/stdout.txt" "$LOGS/$tag.stdout.txt"
  rm -rf "$wd"

  echo "$(date -Is),$GPU_LABEL,$GPU_ARCH,$BUILD_LABEL,$sys,${natoms},$mode,$hwq,$nt,$rep,$secs,$status,${nsday},$tstats,\"$note\"" >>"$CSV"
  [[ $status == ok ]] && echo "$key" >>"$KEYS"
  printf '   %-16s %-10s hwq=%-7s nt=%-2s r%s -> %s %s\n' "$sys" "$mode" "$hwq" "$nt" "$rep" \
         "${nsday:-FALLÓ}" "$( [[ $status == ok ]] && echo ns/día)"
  sleep "$COOLDOWN"
}

rebuild_keys() {
  # Solo cuentan como hechas las corridas exitosas: las fallidas se reintentan
  [[ -f $CSV ]] && awk -F, 'NR>1 && $12=="ok"{print $2"|"$4"|"$5"|"$7"|"$8"|"$9"|"$10}' "$CSV" >"$KEYS" || : >"$KEYS"
}

pending_list() {
  local rep sys mode hwq nt
  for (( rep=1; rep<=REPS_N; rep++ )); do
    for sys in "${SYSTEMS_A[@]}"; do
      [[ -f $TPRS/$sys.tpr ]] || continue
      for mode in "${MODES[@]}"; do
        skip_combo "$sys" "$mode" && continue
        for hwq in "${HWQS[@]}"; do
          for nt in "${NTOMPS[@]}"; do
            grep -qxF "$GPU_LABEL|$BUILD_LABEL|$sys|$mode|$hwq|$nt|$rep" "$KEYS" 2>/dev/null && continue
            echo "$sys $mode $hwq $nt $rep"
          done
        done
      done
    done
  done
}

plan() {
  load_gmx; detect_gpu; set_profile
  mkdir -p "$RESULTS"
  rebuild_keys
  local missing=()
  for s in "${SYSTEMS_A[@]}"; do [[ -f $TPRS/$s.tpr ]] || missing+=("$s"); done
  ((${#missing[@]})) && warn "Faltan .tpr (corre 'prepare'): ${missing[*]}"
  local n tot=0
  n=$(pending_list | wc -l)
  while read -r sys _; do tot=$(( tot + $(run_seconds_for "$sys") + COOLDOWN + 10 )); done < <(pending_list)
  log "GPU: $GPU_NAME ($GPU_ARCH) | build: $BUILD_LABEL | perfil: $PROFILE"
  log "Sistemas: ${#SYSTEMS_A[@]} | modos: ${MODES[*]} | HWQ: ${HWQS[*]} | hilos: ${NTOMPS[*]} | rep: $REPS_N"
  log "Corridas pendientes: $n  |  tiempo estimado: $(( tot/3600 )) h $(( (tot%3600)/60 )) min"
}

run_all() {
  load_gmx; detect_gpu; set_profile
  mkdir -p "$RUNS" "$LOGS" "$RESULTS"
  [[ -f $CSV ]] || echo "$CSV_HEADER" >"$CSV"
  trap 'kill $(jobs -p) 2>/dev/null; echo; warn "Interrumpido. Vuelve a lanzar el mismo comando para continuar."; exit 130' INT TERM

  [[ $(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null) == performance ]] || \
    warn "El governor de CPU no es 'performance'. Recomendado: powerprofilesctl set performance"
  plan
  write_meta

  log "Calentamiento (20 s, no se guarda)"
  if [[ -f $TPRS/water_pme_0048.tpr ]]; then
    local wd="$RUNS/_warmup"; rm -rf "$wd"; mkdir -p "$wd"
    ( cd "$wd" && gmx mdrun -s "$TPRS/water_pme_0048.tpr" -ntmpi 1 -ntomp 8 -pin on -nb gpu \
        -nsteps -1 -maxh 0.0056 -noconfout -cpt -1 ) >/dev/null 2>&1
    rm -rf "$wd"
  fi

  # Lista de pendientes (sin las combinaciones ya marcadas como no soportadas)
  local items=() line
  while read -r line; do
    set -- $line
    grep -qxF "$GPU_LABEL|$BUILD_LABEL|$1|$2" "$UNSUP" 2>/dev/null && continue
    items+=("$line")
  done < <(pending_list)

  # ETA ponderado: tiempo esperado de cada sistema, corregido con lo que realmente tarda
  local total=${#items[@]} i=0 t0=$SECONDS est_left=0 est_done=0 e
  for line in "${items[@]}"; do
    set -- $line; est_left=$(( est_left + $(run_seconds_for "$1") + COOLDOWN + 8 ))
  done
  log "Corridas reales a ejecutar: $total"
  for line in "${items[@]}"; do
    set -- $line
    local sys=$1 mode=$2 hwq=$3 nt=$4 rep=$5
    i=$((i+1))
    if grep -qxF "$GPU_LABEL|$BUILD_LABEL|$sys|$mode" "$UNSUP" 2>/dev/null; then continue; fi
    local el=$(( SECONDS - t0 )) eta=""
    if (( est_done > 0 )); then
      local left=$(( est_left * el / est_done ))
      eta=" | ETA $(( left/3600 )) h $(( (left%3600)/60 )) min"
    fi
    log "[$i/$total]$eta"
    run_one "$sys" "$mode" "$hwq" "$nt" "$rep"
    e=$(( $(run_seconds_for "$sys") + COOLDOWN + 8 ))
    est_done=$(( est_done + e )); est_left=$(( est_left - e ))
  done
  log "Matriz terminada. Resultados en $CSV"
}

summary() {
  python3 "$HERE/summarize.py" "$CSV" "$RESULTS" || die "Falló el resumen"
}

case "${1:-}" in
  prepare) prepare ;;
  plan)    plan ;;
  run)     run_all ;;
  summary) summary ;;
  all)     prepare && run_all && summary ;;
  *) sed -n '2,30p' "$0"; exit 1 ;;
esac
