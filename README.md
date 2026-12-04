# Arch Linux — Dotfiles & Clone Completo

Configuración completa de un **Arch Linux** con rice **Catppuccin Mocha (Mauve)**,
barra **eww**, gestor de ventanas **i3**, y un flujo de clonado en **2 etapas**
(`archinstall` + `post-install.sh`) para una desktop nueva (UEFI).

> Este repo **no contiene secretos**. `~/.ssh`, `~/.gnupg`, perfiles de navegador
> y credenciales se respaldan cifrados **fuera** del repo (ver
> [Secretos](#secretos-fuera-del-repo)).

---

## Índice

- [Screenshots](#screenshots)
- [¿Qué hace este repo?](#qué-hace-este-repo)
- [Estructura](#estructura)
- [El desktop](#el-desktop)
- [Atajos de teclado (i3)](#atajos-de-teclado-i3)
- [Paquetes](#paquetes)
- [Configs del sistema (`etc-custom`)](#configs-del-sistema-etc-custom)
- [Instalación en 2 etapas](#instalación-en-2-etapas)
- [Setup desktop (desde cero)](SETUP_DESKTOP.md)
- [Paso a paso desktop (comandos)](PASO_A_PASO_DESKTOP.md)
- [Secretos (fuera del repo)](#secretos-fuera-del-repo)
- [Git / push](#git--push)
- [Qué se excluyó y por qué](#qué-se-excluyó-y-por-qué)
- [Notas para desktop (sin laptop)](#notas-para-desktop-sin-laptop)
- [Créditos](#créditos)

---

## Screenshots

Escritorio limpio (workspace vacío + terminal con `fastfetch`):

![Desktop Arch + i3 + eww](screenshots/desktop.png)

Detalle de la barra **eww** (workspaces · título · reloj · sysinfo):

![Barra eww](screenshots/bar.png)

---

## ¿Qué hace este repo?

1. **Lista los paquetes** instalados (`pkglist-official.txt` y `pkglist-aur.txt`)
   filtrando lo específico de laptop (tlp, intel-undervolt, powertop, etc.) y lo
   que `archinstall` ya instala (base, kernel, grub, networkmanager, sudo…).
2. **Guarda los dotfiles** de usuario (`dotfiles/`) sin cachés, historiales ni
   secretos.
3. **Guarda configs del sistema** relevantes (`etc-custom/`) sin shadow/passwd/
   fstab/crypttab/conexiones de red.
4. Trae un **`post-install.sh`** idempotente que, ya booteado el sistema nuevo
   (instalado con `archinstall`) y como usuario normal, instala paquetes,
   copia dotfiles/etc-custom, habilita servicios, instala `yay` + AUR y —al
   final— ofrece restaurar los secretos cifrados.

> El particionado, bootloader, kernel, red y usuario los hace **`archinstall`**.
> `post-install.sh` **no** toca discos ni bootloader: por eso es robusto.

---

## Estructura

```
arch-clone/
├── README.md
├── INSTALL_GUIDE.md           # guía paso a paso (ISO → archinstall → post-install)
├── SETUP_DESKTOP.md           # guía para desktop con i3 ya instalado (desde cero)
├── post-install.sh            # clonado del entorno (usuario normal, idempotente)
├── pkglist-official.txt       # 87 paquetes de repos oficiales
├── pkglist-aur.txt            # 5 paquetes de AUR (yay + rice)
├── screenshots/
│   ├── desktop.png
│   └── bar.png
├── dotfiles/                  # configuración de usuario
│   ├── .bashrc  .bash_profile  .bash_logout  .gitconfig
│   ├── .config/               # i3, eww, picom, dunst, rofi, kitty, nvim, fish…
│   └── .local/bin/            # scripts personales (syncthing-power.sh)
└── etc-custom/etc/            # configs del sistema
    ├── pacman.conf  locale.gen  vconsole.conf
    └── systemd/system/        # unidades + wants (sin servicios laptop)
```

---

## El desktop

Rice **Catppuccin Mocha** con acento **Mauve** (`#cba6f7`), fondo `#1e1e2e`,
fuente **JetBrainsMono Nerd Font**.

| Componente | Rol | Detalle |
|---|---|---|
| **i3** | WM | gaps 8px, bordes pixel 1, 10 workspaces con iconos, `$mod = Mod4`. |
| **eww** | Barra | Una ventana de 34px con 4 “pills”: workspaces · título+reloj · sysinfo (red/Bluetooth/volumen/mic). Scripts event-driven (`i3-msg subscribe`, `pactl subscribe`, `dbus-monitor`). Sin chip de batería (desktop). |
| **picom** | Compositor | GLX, vsync, blur `dual_kawase`, sombras, esquinas redondeadas, opacidad por clase. |
| **dunst** | Notificaciones | Tema Mocha, esquinas 10, urgencias low/normal/critical. |
| **rofi** | Launcher | `drun`/`run`, iconos, tema Mocha, clipboard vía greenclip. |
| **kitty** | Terminal | Opacidad 0.92, scrollback 10k, keymaps de tabs, colores Mocha. |
| **alacritty** | Terminal | Alternativa, opacidad 0.95, maximizada. |
| **fish** | Shell | `starship` prompt, alias git, `ll/la`, `update`, `cleanup`, `fetch`. |
| **starship** | Prompt | Directorio + git + hora, colores Mocha. |
| **Neovim** | Editor | `lazy.nvim`, catppuccin, LSP (clangd/lua_ls/rust_analyzer/gopls), telescope, oil, lualine, gitsigns, which-key, bufferline, cmp. |
| **qutebrowser** | Navegador | Tema oscuro Mocha, hints mauve, buscadores `DEFAULT/a/gh`. |
| **yambar** | Barra alt | Config alternativa (i3/battery/alsa/clock) por si no se usa eww. |
| **GTK3/4** | Tema | `Catppuccin-Mocha-Mauve`, iconos Papirus-Dark, cursores catppuccin. |
| **fastfetch** | Info | Alias `fetch` con colores de la paleta. |
| **dconf** | Ajustes | `user` binario (se copia tal cual). |

Extras: `syncthing` (sync de Obsidian), `tailscaled`, `greenclip` (clipboard
histórico), `betterlockscreen` (bloqueo), `maim` (screenshots), `thunar`.

---

## Atajos de teclado (i3)

`$mod = Mod4` (tecla Windows).

| Atajo | Acción |
|---|---|
| `$mod+Return` | Abrir kitty |
| `$mod+d` | Rofi drun (apps) |
| `$mod+Tab` | Rofi window (cambiar ventana) |
| `$mod+Shift+q` | Cerrar ventana |
| `$mod+h/j/k/l` | Foco izquierda/abajo/arriba/derecha |
| `$mod+Shift+h/j/k/l` | Mover ventana |
| `$mod+1..9,0` | Ir a workspace 1..10 |
| `$mod+Shift+1..9,0` | Mover ventana a workspace |
| `$mod+s/w/e` | Layout stacking/tabbed/split |
| `$mod+f` | Fullscreen |
| `$mod+Shift+f` | Toggle floating |
| `$mod+r` | Modo resize (h/j/k/l) |
| `$mod+Shift+c` | Recargar i3 |
| `$mod+Shift+p` | Recargar eww |
| `$mod+Shift+b` | `eww reload` |
| `$mod+Shift+e` | Rofi power/launcher |
| `$mod+b/n/q` | Firefox / Obsidian / qutebrowser |
| `$mod+Shift+t` | Thunar |
| `$mod+v` | Rofi clipboard (greenclip) |
| `Print` / `Shift+Print` | Screenshot pantalla / selección |
| `Ctrl+Alt+l` | Bloquear pantalla |
| `XF86Audio*` | Volumen / mute / play-pause |
| `XF86MonBrightness*` | Brillo |

---

## Paquetes

- **`pkglist-official.txt`** — 90 paquetes de los repos oficiales (i3, kitty,
  alacritty, rofi, picom, dunst, firefox, qutebrowser, thunar, syncthing,
  tailscale, pipewire, etc.). **No** incluye lo que `archinstall` ya instala
  (`base`, `base-devel`, `linux`, `linux-firmware`, `grub`, `efibootmgr`,
  `networkmanager`, `sudo`).
- **`pkglist-aur.txt`** — 5 paquetes de AUR: `yay` (único helper),
  `catppuccin-cursors-mocha`, `catppuccin-gtk-theme-mocha`, `eww`, `yambar`.

**Filtrados** (específicos de laptop / batería / undervolt, no se instalan en la
desktop): `tlp`, `tlp-rdw`, `intel-undervolt`, `powertop`, `acpi_call`,
`thermald`, `xf86-video-intel` (no existían `auto-cpufreq`). También se quitaron
los paquetes `-debug` y el helper duplicado `paru`.

---

## Configs del sistema (`etc-custom`)

| Archivo | Motivo |
|---|---|
| `etc/pacman.conf` | Repos y opciones (multilib, colores). |
| `etc/locale.gen` | Locales `en_US.UTF-8` y `es_AR.UTF-8`. |
| `etc/vconsole.conf` | Keymap de consola. |
| `etc/systemd/system/` | Symlinks de unidades + `*.wants` habilitados. |

**Excluidos a propósito:** `/etc/shadow`, `/etc/passwd`, `/etc/fstab`,
`/etc/crypttab`, `/etc/NetworkManager/system-connections`, y los servicios de
laptop `tlp`, `cpupower`, `intel-undervolt` (se quitaron de `multi-user.wants`
y de los targets suspend/hibernate/hybrid).

> `post-install.sh` solo copia `pacman.conf`, `locale.gen` y `vconsole.conf` a
> `/etc/`; **no** pisa `fstab`, `passwd`, `shadow` ni enlaces de systemd.

---

## Instalación en 2 etapas

El flujo completo está en [**INSTALL_GUIDE.md**](INSTALL_GUIDE.md). Resumen:

### Etapa 1 — Sistema base con `archinstall`
Desde el ISO live:
```bash
iwctl            # o cable ethernet
archinstall      # perfil minimal/desktop sin WM, NetworkManager, pipewire,
                 # grub, usuario con sudo, timezone America/Argentina/Buenos_Aires
reboot
```

### Etapa 2 — Clonar el entorno con `post-install.sh`
Ya booteado el sistema nuevo, **como usuario normal**:
```bash
git clone git@github.com:USUARIO/arch-clone.git ~/arch-clone
bash ~/arch-clone/post-install.sh
```

`post-install.sh` (idempotente, tolerante a fallos):
1. `sudo pacman -Syu` + instala `pkglist-official.txt` (en bloque, con fallback
   1-por-1 y resumen de fallidos).
2. Backup de archivos existentes en `~/.dotfiles-backup/` + copia de `dotfiles/`.
3. Copia `pacman.conf`, `locale.gen`, `vconsole.conf` a `/etc/` + `locale-gen`.
4. Habilita servicios esenciales instalados (NetworkManager, bluetooth, lightdm,
   systemd-timesyncd, fstrim.timer).
5. Instala `yay` si falta + `pkglist-aur.txt` uno por uno (resume fallidos).
6. Pregunta por `secrets-backup.tar.gz.gpg` para restaurar secretos.

> `post-install.sh` **no** particiona ni toca el bootloader; de eso se encarga
> `archinstall`.
>
> Si la desktop **ya tiene i3 y el dual-boot** listo, seguí
> [**SETUP_DESKTOP.md**](SETUP_DESKTOP.md) (un solo comando).

---

## Secretos (fuera del repo)

Los secretos **nunca** están en este repo. Se empaquetan y cifran en `~/`:

```bash
~/secrets-backup.tar.gz.gpg      # tar.gz cifrado (AES256, gpg -c)
~/secrets-backup.passphrase.txt  # passphrase (¡mover a lugar seguro y borrar!)
```

Contenido del backup: `~/.ssh`, `~/.gnupg`, `~/.mozilla`, qutebrowser,
syncthing, obsidian, `pulse/cookie`, `.pki`, `opencode/auth.json`.

Restauración (lo hace `post-install.sh` o manual):

```bash
gpg --decrypt ~/secrets-backup.tar.gz.gpg | tar -xz -C ~/
chmod 700 ~/.ssh ~/.gnupg
```

---

## Git / push

```bash
cd ~/arch-clone
git remote add origin git@github.com:USUARIO/arch-clone.git
git push -u origin main
```

El `.gitignore` es estricto: ignora `*.gpg`, `*.key`, `*.pem`, `auth.json`,
`cookies*`, `logins.json`, `key4.db`, `*token*`, `*secret*`, cachés,
`node_modules`, historiales y archivos pesados.

---

## Qué se excluyó y por qué

**Dotfiles:**
- `.config/obsidian` (130 MB, caché Electron + Cookies/Trust Tokens).
- `.config/mozilla` (65 MB, caché de Firefox).
- `.config/opencode/node_modules` (63 MB).
- `pulse/cookie`, `eww.backup.*`, cachés, `*.log`, `*.key`, `*.pem`, tokens.
- `.local/share/nvim` (390 MB de plugins), `.cache` (2 GB), `.mozilla` (377 MB).

**Sistema:**
- `shadow`, `passwd`, `fstab`, `crypttab`, `NetworkManager/system-connections`.
- Servicios laptop: `tlp`, `cpupower`, `intel-undervolt`.

**Paquetes:** `tlp`, `tlp-rdw`, `intel-undervolt`, `powertop`, `acpi_call`,
`thermald`, `xf86-video-intel`; `-debug` y helper duplicado `paru`; y lo que
`archinstall` ya instala (`base`, `base-devel`, `linux`, `linux-firmware`,
`grub`, `efibootmgr`, `networkmanager`, `sudo`).

---

## Notas para desktop (sin laptop)

Las configs del repo ya vienen **limpias de laptop**: se quitaron de
`dotfiles/.config/i3/config` los bindings de brillo (`brightnessctl`), y los
`exec` de `tlp`, `auto-cpufreq` y la regla `xinput` del touchpad; se eliminaron
`i3/scripts/brightness.sh`, `eww/scripts/battery*.sh`, `syncthing-power.sh` y su
servicio; y se sacó el chip de batería de la barra eww.

- El governor de CPU se deja en `performance` (no se instala `tlp`/`auto-cpufreq`).
- `XF86MonBrightness*` no hace nada si no hay backlight (es lo esperado).
- Los drivers de GPU se instalan aparte en la desktop según `lspci`.

---

## Créditos

- Tema: [Catppuccin](https://catppuccin.com) (Mocha / Mauve).
- Fuentes: JetBrainsMono Nerd Font; iconos Papirus-Dark.
- WM/barra: i3, eww, picom, dunst, rofi.
- Generado/curado con OpenCode.