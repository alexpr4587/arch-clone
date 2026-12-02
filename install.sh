#!/usr/bin/env bash
#
# install.sh - Clona esta configuración de Arch a un disco nuevo (UEFI).
#
# USO (desde el ISO live de Arch, como root):
#   ./install.sh [RUTA_A_ARCH-CLONE]
#
# Por defecto usa el directorio donde vive este script (el repo clonado).
# El repo debe ser accesible desde el live ISO (USB montado, etc.).
#
set -euo pipefail

# ---------------------------------------------------------------------------
# Configuración / defaults
# ---------------------------------------------------------------------------
CLONE_DIR="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}"
HOSTNAME_DEFAULT="archdesktop"
TZ="America/Argentina/Buenos_Aires"
KEYMAP="la-latin1"
XKB_LAYOUT="latam"
EFI_SIZE="512M"

log()  { printf '\n\033[1;32m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m[AVISO] %s\033[0m\n' "$*"; }
die()  { printf '\033[1;31m[ERROR] %s\033[0m\n' "$*" >&2; exit 1; }

trap 'die "Interrumpido. Revisa /mnt y desmonta antes de reintentar."' INT TERM

# ---------------------------------------------------------------------------
# Comprobaciones previas
# ---------------------------------------------------------------------------
[[ $EUID -eq 0 ]] || die "Hay que ejecutar esto como root."
[[ -d "$CLONE_DIR" ]] || die "No existe CLONE_DIR: $CLONE_DIR"
[[ -f "$CLONE_DIR/pkglist-official.txt" ]] || die "Falta pkglist-official.txt en $CLONE_DIR"
[[ -f "$CLONE_DIR/pkglist-aur.txt" ]] || die "Falta pkglist-aur.txt en $CLONE_DIR"

if mountpoint -q /mnt; then
  die "/mnt ya está montado. Desmonta (umount -R /mnt) antes de continuar."
fi

command -v lsblk >/dev/null || die "Falta lsblk (util-linux)."
command -v sgdisk >/dev/null || pacman -Sy --noconfirm gdisk
command -v mkfs.fat >/dev/null || pacman -Sy --noconfirm dosfstools
command -v pacstrap >/dev/null || die "pacstrap no está disponible (¿no es el ISO live?)."

# ---------------------------------------------------------------------------
# 1) Selección de disco
# ---------------------------------------------------------------------------
log "Discos disponibles:"
lsblk -d -o NAME,SIZE,MODEL,TRAN,TYPE | grep -E 'disk|NAME' || true
echo

read -rp "Disco destino (ej: /dev/sda o /dev/nvme0n1): " DISK
[[ "$DISK" =~ ^/dev/(sd[a-z]+|nvme[0-9]+n[0-9]+)$ ]] \
  || die "Nombre de disco no válido: $DISK"
[[ -b "$DISK" ]] || die "$DISK no es un dispositivo de bloque."

log "Vas a BORRAR COMPLETAMENTE $DISK"
lsblk "$DISK" || true
warn "Se particionará GPT: ${EFI_SIZE} EFI + resto ext4. Se pierde TODO el disco."
read -rp "Para confirmar, escribí el nombre exacto ($DISK): " CONFIRM
[[ "$CONFIRM" == "$DISK" ]] || die "Confirmación incorrecta. Abortado sin tocar el disco."

# ---------------------------------------------------------------------------
# 2) Particionado + formateo + montaje
# ---------------------------------------------------------------------------
log "Particionando $DISK (GPT, UEFI)..."
sgdisk --zap-all "$DISK" >/dev/null
sgdisk -n 1:0:+${EFI_SIZE} -t 1:ef00 -c 1:"EFI" "$DISK" >/dev/null
sgdisk -n 2:0:0 -t 2:8300 -c 2:"root" "$DISK" >/dev/null
partprobe "$DISK" || true
sleep 2

if [[ "$DISK" =~ ^/dev/nvme ]]; then
  EFI_P="${DISK}p1"; ROOT_P="${DISK}p2"
else
  EFI_P="${DISK}1";  ROOT_P="${DISK}2"
fi

log "Formateando..."
mkfs.fat -F32 -n EFI "$EFI_P" >/dev/null
mkfs.ext4 -L root "$ROOT_P" >/dev/null

mount "$ROOT_P" /mnt
mkdir -p /mnt/boot/efi
mount "$EFI_P" /mnt/boot/efi

# ---------------------------------------------------------------------------
# 3) Datos interactivos del sistema/usuario
# ---------------------------------------------------------------------------
read -rp "Hostname [$HOSTNAME_DEFAULT]: " HOSTNAME; HOSTNAME="${HOSTNAME:-$HOSTNAME_DEFAULT}"
read -rp "Usuario del sistema: " USERNAME
[[ "$USERNAME" =~ ^[a-z_][a-z0-9_-]*$ ]] || die "Nombre de usuario no válido."
while :; do
  read -rsp "Contraseña para $USERNAME: " PASSWORD; echo
  read -rsp "Repetí la contraseña: " PASSWORD2; echo
  [[ "$PASSWORD" == "$PASSWORD2" ]] && break
  warn "No coinciden, reintentá."
done

# ---------------------------------------------------------------------------
# 4) Instalación base + paquetes oficiales
# ---------------------------------------------------------------------------
log "pacstrap (base + devel + kernel + firmware + pkglist-official)..."
mapfile -t PKGS < <(grep -v '^[[:space:]]*#' "$CLONE_DIR/pkglist-official.txt" | sed '/^$/d')
pacstrap -K /mnt base base-devel linux linux-firmware "${PKGS[@]}"

