#!/usr/bin/env bash
# ¿Qué atómicas float disparan el crash? Builds con el parche CAS aplicado SOLO a una parte de GROMACS.
#   cas-nb  : CAS solo en src/gromacs/nbnxm  (no enlazadas: reducción de fuerzas en el kernel NB)
#   cas-pme : CAS solo en src/gromacs/ewald  (PME: spread, gather)
# El resto queda con la atómica nativa (global_atomic_add_f32), igual que el build stock.
# Solo para gfx1201 (compila ~2x más rápido). Fuente: el árbol stock, sin tocarlo.
#
# Uso:
#   bash parcial_9070.sh build     -> crea ~/gromacs-hip-cas-nb y ~/gromacs-hip-cas-pme (~30-60 min en total)
#   bash parcial_9070.sh test      -> corridas del crash + energías paso a paso (~30 min)
#   bash parcial_9070.sh           -> build y luego test
set -uo pipefail
B=$HOME/Documents/gromacs-bench
HERE="$B/cas-patch"
STOCK_SRC="$HOME/Downloads/gromacs-4947-hip-feature-enablement"
MODO=${1:-todo}

GFX=$(/opt/rocm/bin/rocminfo 2>/dev/null | awk '/Name: *gfx1/ {print $2; exit}') || true
[[ $GFX == gfx1201 ]] || { echo "La GPU detectada es '$GFX', no gfx1201 (9070 XT)."; exit 1; }

OUT="$B/parcial_9070_$(date +%Y%m%d_%H%M)"; mkdir -p "$OUT"
log()  { printf '\n\033[1;36m[%s] === %s ===\033[0m\n' "$(date +%H:%M:%S)" "$*" | tee -a "$OUT/resumen.txt"; }
nota() { echo "   $*" | tee -a "$OUT/resumen.txt"; }

