#!/usr/bin/env bash
# Dentro de las no enlazadas, ¿qué atómica float dispara el crash? (~25 min, 9070 XT)
#   1) ISA: qué instrucciones atómicas emite el compilador en los kernels NB del build stock     (~1 min)
#   2) Builds solo gfx1201 (~5 min c/u):
#        cas-nbi    : CAS SOLO en las 3 sumas de fuerza i (reduceForceIAtomics, utils.h:489-491)
#        cas-nbrest : CAS en todo nbnxm MENOS esas 3 (shift forces, energías, kernel SumUp, prune)
#   3) Crash con -pme cpu (stock: 8/8, cas-nb: 0/8), 8 corridas por build                       (~12 min)
#   4) Energías paso a paso hasta el crash (stock, -pme cpu)                                      (~2 min)
# Uso: bash ~/Documents/gromacs-bench/nb_detalle_9070.sh     (o con pasos: ... 1 4)
set -uo pipefail
B=$HOME/Documents/gromacs-bench
STOCK_SRC="$HOME/Downloads/gromacs-4947-hip-feature-enablement"
PASOS=${*:-1 2 3 4}
quiero() { [[ " $PASOS " == *" $1 "* ]]; }
OUT="$B/nb_detalle_9070_$(date +%Y%m%d_%H%M)"; mkdir -p "$OUT"
log()  { printf '\n\033[1;36m[%s] === %s ===\033[0m\n' "$(date +%H:%M:%S)" "$*" | tee -a "$OUT/resumen.txt"; }
nota() { echo "   $*" | tee -a "$OUT/resumen.txt"; }
GFX=$(/opt/rocm/bin/rocminfo 2>/dev/null | awk '/Name: *gfx1/ {print $2; exit}') || true
[[ $GFX == gfx1201 ]] || { echo "La GPU detectada es '$GFX', no gfx1201 (9070 XT)."; exit 1; }
UTILS=src/gromacs/nbnxm/hip/nbnxm_hip_kernel_utils.h
INC='#include "gromacs/gpu_utils/gmx_atomic_hip.h"'

# ------------------------------------------------------------------ 1) ISA
if quiero 1; then
  log "1) Instrucciones atómicas en los kernels NB (build stock, gfx1201)"
  OBJDUMP=$(ls /opt/rocm/llvm/bin/llvm-objdump /opt/rocm/lib/llvm/bin/llvm-objdump /opt/rocm/core-*/lib/llvm/bin/llvm-objdump 2>/dev/null | head -1)
  BUNDLER=$(ls /opt/rocm/llvm/bin/clang-offload-bundler /opt/rocm/lib/llvm/bin/clang-offload-bundler /opt/rocm/core-*/lib/llvm/bin/clang-offload-bundler 2>/dev/null | head -1)
  SO=$(readlink -f "$HOME/gromacs-hip/lib/libgromacs.so" 2>/dev/null)
  ISA="$OUT/isa"; mkdir -p "$ISA"
  if [[ -n $OBJDUMP && -f $SO ]]; then
    ROCOBJ=$(command -v roc-obj || ls /opt/rocm/bin/roc-obj /opt/rocm/core-*/bin/roc-obj 2>/dev/null | head -1)
    [[ -n $ROCOBJ ]] && ( cd "$ISA" && "$ROCOBJ" -o "$ISA" "$SO" ) >"$ISA/roc-obj.log" 2>&1 || nota "roc-obj no disponible"
    [[ -n $ROCOBJ ]] || true
    mapfile -t COS < <(find "$ISA" -type f -name '*gfx1201*' ! -name '*.s' ! -name '*.log' 2>/dev/null | sort)
    nota "code objects gfx1201 extraídos: ${#COS[@]}"
    for co in "${COS[@]}"; do "$OBJDUMP" -d --mcpu=gfx1201 "$co" 2>/dev/null; done >"$ISA/gfx1201.s"
    # Por kernel NB: cuántas atómicas de cada tipo y con qué modificadores
    awk '/^[0-9a-f]+ <.*>:$/ {fn=$2; next}
         fn ~ /nbnxm|Nbnxm|SumUp/ && /global_atomic|buffer_atomic|flat_atomic/ {
           op=$1; mods=""; for(i=2;i<=NF;i++) if($i ~ /^(th|scope|nv|sc[01]|glc|slc|dlc)/) mods=mods" "$i
           k=substr(fn,1,90)" | "op mods; c[k]++ }
         END { for(k in c) printf "%5d  %s\n", c[k], k }' "$ISA/gfx1201.s" | sort -k2 >"$ISA/atomicas_nb.txt"
    nota "Resumen por kernel -> isa/atomicas_nb.txt ($(wc -l <"$ISA/atomicas_nb.txt") líneas). Tipos distintos:"
    awk -F'|' '{print $2}' "$ISA/atomicas_nb.txt" | sort | uniq -c | sort -rn | head -12 | sed 's/^/      /' | tee -a "$OUT/resumen.txt"
  else
    nota "No encontré llvm-objdump o libgromacs.so; salto."
  fi
