#!/usr/bin/env bash
# Reproductor mínimo, sin GROMACS (~5 min, 9070 XT).   Uso: bash ~/Documents/gromacs-bench/repro_9070.sh
#   Modos 0-3: reescritura del registro de datos (ya probado: 0 fallas)
#   Modos 4-7: 3 atómicas bajo máscara de lanes y s_or_b32 exec_lo inmediato (secuencia de la fuerza i en GROMACS)
set -uo pipefail
B=$HOME/Documents/gromacs-bench; AR="$B/atomic-race"
OUT="$B/repro_9070_$(date +%Y%m%d_%H%M)"; mkdir -p "$OUT"
log()  { printf '\n\033[1;36m[%s] === %s ===\033[0m\n' "$(date +%H:%M:%S)" "$*" | tee -a "$OUT/resumen.txt"; }
nota() { echo "   $*" | tee -a "$OUT/resumen.txt"; }
GFX=$(/opt/rocm/bin/rocminfo 2>/dev/null | awk '/Name: *gfx1/ {print $2; exit}') || true
[[ $GFX == gfx1201 ]] || { echo "La GPU detectada es '$GFX', no gfx1201."; exit 1; }
bash "$B/hw-bench/ventilador.sh" >"$OUT/ventilador.txt" 2>&1

log "1) Compilar war_repro (gfx1201) y revisar su ensamblador"
/opt/rocm/bin/hipcc -O3 --offload-arch=gfx1201 "$AR/war_repro.hip" -o "$AR/war_repro" >"$OUT/build.log" 2>&1 \
  || { nota "No compiló:"; tail -n 25 "$OUT/build.log" | sed 's/^/      /' | tee -a "$OUT/resumen.txt"; exit 1; }
/opt/rocm/bin/hipcc -O3 --offload-arch=gfx1201 --cuda-device-only -S "$AR/war_repro.hip" -o "$OUT/war_repro.s" >>"$OUT/build.log" 2>&1
if [[ -f $OUT/war_repro.s ]]; then
  nota "Secuencia del modo 4 (3 atómicas y enseguida s_or_b32 exec_lo, sin espera):"
  grep -m1 -A9 'v_cmp_ne_u32_e64' "$OUT/war_repro.s" | sed 's/^/      /' | tee -a "$OUT/resumen.txt"
fi

run() {  # run <etiqueta> <reps> "<VAR=valor ...>" <args>
  local tag=$1 reps=$2 envs=$3; shift 3
  for rep in $(seq "$reps"); do
    line=$(env -u GPU_MAX_HW_QUEUES $envs "$AR/war_repro" "$@" 2>&1 | tail -n1)
    echo "$tag r$rep | $line" >>"$OUT/war_repro.txt"
    echo "$line" | awk -v t="$tag r$rep" '{b=e=l=s="?"; for(i=1;i<=NF;i++){if($i~/^bad_cells=/)b=$i; if($i~/^lanes_inactivos_est=/)l=$i; if($i=="ms")s=$(i-1)" ms"}
                                          if(b=="?") {print "   " t " | " $0; next}
                                          printf "   %-44s %-16s %-30s (%s)\n", t, b, l, s}' | tee -a "$OUT/resumen.txt"
  done
}
log "2) Modos 0-3 otra vez (control, 1 corrida c/u)"
run "0 reescritura LDS, carga"           1 "" 0 4 200 3 1
run "3 reescritura VALU, carga"          1 "" 3 4 200 3 1
log "3) Modos 4-7: máscara de lanes + s_or_b32 exec_lo (1 de cada 4 lanes activo)"
run "4 SIN espera (fuerza i), carga"     3 "" 4 4 200 3 1
run "4 SIN espera, sin carga"            3 "" 4 4 200 3 0
run "4 SIN espera, 1 stream sin carga"   3 "" 4 1 200 3 0
run "4 SIN espera, 1 de 2 lanes, carga"  3 "" 4 4 200 1 1
run "4 SIN espera, 8 streams, carga"     3 "" 4 8 200 3 1
run "4 SIN espera, HWQ=1, carga"         3 "GPU_MAX_HW_QUEUES=1" 4 4 200 3 1
run "4 SIN espera, SERIALIZE_KERNEL"     3 "AMD_SERIALIZE_KERNEL=3" 4 4 100 3 1
run "5 s_wait_alu sa_sdst (fuerza j)"    3 "" 5 4 200 3 1
run "6 s_wait_storecnt (workaround)"     3 "" 6 4 200 3 1
run "7 secuencia completa (4 + LDS)"     3 "" 7 4 200 3 1
run "8 esperas antes y después (control)" 3 "" 8 4 200 3 1
nota "(lanes_inactivos_est > 0 = lanes apagados que igual sumaron: la atómica usó la máscara ya ampliada)"
log "Listo. Resumen en $OUT/resumen.txt"