# ------------------------------------------------------------------ build
# build_parcial <etiqueta> <subcarpeta de src/gromacs>
build_parcial() {
  local tag=$1 sub=$2
  local DST="$HOME/Downloads/gromacs-4947-cas-$tag" PREFIX="$HOME/gromacs-hip-cas-$tag"
  if [[ -x $PREFIX/bin/gmx ]]; then nota "$PREFIX ya existe; no recompilo."; return 0; fi
  if [[ ! -d $DST ]]; then
    nota "Copiando el árbol stock -> $DST"
    mkdir -p "$DST" && tar -C "$STOCK_SRC" --exclude=./build -cf - . | tar -C "$DST" -xf -
    cp "$HERE/gmx_atomic_hip.h" "$DST/src/gromacs/gpu_utils/gmx_atomic_hip.h"
    ( cd "$DST"
      mapfile -t FILES < <(grep -rl "atomicAdd(" "src/gromacs/$sub" --include="*hip*" | grep -v gmx_atomic_hip.h)
      echo "   Archivos parcheados en $sub: ${#FILES[@]}"
      for f in "${FILES[@]}"; do
        n=$(grep -c '\batomicAdd(' "$f" || true)
        sed -i -e 's/\batomicAdd(/gmxAtomicAdd(/g' \
               -e 's/^\([[:space:]]*#[[:space:]]*define[[:space:]]\+atomicFetchAdd[[:space:]]\+\)atomicAdd[[:space:]]*$/\1gmxAtomicAdd/' "$f"
        grep -q 'gmx_atomic_hip.h' "$f" || awk 'BEGIN{d=0} /^[[:space:]]*#[[:space:]]*include/ && !d {print "#include \"gromacs/gpu_utils/gmx_atomic_hip.h\""; d=1} {print}' "$f" >"$f.tmp" && mv "$f.tmp" "$f"
        printf '      %-66s %3s\n' "$f" "$n"
      done
      echo "   Siguen con atomicAdd nativo (fuera de $sub):"
      grep -rl '\batomicAdd(' src/gromacs --include="*hip*" | grep -v gmx_atomic_hip.h | sed 's/^/      /'
    ) | tee -a "$OUT/resumen.txt"
  fi
  mkdir -p "$DST/build" && cd "$DST/build"
  nota "Compilando $tag (log: $OUT/build_$tag.log)"
  { cmake .. -G Ninja \
      -DGMX_GPU=HIP -DGMX_HIP_TARGET_ARCH="gfx1201" \
      -DGMX_ENABLE_AMD_RDNA_SUPPORT=ON \
      -DCMAKE_HIP_COMPILER=/opt/rocm/bin/amdclang++ \
      -DCMAKE_PREFIX_PATH=/opt/rocm -Dhip_DIR=/opt/rocm/lib/cmake/hip \
      -DGMX_FFT_LIBRARY=fftw3 -DGMX_GPU_FFT_LIBRARY=VkFFT \
      -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$PREFIX" && ninja && ninja install; } >"$OUT/build_$tag.log" 2>&1
  if [[ -x $PREFIX/bin/gmx ]]; then nota "OK: $PREFIX"; else nota "FALLÓ el build de $tag: tail $OUT/build_$tag.log"; tail -n 15 "$OUT/build_$tag.log" | sed 's/^/      /'; fi
}

if [[ $MODO == build || $MODO == todo ]]; then
  [[ -d $STOCK_SRC/src/gromacs ]] || { echo "No encuentro el árbol stock en $STOCK_SRC"; exit 1; }
  log "Build cas-nb (CAS solo en nbnxm)"
  build_parcial nb nbnxm
  log "Build cas-pme (CAS solo en ewald)"
  build_parcial pme ewald
fi

# ------------------------------------------------------------------ test
crash_runs() {  # crash_runs <etiqueta> <N> <GMXRC> ; PME_ARGS cambia los flags de PME
  local tag=$1 n=$2 rc_file=$3
  (
    set +u; source "$rc_file"; set -u
    for i in $(seq "$n"); do
      wd="$OUT/crash_${tag}_r$i"; mkdir -p "$wd"
      ( cd "$wd" && env -u GPU_MAX_HW_QUEUES OMP_NUM_THREADS=8 gmx mdrun -s "$B/tprs/water_pme_0003.tpr" \
          -ntmpi 1 -ntomp 8 -pin on -nb gpu ${PME_ARGS:--pme gpu} -bonded auto -update cpu \
          -nsteps -1 -maxh 0.0125 -resethway -noconfout -cpt -1 -g md.log -e ener.edr ) >"$wd/stdout.txt" 2>&1
      rc=$?
      why=""; grep -q MEMORY_FAULT "$wd/stdout.txt" && why="memory fault"; grep -q "can not be settled" "$wd/stdout.txt" && why="SETTLE"
      ns=$(awk '/^Performance:/{print $2}' "$wd/md.log" 2>/dev/null | tail -n1)
      echo "   $tag r$i: rc=$rc ${ns:+$ns ns/día} $why" | tee -a "$OUT/resumen.txt"
      rm -f "$wd"/gpucore.* "$wd/ener.edr" "$wd"/*.pdb; sleep 2
    done
  )
  echo "   >>> $tag: fallas $(grep -c "^   $tag r.*rc=[1-9]" "$OUT/resumen.txt") de $n" | tee -a "$OUT/resumen.txt"
}

if [[ $MODO == test || $MODO == todo ]]; then
  bash "$B/hw-bench/ventilador.sh" >"$OUT/ventilador.txt" 2>&1
  for tag in nb pme; do
    rc="$HOME/gromacs-hip-cas-$tag/bin/GMXRC"
    [[ -f $rc ]] || { nota "Falta $rc (corre primero: bash $0 build)"; continue; }
    log "cas-$tag con PME en CPU (-pme cpu): stock aquí falla 8 de 8"
    PME_ARGS="-pme cpu" crash_runs "p_${tag}_pmecpu" 8 "$rc"
    log "cas-$tag normal (PME en GPU): stock aquí falla ~1-7 de 8"
    crash_runs "p_${tag}_pmegpu" 8 "$rc"
  done

  log "Energías paso a paso hasta el crash: stock, -pme cpu (¿qué término explota primero?)"
  (
    set +u; source "$HOME/gromacs-hip/bin/GMXRC"; set -u
    W="$B/inputs/water-cut1.0_GMX50_bare/0003"; E="$OUT/energias"; mkdir -p "$E"
    grep -viE '^ *(nstcalcenergy|nstenergy|nstlog) *=' "$W/pme.mdp" >"$E/md.mdp"
    printf 'nstcalcenergy = 1\nnstenergy = 1\nnstlog = 100\n' >>"$E/md.mdp"
    gmx grompp -f "$E/md.mdp" -c "$W/conf.gro" -p "$W/topol.top" -o "$E/e.tpr" -po "$E/mdout.mdp" -maxwarn 2 >"$E/grompp.log" 2>&1 \
      || { echo "   grompp falló (ver $E/grompp.log)" | tee -a "$OUT/resumen.txt"; exit 0; }
    for i in 1 2 3; do
      d="$E/r$i"; mkdir -p "$d"
      ( cd "$d" && env -u GPU_MAX_HW_QUEUES OMP_NUM_THREADS=8 gmx mdrun -s "$E/e.tpr" -ntmpi 1 -ntomp 8 -pin on \
          -nb gpu -pme cpu -bonded auto -update cpu -nsteps 50000 -noconfout -cpt -1 -g md.log -e ener.edr ) >"$d/stdout.txt" 2>&1
      rc=$?
      echo "   intento $i: rc=$rc" | tee -a "$OUT/resumen.txt"
      if [[ $rc -ne 0 && -s $d/ener.edr ]]; then
        printf 'Coulomb-(SR)\nLJ-(SR)\nCoul.-recip.\nPotential\nKinetic-En.\nTemperature\n\n' | \
          gmx energy -f "$d/ener.edr" -o "$d/e.xvg" >"$d/energy.log" 2>&1
        echo "   Últimos 15 pasos guardados (tiempo, Coul-SR, LJ-SR, Coul-recip, Potencial, Cinética, T):" | tee -a "$OUT/resumen.txt"
        grep -v '^[@#]' "$d/e.xvg" | tail -n 15 | awk '{printf "      %10.3f %14.2f %12.2f %12.2f %14.2f %12.2f %9.1f\n",$1,$2,$3,$4,$5,$6,$7}' | tee -a "$OUT/resumen.txt"
        grep -E "Step|Warning|LINCS|SETTLE|settled" "$d/stdout.txt" | tail -5 | sed 's/^/      /' | tee -a "$OUT/resumen.txt"
        break
      fi
    done
  )
  log "Listo. Resumen en $OUT/resumen.txt"
fi