fi

# ------------------------------------------------------------------ 2) builds
build_tree() {  # build_tree <etiqueta>   (el árbol ya preparado en ~/Downloads/gromacs-4947-cas-<etiqueta>)
  local tag=$1 DST="$HOME/Downloads/gromacs-4947-cas-$1" PREFIX="$HOME/gromacs-hip-cas-$1"
  mkdir -p "$DST/build" && cd "$DST/build"
  { cmake .. -G Ninja -DGMX_GPU=HIP -DGMX_HIP_TARGET_ARCH="gfx1201" -DGMX_ENABLE_AMD_RDNA_SUPPORT=ON \
      -DCMAKE_HIP_COMPILER=/opt/rocm/bin/amdclang++ -DCMAKE_PREFIX_PATH=/opt/rocm -Dhip_DIR=/opt/rocm/lib/cmake/hip \
      -DGMX_FFT_LIBRARY=fftw3 -DGMX_GPU_FFT_LIBRARY=VkFFT -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$PREFIX" \
      && ninja && ninja install; } >"$OUT/build_$tag.log" 2>&1
  if [[ -x $PREFIX/bin/gmx ]]; then nota "OK: $PREFIX"; else nota "FALLÓ $tag:"; tail -n 15 "$OUT/build_$tag.log" | sed 's/^/      /' | tee -a "$OUT/resumen.txt"; fi
}
copy_stock() {  # copy_stock <etiqueta>
  local DST="$HOME/Downloads/gromacs-4947-cas-$1"
  mkdir -p "$DST" && tar -C "$STOCK_SRC" --exclude=./build -cf - . | tar -C "$DST" -xf -
  cp "$B/cas-patch/gmx_atomic_hip.h" "$DST/src/gromacs/gpu_utils/gmx_atomic_hip.h"
}
add_include() {
  grep -q gmx_atomic_hip.h "$1" && return 0
  awk -v inc="$INC" 'BEGIN{d=0} /^[[:space:]]*#[[:space:]]*include/ && !d {print inc; d=1} {print}' "$1" >"$1.tmp" && mv "$1.tmp" "$1"
}

if quiero 2; then
  log "2a) Build cas-nbi (CAS solo en las sumas de fuerza i)"
  if [[ -x $HOME/gromacs-hip-cas-nbi/bin/gmx ]]; then nota "ya existe"; else
    [[ -d $HOME/Downloads/gromacs-4947-cas-nbi ]] || {
      copy_stock nbi; cd "$HOME/Downloads/gromacs-4947-cas-nbi"
      sed -i 's/atomicAdd(&(result\[aidx\]\./gmxAtomicAdd(\&(result[aidx]./' "$UTILS"; add_include "$UTILS"
      nota "Líneas cambiadas:"; grep -n 'gmxAtomicAdd' "$UTILS" | sed 's/^/      /' | tee -a "$OUT/resumen.txt"; }
    build_tree nbi
  fi
  log "2b) Build cas-nbrest (CAS en todo nbnxm menos las sumas de fuerza i)"
  if [[ -x $HOME/gromacs-hip-cas-nbrest/bin/gmx ]]; then nota "ya existe"; else
    [[ -d $HOME/Downloads/gromacs-4947-cas-nbrest ]] || {
      copy_stock nbrest; cd "$HOME/Downloads/gromacs-4947-cas-nbrest"
      mapfile -t FILES < <(grep -rl "atomicAdd(" src/gromacs/nbnxm --include="*hip*")
      for f in "${FILES[@]}"; do sed -i 's/\batomicAdd(/gmxAtomicAdd(/g' "$f"; add_include "$f"; done
      sed -i 's/gmxAtomicAdd(&(result\[aidx\]\./atomicAdd(\&(result[aidx]./' "$UTILS"
      nota "Sumas de fuerza i que quedan nativas:"; grep -n 'atomicAdd(&(result\[aidx\]' "$UTILS" | grep -v gmx | sed 's/^/      /' | tee -a "$OUT/resumen.txt"; }
    build_tree nbrest
  fi
fi

# ------------------------------------------------------------------ 3) crash
crash_runs() {  # crash_runs <etiqueta> <N> <GMXRC>
  local tag=$1 n=$2 rc_file=$3
  (
    set +u; source "$rc_file"; set -u
    for i in $(seq "$n"); do
      wd="$OUT/crash_${tag}_r$i"; mkdir -p "$wd"
      ( cd "$wd" && env -u GPU_MAX_HW_QUEUES OMP_NUM_THREADS=8 gmx mdrun -s "$B/tprs/water_pme_0003.tpr" \
          -ntmpi 1 -ntomp 8 -pin on -nb gpu -pme cpu -bonded auto -update cpu \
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
if quiero 3; then
  bash "$B/hw-bench/ventilador.sh" >"$OUT/ventilador.txt" 2>&1
  for tag in nbi nbrest; do
    rc="$HOME/gromacs-hip-cas-$tag/bin/GMXRC"
    [[ -f $rc ]] || { nota "Falta $rc"; continue; }
    log "3) cas-$tag con -pme cpu"
    crash_runs "d_$tag" 8 "$rc"
  done
fi

# ------------------------------------------------------------------ 4) energías
if quiero 4; then
  log "4) Energías paso a paso hasta el crash: stock, -pme cpu"
  (
    set +u; source "$HOME/gromacs-hip/bin/GMXRC"; set -u
    W="$B/inputs/water-cut1.0_GMX50_bare/0003"; E="$OUT/energias"; mkdir -p "$E"
    # quita cualquier línea de esos parámetros (con guiones o guiones bajos, espacios o tabs)
    grep -viE '^[[:space:]]*(nst[-_]?calc[-_]?energy|nst[-_]?energy|nst[-_]?log)[[:space:]]*=' "$W/pme.mdp" >"$E/md.mdp"
    printf 'nstcalcenergy = 1\nnstenergy = 1\nnstlog = 100\n' >>"$E/md.mdp"
    gmx grompp -f "$E/md.mdp" -c "$W/conf.gro" -p "$W/topol.top" -o "$E/e.tpr" -po "$E/mdout.mdp" -maxwarn 2 >"$E/grompp.log" 2>&1 \
      || { echo "   grompp falló:" | tee -a "$OUT/resumen.txt"; grep -A2 ERROR "$E/grompp.log" | sed 's/^/      /' | tee -a "$OUT/resumen.txt"; exit 0; }
    for i in 1 2 3 4; do
      d="$E/r$i"; mkdir -p "$d"
      ( cd "$d" && env -u GPU_MAX_HW_QUEUES OMP_NUM_THREADS=8 gmx mdrun -s "$E/e.tpr" -ntmpi 1 -ntomp 8 -pin on \
          -nb gpu -pme cpu -bonded auto -update cpu -nsteps 50000 -noconfout -cpt -1 -g md.log -e ener.edr ) >"$d/stdout.txt" 2>&1
      rc=$?
      echo "   intento $i: rc=$rc" | tee -a "$OUT/resumen.txt"
      if [[ $rc -ne 0 && -s $d/ener.edr ]]; then
        printf 'Coulomb-(SR)\nLJ-(SR)\nCoul.-recip.\nPotential\nKinetic-En.\nTemperature\n\n' | \
          gmx energy -f "$d/ener.edr" -o "$d/e.xvg" >"$d/energy.log" 2>&1
        echo "   Últimos 15 pasos (t ps, Coul-SR, LJ-SR, Coul-recip, Potencial, Cinética, T):" | tee -a "$OUT/resumen.txt"
        grep -v '^[@#]' "$d/e.xvg" | tail -n 15 | awk '{printf "      %9.3f %13.1f %11.1f %11.1f %13.1f %11.1f %9.1f\n",$1,$2,$3,$4,$5,$6,$7}' | tee -a "$OUT/resumen.txt"
        echo "   Pasos guardados: $(grep -vc '^[@#]' "$d/e.xvg")" | tee -a "$OUT/resumen.txt"
        break
      fi
    done
  )
fi
log "Listo. Resumen en $OUT/resumen.txt"
