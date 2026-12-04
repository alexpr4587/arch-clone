#!/usr/bin/env bash
#
# post-install.sh — Clona el entorno de este repo sobre un Arch recién
# instalado con `archinstall`.
#
# Se ejecuta YA BOOTEADO en el sistema nuevo, como USUARIO NORMAL (no root).
# Usa `sudo` solo cuando hace falta. Es idempotente: se puede re-ejecutar.
#
# Uso:
#   bash ~/arch-clone/post-install.sh
#
set -uo pipefail   # NOTA: sin -e a propósito; manejamos errores manualmente.

CLONE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.dotfiles-backup"
TS="$(date +%Y%m%d-%H%M%S)"

log()  { printf '\n\033[1;32m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m[AVISO] %s\033[0m\n' "$*"; }
err()  { printf '\033[1;31m[ERROR] %s\033[0m\n' "$*" >&2; }
ok()   { printf '\033[1;32m[OK] %s\033[0m\n' "$*"; }

# ---------------------------------------------------------------------------
# 0) Comprobaciones
# ---------------------------------------------------------------------------
[[ -f "$CLONE_DIR/pkglist-official.txt" ]] || { err "Falta pkglist-official.txt"; exit 1; }
[[ -f "$CLONE_DIR/pkglist-aur.txt"      ]] || { err "Falta pkglist-aur.txt"; exit 1; }
command -v sudo   >/dev/null || { err "sudo no está instalado"; exit 1; }
command -v pacman >/dev/null || { err "pacman no está disponible"; exit 1; }
if [[ $EUID -eq 0 ]]; then
  warn "Estás corriendo como root. Se recomienda ejecutarlo como usuario normal."
fi

# ---------------------------------------------------------------------------
# 1) Actualizar + instalar paquetes oficiales (sin abortar si uno falla)
# ---------------------------------------------------------------------------
log "Sincronizando repositorios (pacman -Syu)..."
sudo pacman -Syu --needed --noconfirm || warn "pacman -Syu devolvió error; continúo."

log "Instalando pkglist-official.txt (en bloque, tolerante a fallos)..."
mapfile -t OFFICIAL < <(sed '/^[[:space:]]*#/d; /^$/d' "$CLONE_DIR/pkglist-official.txt")
FAILED=()
# Intento en bloque: si falla, caemos a instalación uno por uno.
if ! sudo pacman -S --needed --noconfirm "${OFFICIAL[@]}"; then
  warn "La instalación en bloque falló. Reintentando paquete por paquete..."
  for p in "${OFFICIAL[@]}"; do
    if ! sudo pacman -S --needed --noconfirm "$p"; then
      err "Paquete oficial falló: $p"
      FAILED+=("$p")
    fi
  done
