#!/usr/bin/env bash
# ¿El consumidor (copia a la CPU u otro kernel) ve sumas atómicas incompletas cuando son lo último del kernel? (~5 min)
# Uso: bash ~/Documents/gromacs-bench/endk_9070.sh
set -uo pipefail
B=$HOME/Documents/gromacs-bench; AR="$B/atomic-race"
OUT="$B/endk_9070_$(date +%Y%m%d_%H%M)"; mkdir -p "$OUT"
log()  { printf '\n\033[1;36m[%s] === %s ===\033[0m\n' "$(date +%H:%M:%S)" "$*" | tee -a "$OUT/resumen.txt"; }
nota() { echo "   $*" | tee -a "$OUT/resumen.txt"; }
GFX=$(/opt/rocm/bin/rocminfo 2>/dev/null | awk '/Name: *gfx1/ {print $2; exit}') || true
[[ $GFX == gfx1201 ]] || { echo "La GPU detectada es '$GFX', no gfx1201."; exit 1; }
bash "$B/hw-bench/ventilador.sh" >"$OUT/ventilador.txt" 2>&1

log "1) Compilar endk_repro y revisar el final del productor"
/opt/rocm/bin/hipcc -O3 --offload-arch=gfx1201 "$AR/endk_repro.hip" -o "$AR/endk_repro" >"$OUT/build.log" 2>&1 \
  || { nota "No compiló:"; tail -n 25 "$OUT/build.log" | sed 's/^/      /' | tee -a "$OUT/resumen.txt"; exit 1; }
/opt/rocm/bin/hipcc -O3 --offload-arch=gfx1201 --cuda-device-only -S "$AR/endk_repro.hip" -o "$OUT/endk.s" >>"$OUT/build.log" 2>&1
nota "Final del productor modo 0 (las 3 atómicas y luego s_endpgm, sin espera):"
awk '/^_Z.*producerILi0E/ {f=1} f && /global_atomic_add_f32|s_endpgm|s_wait/ {print "      "$0} f && /s_endpgm/ {exit}' "$OUT/endk.s" | tail -n 6 | tee -a "$OUT/resumen.txt"

run() {  # run <etiqueta> "<VAR=valor>" <args>
  local tag=$1 envs=$2; shift 2
  for rep in 1 2; do
    line=$(env -u GPU_MAX_HW_QUEUES $envs "$AR/endk_repro" "$@" 2>&1 | tail -n1)
    echo "$tag r$rep | $line" >>"$OUT/endk.txt"
    echo "$line" | awk -v t="$tag r$rep" '{b=c=m="?"; for(i=1;i<=NF;i++){if($i~/^bad_steps=/)b=$i; if($i~/^bad_cells=/)c=$i; if($i~/^diff_min=/)m=$i}
                                          if(b=="?"){print "   " t " | " $0; next}
                                          printf "   %-40s %-18s %-20s %s\n", t, b, c, m}' | tee -a "$OUT/resumen.txt"
  done
}
log "2) Corridas (5000 pasos c/u; bad_steps=0 = el consumidor siempre vio todas las sumas)"
run "A copia mismo stream, sin espera"      "" 0 A 5000 1 4
run "B copia otro stream, sin espera"       "" 0 B 5000 1 4
run "C kernel otro stream, sin espera"      "" 0 C 5000 1 4
run "A sin espera, 8 productores"           "" 0 A 5000 1 8
run "A sin espera, sin carga"               "" 0 A 5000 0 1
run "A sin espera, HWQ=1"                   "GPU_MAX_HW_QUEUES=1" 0 A 5000 1 4
run "A sin espera, SERIALIZE_KERNEL"        "AMD_SERIALIZE_KERNEL=3" 0 A 2000 1 4
run "A CON espera (workaround)"             "" 1 A 5000 1 4
run "B CON espera"                          "" 1 B 5000 1 4
nota "(diff_min < 0 = faltaban sumas cuando el consumidor leyó)"
log "Listo. Resumen en $OUT/resumen.txt"