log "genfstab..."
genfstab -U /mnt >> /mnt/etc/fstab

# ---------------------------------------------------------------------------
# 5) Configuración dentro del chroot
# ---------------------------------------------------------------------------
log "Configurando el sistema en chroot..."
cat > /mnt/root/chroot-setup.sh <<CHROOT
#!/usr/bin/env bash
set -euo pipefail

# Zona horaria
ln -sf /usr/share/zoneinfo/${TZ} /etc/localtime
hwclock --systohc

# Locale
sed -i 's/^#en_US.UTF-8/en_US.UTF-8/; s/^#es_AR.UTF-8/es_AR.UTF-8/' /etc/locale.gen
locale-gen
echo "LANG=en_US.UTF-8" > /etc/locale.conf

# Teclado (consola + X)
echo "KEYMAP=${KEYMAP}" > /etc/vconsole.conf
mkdir -p /etc/X11/xorg.conf.d
cat > /etc/X11/xorg.conf.d/00-keyboard.conf <<KB
Section "InputClass"
    Identifier "system-keyboard"
    MatchIsKeyboard "on"
    Option "XkbLayout" "${XKB_LAYOUT}"
EndSection
KB

# Hostname / hosts
echo "${HOSTNAME}" > /etc/hostname
cat > /etc/hosts <<HOSTS
127.0.0.1   localhost
::1         localhost
127.0.1.1   ${HOSTNAME}.localdomain ${HOSTNAME}
HOSTS

# Usuario + sudo
useradd -m -G wheel -s /bin/bash "${USERNAME}"
echo "${USERNAME}:${PASSWORD}" | chpasswd
pacman -S --needed --noconfirm sudo
grep -q '^%wheel' /etc/sudoers || echo '%wheel ALL=(ALL:ALL) ALL' >> /etc/sudoers

# GRUB UEFI + NetworkManager
pacman -S --needed --noconfirm grub efibootmgr networkmanager
grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=GRUB
grub-mkconfig -o /boot/grub/grub.cfg
systemctl enable NetworkManager

# Habilitar los servicios personalizados traídos de etc-custom (no laptop)
for u in bluetooth NetworkManager systemd-timesyncd tailscaled earlyoom fstrim.timer; do
  systemctl enable "\$u" 2>/dev/null || true
done
CHROOT

chmod +x /mnt/root/chroot-setup.sh
arch-chroot /mnt /root/chroot-setup.sh
rm -f /mnt/root/chroot-setup.sh

# ---------------------------------------------------------------------------
# 6) Dotfiles y configs de /etc
# ---------------------------------------------------------------------------
log "Copiando dotfiles (usuario ${USERNAME})..."
mkdir -p "/mnt/home/${USERNAME}"
cp -a "$CLONE_DIR/dotfiles/." "/mnt/home/${USERNAME}/"
chown -R "${USERNAME}:${USERNAME}" "/mnt/home/${USERNAME}"

log "Copiando configs de /etc (etc-custom)..."
cp -a "$CLONE_DIR/etc-custom/etc/." /mnt/etc/

# ---------------------------------------------------------------------------
# 7) yay + paquetes AUR (dentro del chroot, como el usuario)
# ---------------------------------------------------------------------------
log "Instalando yay y paquetes AUR..."
# Permiso temporal sin contraseña para que makepkg pueda instalar dependencias.
grep -q 'NOPASSWD' /mnt/etc/sudoers.d/99-build 2>/dev/null || \
  echo "${USERNAME} ALL=(ALL) NOPASSWD: ALL" > /mnt/etc/sudoers.d/99-build
chmod 440 /mnt/etc/sudoers.d/99-build

mapfile -t AUR < <(grep -v '^[[:space:]]*#' "$CLONE_DIR/pkglist-aur.txt" | sed '/^$/d')
aur_install="set -e
cd /tmp
rm -rf yay
git clone https://aur.archlinux.org/yay.git
cd yay
makepkg -si --noconfirm
cd /tmp
"
if [[ ${#AUR[@]} -gt 0 ]]; then
  aur_install+="yay -S --noconfirm --needed ${AUR[*]}
"
fi
arch-chroot /mnt runuser -u "${USERNAME}" -- bash -c "$aur_install"

# Retirar el permiso temporal NOPASSWD (pedirá contraseña para sudo).
rm -f /mnt/etc/sudoers.d/99-build

# ---------------------------------------------------------------------------
# 8) Restaurar secretos (opcional)
# ---------------------------------------------------------------------------
echo
read -rp "¿Tenés un secrets.tar.gz.gpg para restaurar? (ruta o Enter=no): " SECRETS
if [[ -n "$SECRETS" ]]; then
  if [[ -f "$SECRETS" ]]; then
    log "Descifrando y restaurando secretos en /home/${USERNAME}..."
    gpg --decrypt "$SECRETS" | tar -xz -C "/mnt/home/${USERNAME}"
    chown -R "${USERNAME}:${USERNAME}" "/mnt/home/${USERNAME}"
    chmod 700 "/mnt/home/${USERNAME}/.ssh" "/mnt/home/${USERNAME}/.gnupg" 2>/dev/null || true
    log "Secretos restaurados."
  else
    warn "No se encontró $SECRETS. Se omite."
  fi
fi

# ---------------------------------------------------------------------------
# 9) Fin
# ---------------------------------------------------------------------------
log "Instalación completada."
echo "Desmontá con:  umount -R /mnt   y reiniciá."