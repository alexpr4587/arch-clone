# Setup de la desktop — entorno i3 completo (desde cero)

Escenario: **Arch ya instalado**, **dual-boot con Windows ya configurado**,
**i3 ya instalado**, y **todavía no corriste NADA**. Esta guía deja todo el
entorno funcionando: paquetes, apps, barra eww, keybindings, servicios y secretos.

> Todo se corre como **usuario normal** (`alex`); `post-install.sh` usa `sudo`
> solo cuando hace falta. No toca `/etc/fstab`, `/etc/default/grub` ni `/boot`.

---

## 0) Requisitos

- Internet (cable o `iwctl`).
- Tu repo accesible (clonado desde GitHub o copiado por USB).
- `git` y `sudo` funcionando.

---

## 1) Clonar el repo

```bash
git clone git@github.com:USUARIO/arch-clone.git ~/arch-clone
# o por HTTPS:
# git clone https://github.com/USUARIO/arch-clone.git ~/arch-clone
```

---

## 2) Aplicar TODO con `post-install.sh`

Un solo comando hace todo el entorno:

```bash
bash ~/arch-clone/post-install.sh
```

Qué hace, en orden:

1. `sudo pacman -Syu` + instala `pkglist-official.txt` (87 paquetes: i3, eww,
   picom, rofi, dunst, kitty, alacritty, neovim, firefox, obsidian, tailscale,
   syncthing, fuentes, utilidades CLI…). Tolerante a fallos.
2. Backup de lo existente en `~/.dotfiles-backup/` + copia de `dotfiles/` a `~/`.
3. Copia `pacman.conf`, `locale.gen`, `vconsole.conf` a `/etc/` + `locale-gen`.
4. Habilita servicios ligeros: NetworkManager, bluetooth, lightdm,
   systemd-timesyncd, tailscaled, fstrim.timer + `syncthing` de usuario.
5. Governor de CPU a `performance`; deshabilita `tlp`/`auto-cpufreq`/`thermald`.
6. Instala `yay` si falta + `pkglist-aur.txt` (catppuccin, eww, yambar) 1-por-1.
7. Pregunta por `secrets-backup.tar.gz.gpg` para restaurar secretos.

> Si un paquete falla, el script **sigue** y al final te lista los fallidos.

---

## 3) Tailscale

```bash
sudo tailscale up
tailscale status
```

Si pide autenticar, abrí el link que imprime y aceptá.

---

## 4) Restaurar secretos y perfiles (opcional pero recomendado)

Si no lo hiciste en el paso 2:

```bash
gpg --decrypt ~/secrets-backup.tar.gz.gpg | tar -xz -C ~/
chmod 700 ~/.ssh ~/.gnupg
```

Esto trae `~/.ssh`, `~/.gnupg`, `~/.mozilla`, `~/.config/obsidian`,
`~/.local/state/syncthing`, qutebrowser, etc.

Verificar GitHub:

```bash
ssh -T git@github.com     # "Hi USUARIO!"
```

---

## 5) NVIDIA GTX 1080 (si no la instaló `archinstall`)

```bash
sudo pacman -S --needed nvidia nvidia-utils nvidia-settings
nvidia-smi
sudo systemctl enable --now nvidia-persistenced   # opcional
```

> No edites `/etc/fstab` ni `/boot` (dual-boot con Windows).

---

## 6) Verificación final

```bash
# i3 + barra
i3-msg reload
~/.config/eww/reload.sh
pgrep -a eww
i3-msg -t get_tree | head

# Apps
firefox &        # o $mod+b
obsidian &       # o $mod+n
tailscale status
nvidia-smi

# Servicios
systemctl is-active NetworkManager lightdm tailscaled
systemctl --user is-active syncthing
cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor   # performance
```

---

## 7) Qué quedó configurado

- **WM**: i3 (gaps 8, bordes 1, 10 workspaces con iconos, `$mod=Mod4`).
- **Barra**: eww (workspaces · título+reloj · red/Bluetooth/volumen/mic).
- **Compositor**: picom (blur, sombras, esquinas).
- **Launcher**: rofi (`$mod+d`), clipboard con greenclip (`$mod+v`).
- **Notificaciones**: dunst.
- **Terminales**: kitty (`$mod+Return`), alacritty.
- **Editor**: neovim (lazy.nvim, LSP, telescope, oil, lualine…).
- **Apps**: firefox (`$mod+b`), obsidian (`$mod+n`), qutebrowser (`$mod+q`),
  thunar (`$mod+Shift+t`), syncthing, tailscale.
- **Shell**: fish + starship.
- **Tema**: Catppuccin Mocha (GTK, cursores, fuentes JetBrainsMono Nerd).
- **Atajos**: ver `README.md` → “Atajos de teclado (i3)”.

---

## 8) Notas

- `post-install.sh` es **idempotente**: lo podés re-correr sin romper nada.
- Los secretos **nunca** están en el repo; se restauran desde el `.gpg`.
- Si algo de la barra no carga: `~/.config/eww/reload.sh` y `i3-msg reload`.
- Drivers de GPU: si no es NVIDIA, usá OpenCode con `lspci -nn` para detectar.