fi
if [[ ${#FAILED[@]} -gt 0 ]]; then
  warn "Paquetes oficiales que fallaron: ${FAILED[*]}"
else
  ok "Todos los paquetes oficiales se instalaron."
fi

# ---------------------------------------------------------------------------
# 2) Dotfiles (backup previo + copia)
# ---------------------------------------------------------------------------
log "Respaldando archivos existentes en $BACKUP_DIR..."
mkdir -p "$BACKUP_DIR"
shopt -s dotglob nullglob
for item in "$CLONE_DIR/dotfiles/"*; do
  name="$(basename "$item")"
  if [[ -e "$HOME/$name" ]]; then
    cp -a "$HOME/$name" "$BACKUP_DIR/${name}.${TS}"
    ok "Backup: $name -> ${name}.${TS}"
  fi
done
shopt -u dotglob nullglob

log "Copiando dotfiles/ a \$HOME..."
cp -a "$CLONE_DIR/dotfiles/." "$HOME/"
ok "Dotfiles copiados."

# ---------------------------------------------------------------------------
# 3) Configs del sistema (solo pacman.conf, locale.gen, vconsole.conf)
# ---------------------------------------------------------------------------
log "Copiando configs de /etc (pacman.conf, locale.gen, vconsole.conf)..."
for f in pacman.conf locale.gen vconsole.conf; do
  if [[ -f "$CLONE_DIR/etc-custom/etc/$f" ]]; then
    sudo cp -a "$CLONE_DIR/etc-custom/etc/$f" "/etc/$f"
    ok "Config /etc/$f actualizada."
  fi
done
# NO se tocan fstab, passwd, shadow ni enlaces de systemd.

log "Regenerando locales..."
sudo locale-gen || warn "locale-gen falló."

# ---------------------------------------------------------------------------
# 4) Servicios esenciales (solo si el unit está instalado)
# ---------------------------------------------------------------------------
log "Habilitando servicios esenciales (si están instalados)..."
for svc in NetworkManager bluetooth lightdm systemd-timesyncd tailscaled fstrim.timer; do
  if systemctl list-unit-files --type=service --no-legend 2>/dev/null | grep -q "^${svc}\.service" \
     || systemctl list-unit-files --type=timer --no-legend 2>/dev/null | grep -q "^${svc}\.timer"; then
    if sudo systemctl enable "$svc" 2>/dev/null; then
      ok "Habilitado: $svc"
    else
      warn "No se pudo habilitar: $svc"
    fi
  else
    warn "No instalado, se omite: $svc"
  fi
done

# Syncthing a nivel de usuario (si está instalado)
if systemctl --user list-unit-files --no-legend 2>/dev/null | grep -q '^syncthing\.service'; then
  systemctl --user enable syncthing 2>/dev/null && ok "Habilitado (usuario): syncthing" \
    || warn "No se pudo habilitar syncthing de usuario."
fi

# ---------------------------------------------------------------------------
# 4b) Rendimiento: governor performance + deshabilitar daemons de laptop
# ---------------------------------------------------------------------------
log "Aplicando governor 'performance'..."
if command -v cpupower >/dev/null; then
  sudo cpupower frequency-set -g performance >/dev/null 2>&1 \
    && ok "cpupower: governor performance" \
    || warn "cpupower no pudo fijar performance (¿CPU sin cpufreq?)."
else
  for f in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
    [[ -w "$f" ]] && echo performance | sudo tee "$f" >/dev/null 2>&1 || true
  done
  ok "governor performance (sysfs)."
fi

log "Deshabilitando daemons de ahorro de energía (laptop)..."
for svc in tlp auto-cpufreq thermald; do
  if systemctl list-unit-files --no-legend 2>/dev/null | grep -q "^${svc}\.service"; then
    sudo systemctl disable --now "$svc" 2>/dev/null \
      && ok "Deshabilitado: $svc" || warn "No se pudo deshabilitar: $svc"
  fi
done

# ---------------------------------------------------------------------------
# 5) yay (si no existe) + AUR uno por uno (tolerante a fallos)
# ---------------------------------------------------------------------------
AUR_FAILED=()
if ! command -v yay >/dev/null; then
  log "yay no está instalado; compilando desde AUR..."
  tmp="$(mktemp -d)"
  if git clone https://aur.archlinux.org/yay.git "$tmp/yay" && \
     ( cd "$tmp/yay" && makepkg -si --noconfirm ); then
    ok "yay instalado."
  else
    err "No se pudo instalar yay. Se omiten los paquetes AUR."
  fi
  rm -rf "$tmp"
fi

if command -v yay >/dev/null; then
  log "Instalando pkglist-aur.txt uno por uno..."
  mapfile -t AUR < <(sed '/^[[:space:]]*#/d; /^$/d' "$CLONE_DIR/pkglist-aur.txt")
  for p in "${AUR[@]}"; do
    if yay -S --needed --noconfirm "$p"; then
      ok "AUR OK: $p"
    else
      err "AUR falló: $p"
      AUR_FAILED+=("$p")
    fi
  done
  if [[ ${#AUR_FAILED[@]} -gt 0 ]]; then
    warn "Paquetes AUR que fallaron: ${AUR_FAILED[*]}"
  else
    ok "Todos los paquetes AUR se instalaron."
  fi
fi

# ---------------------------------------------------------------------------
# 6) Restaurar secretos (opcional)
# ---------------------------------------------------------------------------
echo
read -rp "Ruta de secrets-backup.tar.gz.gpg (Enter para omitir): " SECRETS
if [[ -n "$SECRETS" ]]; then
  if [[ -f "$SECRETS" ]]; then
    log "Descifrando secretos en \$HOME..."
    if gpg --decrypt "$SECRETS" | tar -xz -C "$HOME"; then
      chmod 700 "$HOME/.ssh" "$HOME/.gnupg" 2>/dev/null || true
      ok "Secretos restaurados y permisos corregidos."
    else
      err "Falló el descifrado/extracción de secretos."
    fi
  else
    warn "No se encontró: $SECRETS"
  fi
fi

# ---------------------------------------------------------------------------
# Resumen final
# ---------------------------------------------------------------------------
echo
log "post-install.sh finalizado."
[[ ${#FAILED[@]} -gt 0 ]]     && warn "Oficiales fallidos: ${FAILED[*]}"
[[ ${#AUR_FAILED[@]} -gt 0 ]] && warn "AUR fallidos: ${AUR_FAILED[*]}"
echo "Recordá reiniciar y verificar el WM (i3) y los secretos (SSH/GitHub)."