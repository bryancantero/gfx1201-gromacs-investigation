#!/usr/bin/env bash
# (1) ¿Calcular energías en cada paso de verdad evita el crash? Control con el mismo grompp.     (~14 min)
# (2) Código de máquina (gfx1201) de los kernels NB: build stock vs cas-nbi, para comparar las 3
#     sumas atómicas de fuerza i (reduceForceIAtomics) y lo que las rodea.                       (~5-10 min)
# Uso: bash ~/Documents/gromacs-bench/isa_control_9070.sh      (o solo una parte: ... 2)
set -uo pipefail
B=$HOME/Documents/gromacs-bench
PASOS=${*:-1 2}
quiero() { [[ " $PASOS " == *" $1 "* ]]; }
OUT="$B/isa_control_9070_$(date +%Y%m%d_%H%M)"; mkdir -p "$OUT"
log()  { printf '\n\033[1;36m[%s] === %s ===\033[0m\n' "$(date +%H:%M:%S)" "$*" | tee -a "$OUT/resumen.txt"; }
nota() { echo "   $*" | tee -a "$OUT/resumen.txt"; }

# ------------------------------------------------------------------ 1) energías cada N pasos
if quiero 1; then
  GFX=$(/opt/rocm/bin/rocminfo 2>/dev/null | awk '/Name: *gfx1/ {print $2; exit}') || true
  [[ $GFX == gfx1201 ]] || { echo "La GPU detectada es '$GFX', no gfx1201."; exit 1; }
  bash "$B/hw-bench/ventilador.sh" >"$OUT/ventilador.txt" 2>&1
  log "1) Stock, -pme cpu, update cpu: mismo grompp, cambiando solo nstcalcenergy (6 corridas c/u)"
  (
    set +u; source "$HOME/gromacs-hip/bin/GMXRC"; set -u
    W="$B/inputs/water-cut1.0_GMX50_bare/0003"; E="$OUT/tprs"; mkdir -p "$E"
    orig=$(grep -iE '^[[:space:]]*nst[-_]?calc[-_]?energy' "$W/pme.mdp" | head -1)
    nota "pme.mdp original: ${orig:-sin nstcalcenergy (default 100)}"
    for n in orig 100 10 1; do
      if [[ $n == orig ]]; then cp "$W/pme.mdp" "$E/md_$n.mdp"
      else grep -viE '^[[:space:]]*(nst[-_]?calc[-_]?energy|nst[-_]?energy)[[:space:]]*=' "$W/pme.mdp" >"$E/md_$n.mdp"
           printf 'nstcalcenergy = %s\nnstenergy = %s\n' "$n" "$n" >>"$E/md_$n.mdp"; fi
      gmx grompp -f "$E/md_$n.mdp" -c "$W/conf.gro" -p "$W/topol.top" -o "$E/e_$n.tpr" -po "$E/mdout_$n.mdp" -maxwarn 2 \
        >"$E/grompp_$n.log" 2>&1 || { nota "grompp $n falló"; continue; }
      fails=0
      for i in 1 2 3 4 5 6; do
        wd="$OUT/run_nce${n}_r$i"; mkdir -p "$wd"
        ( cd "$wd" && env -u GPU_MAX_HW_QUEUES OMP_NUM_THREADS=8 gmx mdrun -s "$E/e_$n.tpr" -ntmpi 1 -ntomp 8 -pin on \
            -nb gpu -pme cpu -bonded auto -update cpu -nsteps -1 -maxh 0.0125 -resethway -noconfout -cpt -1 \
            -g md.log -e ener.edr ) >"$wd/stdout.txt" 2>&1
        rc=$?; [[ $rc -ne 0 ]] && fails=$((fails+1))
        ns=$(awk '/^Performance:/{print $2}' "$wd/md.log" 2>/dev/null | tail -n1)
        why=""; grep -q "can not be settled" "$wd/stdout.txt" && why="SETTLE"
        echo "   nstcalcenergy=$n r$i: rc=$rc ${ns:+$ns ns/día} $why" | tee -a "$OUT/resumen.txt"
        rm -f "$wd/ener.edr" "$wd"/gpucore.* "$wd"/*.pdb; sleep 2
      done
      echo "   >>> nstcalcenergy=$n: fallas $fails de 6" | tee -a "$OUT/resumen.txt"
    done
  )
fi

# ------------------------------------------------------------------ 2) ISA de los kernels NB
if quiero 2; then
  log "2) Código de máquina gfx1201 de los kernels NB (stock vs cas-nbi)"
  command -v ninja >/dev/null || { nota "ninja no encontrado"; exit 0; }
  for tag in stock nbi; do
    if [[ $tag == stock ]]; then BD="$HOME/Downloads/gromacs-4947-hip-feature-enablement/build"
    else BD="$HOME/Downloads/gromacs-4947-cas-nbi/build"; fi
    [[ -f $BD/build.ninja ]] || { nota "$tag: no encuentro $BD/build.ninja; salto"; continue; }
    D="$OUT/isa/$tag"; mkdir -p "$D"
    mapfile -t OBJS < <(cd "$BD" && ninja -t targets all 2>/dev/null | grep -oE '^[^:]*nbnxm_hip_kernel[^:]*\.o' | sort -u)
    nota "$tag: ${#OBJS[@]} objetos NB en $BD"
    for o in "${OBJS[@]}"; do
      name=$(basename "$o" .o)
      cmd=$(cd "$BD" && ninja -t commands "$o" 2>/dev/null | tail -n1)
      [[ -n $cmd ]] || continue
      # Solo device, solo gfx1201, ensamblador en vez de objeto
      cmd=$(echo "$cmd" | sed -E 's/ --offload-arch=[^ ]+//g; s/ -c / /; s/ -o [^ ]+/ -o '"${D//\//\\/}"'\/'"$name"'.s/; s/ -MD -MT [^ ]+ -MF [^ ]+//')
      cmd="$cmd --offload-arch=gfx1201 --cuda-device-only -S"
      ( cd "$BD" && eval "$cmd" ) >"$D/$name.log" 2>&1 || echo "      falló $name (ver isa/$tag/$name.log)" | tee -a "$OUT/resumen.txt"
    done
    for s in "$D"/*.s; do
      [[ -f $s ]] || continue
      printf '      %-60s add_f32=%-4s cmpswap=%-4s bpermute=%-4s\n' "$(basename "$s")" \
        "$(grep -c 'global_atomic_add_f32' "$s")" "$(grep -c 'global_atomic_cmpswap' "$s")" "$(grep -c 'ds_bpermute' "$s")"
    done | tee -a "$OUT/resumen.txt"
  done
  nota "Archivos .s en $OUT/isa/ (los reviso yo)"
fi
log "Listo. Resumen en $OUT/resumen.txt"
