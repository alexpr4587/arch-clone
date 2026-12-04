# Paso a paso — entorno completo en la desktop (desde 0)

Desktop: Arch con **i3 ya instalado**, **dual-boot listo**, **pendrive con
`secrets-backup.tar.gz.gpg` enchufado**. Copiá y pegá en orden, como usuario
normal (`alex`). Ajustá `USB=` y la URL del repo si difieren.

---

## 0) Internet + herramientas base

```bash
ping -c3 archlinux.org
sudo pacman -Syu --needed --noconfirm git base-devel
```

---

## 1) Montar el pendrive y confirmar el `.gpg`

```bash
lsblk -o NAME,SIZE,LABEL,TRAN
# Buscá la partición "Ventoy" (exFAT), normalmente /dev/sdb1
USB=/dev/sdb1
sudo mkdir -p /mnt/usb
sudo mount "$USB" /mnt/usb
ls -lh /mnt/usb/secrets-backup.tar.gz.gpg
```

---

## 2) Clonar el repo

```bash
git clone https://github.com/alexpr4587/arch-clone.git ~/arch-clone
# Si es privado y pide credenciales: usá un PAT (GitHub → Settings → Developer settings)
# o autenticá con:  gh auth login
```

---

## 3) Aplicar TODO (paquetes + dotfiles + servicios + secretos)

```bash
cd ~/arch-clone
bash post-install.sh
# Cuando pregunte por secrets-backup.tar.gz.gpg, escribí:
#   /mnt/usb/secrets-backup.tar.gz.gpg
# e ingresá la passphrase.
```

Esto instala los 87 paquetes oficiales + AUR (eww, yambar, catppuccin),
copia dotfiles (con backup en `~/.dotfiles-backup/`), configura `/etc`, habilita
servicios, pone governor `performance`, deshabilita daemons laptop y restaura
`~/.ssh`, `~/.gnupg`, `~/.mozilla`, `~/.config/obsidian`, syncthing, etc.

---

## 4) Tailscale

```bash
sudo tailscale up
tailscale status
```

---

## 5) NVIDIA GTX 1080 (si no la instaló archinstall)

```bash
sudo pacman -S --needed --noconfirm nvidia nvidia-utils nvidia-settings
nvidia-smi
sudo systemctl enable --now nvidia-persistenced
```

---

## 6) Verificar

```bash
# i3 + barra
i3-msg reload
~/.config/eww/reload.sh
pgrep -a eww

# Apps
firefox &          # o $mod+b
obsidian &         # o $mod+n
tailscale status
nvidia-smi

# Servicios / governor
systemctl is-active NetworkManager lightdm tailscaled
systemctl --user is-active syncthing
cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor   # -> performance

# GitHub
ssh -T git@github.com
```

---

## 7) Cerrar

```bash
sudo umount /mnt/usb
reboot
```

Listo: i3 + eww + picom + rofi + dunst + kitty/alacritty + neovim + firefox +
obsidian + qutebrowser + syncthing + tailscale, con tus llaves y perfiles.