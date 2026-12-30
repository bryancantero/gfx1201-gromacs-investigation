#!/usr/bin/env bash
# Prueba de firmware nuevo SOLO para la GPU gfx1201 (archivos amdgpu/gc_12_0_1_*):
#   bash fw_gfx12.sh ver        -> descarga linux-firmware upstream y compara versiones (no instala nada)
#   bash fw_gfx12.sh instalar   -> respalda los actuales, instala los nuevos, regenera el initramfs
#   bash fw_gfx12.sh revertir   -> restaura el respaldo y regenera el initramfs
# Después de instalar o revertir: reiniciar y verificar con  amdgpu_top -d | grep -A14 "Firmware info"
# Si tras instalar no hay imagen: en GRUB elegir "Advanced options" -> modo recovery -> root,
#   y correr:  FW_HOME=/home/<usuario> bash /home/<usuario>/Documents/gromacs-bench/fw_gfx12.sh revertir
set -uo pipefail
FW=/lib/firmware/amdgpu
FW_HOME=${FW_HOME:-$HOME}              # en modo recovery (root) hay que indicarlo a mano
SRC=$FW_HOME/Downloads/linux-firmware-upstream
BAK=$FW_HOME/fw-backup-gc_12_0_1
log() { printf '\033[1;36m[%s]\033[0m %s\n' "$(date +%H:%M:%S)" "$*"; }

# versión de microcódigo: cabecera común de amdgpu, campo ucode_version (offset 16, 32 bits LE)
ver() { python3 - "$1" <<'EOF'
import struct, sys, subprocess
p = sys.argv[1]
data = subprocess.run(["zstd", "-dc", p], capture_output=True).stdout if p.endswith(".zst") else open(p, "rb").read()
if len(data) < 24: print("?"); sys.exit()
size, hsize, hmaj, hmin, ipmaj, ipmin, ucode = struct.unpack_from("<IIHHHHI", data, 0)
print(f"0x{ucode:08x} (header v{hmaj}.{hmin}, {size} B)")
EOF
}

case ${1:-ver} in
ver)
  if [[ -d $SRC/.git ]]; then git -C "$SRC" pull -q; else
    log "Descargando linux-firmware (solo amdgpu/, ~1-2 min)"
    git clone -q --depth 50 --filter=blob:none --sparse https://gitlab.com/kernel-firmware/linux-firmware.git "$SRC" || exit 1
    git -C "$SRC" sparse-checkout set amdgpu
  fi
  log "Últimos cambios de gc 12.0.1 en upstream:"
  git -C "$SRC" log -5 --format='  %ad  %s' --date=short -- amdgpu/gc_12_0_1_mes.bin amdgpu/gc_12_0_1_uni_mes.bin amdgpu/gc_12_0_1_mec.bin
  printf '\n%-28s %-34s %-34s\n' "archivo" "instalado" "upstream"
  for f in "$SRC"/amdgpu/gc_12_0_1_*.bin; do
    b=$(basename "$f"); cur=$FW/$b.zst
    [[ -e $cur ]] && c=$(ver "$cur") || c="(no existe)"
    printf '%-28s %-34s %-34s\n' "$b" "$c" "$(ver "$f")"
  done
  echo; echo "Si upstream tiene versiones más altas (sobre todo uni_mes / mes / mec), corre: bash $0 instalar"
  ;;
instalar)
  [[ -d $SRC/amdgpu ]] || { echo "Primero: bash $0 ver"; exit 1; }
  sudo -v || exit 1
  if [[ ! -d $BAK ]]; then
    mkdir -p "$BAK"; cp -a "$FW"/gc_12_0_1_* "$BAK"/; log "Respaldo en $BAK ($(ls "$BAK" | wc -l) archivos, enlaces incluidos)"
  else log "Ya existe un respaldo en $BAK (no lo sobrescribo)"; fi
  for f in "$SRC"/amdgpu/gc_12_0_1_*.bin; do
    b=$(basename "$f")
    zstd -q -19 -f "$f" -o "/tmp/$b.zst" || exit 1
    sudo rm -f "$FW/$b.zst"                     # si era un enlace a gc_12_0_0_*, se reemplaza por un archivo propio
    sudo install -m 644 "/tmp/$b.zst" "$FW/$b.zst"
    echo "  instalado $b -> $(ver "$FW/$b.zst")"
  done
  log "Regenerando initramfs (puede tardar 1-2 min)"
  sudo update-initramfs -u -k all
  log "Listo. Reinicia, corre 'bash hw-bench/ventilador.sh' y verifica: amdgpu_top -d | grep -A14 'Firmware info'"
  ;;
revertir)
  [[ -d $BAK ]] || { echo "No hay respaldo en $BAK"; exit 1; }
  sudo rm -f "$FW"/gc_12_0_1_*
  sudo cp -a "$BAK"/gc_12_0_1_* "$FW"/
  log "Restaurado el firmware original"
  sudo update-initramfs -u -k all
  log "Reinicia para volver al firmware original"
  ;;
*) sed -n '2,8p' "$0" ;;
esac
