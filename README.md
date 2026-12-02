# Arch Linux — Dotfiles & Clone Completo

Configuración completa de un **Arch Linux** con rice **Catppuccin Mocha (Mauve)**,
barra **eww**, gestor de ventanas **i3**, y un instalador que clona todo el
sistema a una desktop nueva desde el ISO live (UEFI).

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
- [Instalación en una desktop nueva](#instalación-en-una-desktop-nueva)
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
   filtrando lo específico de laptop (tlp, intel-undervolt, powertop, etc.).
2. **Guarda los dotfiles** de usuario (`dotfiles/`) sin cachés, historiales ni
   secretos.
3. **Guarda configs del sistema** relevantes (`etc-custom/`) sin shadow/passwd/
   fstab/crypttab/conexiones de red.
4. Trae un **`install.sh`** interactivo y seguro que, desde el ISO live de Arch:
   particiona (UEFI GPT), instala base + paquetes, configura zona horaria,
   locale, hostname, GRUB, NetworkManager, crea el usuario con `sudo`, instala
   `yay` + AUR, copia dotfiles/etc-custom con los permisos correctos y —al final—
   ofrece restaurar los secretos cifrados.

---

## Estructura

```
arch-clone/
├── README.md
├── install.sh                 # instalador interactivo (ISO live)
├── pkglist-official.txt       # 96 paquetes de repos oficiales
├── pkglist-aur.txt            # 10 paquetes de AUR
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
| **eww** | Barra | Una ventana de 34px con 4 “pills”: workspaces · título+reloj · sysinfo (batería/red/Bluetooth/volumen/mic). Scripts event-driven (`i3-msg subscribe`, `pactl subscribe`, `dbus-monitor`, `upower`). |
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

- **`pkglist-official.txt`** — 96 paquetes de los repos oficiales
  (`base`, `base-devel`, `linux`, `linux-firmware`, i3, kitty, alacritty, rofi,
  picom, dunst, firefox, qutebrowser, thunar, syncthing, tailscale, etc.).
- **`pkglist-aur.txt`** — 10 paquetes de AUR:
  `catppuccin-cursors-mocha`, `catppuccin-gtk-theme-mocha`, `eww`, `yambar`,
  `yay`, `paru` (+ variantes `-debug`).

**Filtrados** (específicos de laptop / batería / undervolt, no se instalan en la
desktop): `tlp`, `tlp-rdw`, `intel-undervolt`, `powertop`, `acpi_call`
(no existían `auto-cpufreq` ni `xf86-video-intel`).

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

---

## Instalación en una desktop nueva

Desde el **ISO live de Arch** (con el repo accesible, p. ej. un USB montado):

```bash
# como root, dentro del repo
./install.sh                 # usa el directorio del script
# o:
./install.sh /ruta/al/arch-clone
```

El script es **interactivo y seguro**:

1. Lista discos con `lsblk` y **pide escribir el nombre exacto** del disco para
   confirmar (no particiona sin confirmación explícita).
2. Particiona **GPT UEFI**: 512 MB EFI (FAT32) + resto ext4.
3. `pacstrap -K /mnt base base-devel linux linux-firmware` + `pkglist-official.txt`.
4. `genfstab -U`, zona horaria `America/Argentina/Buenos_Aires`, locales
   `en_US.UTF-8`/`es_AR.UTF-8`, hostname, GRUB UEFI, NetworkManager.
5. Crea el usuario (pide contraseña) y lo agrega a `wheel` con `sudo`.
6. Instala `yay` en chroot y luego `pkglist-aur.txt`.
7. Copia `dotfiles/` y `etc-custom/` con `chown -R` correcto.
8. Al final pregunta si hay un `secrets.tar.gz.gpg` para descifrar y restaurar
   `~/.ssh`, `~/.gnupg` y perfiles.

> ⚠️ El script **borra el disco destino**. Úsalo solo con el disco correcto.

---

## Secretos (fuera del repo)

Los secretos **nunca** están en este repo. Se empaquetan y cifran en `~/`:

```bash
~/secrets-backup.tar.gz.gpg      # tar.gz cifrado (AES256, gpg -c)
~/secrets-backup.passphrase.txt  # passphrase (¡mover a lugar seguro y borrar!)
```

Contenido del backup: `~/.ssh`, `~/.gnupg`, `~/.mozilla`, qutebrowser,
syncthing, obsidian, `pulse/cookie`, `.pki`, `opencode/auth.json`.

Restauración (lo hace `install.sh` o manual):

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

**Paquetes:** `tlp`, `tlp-rdw`, `intel-undervolt`, `powertop`, `acpi_call`.

---

## Notas para desktop (sin laptop)

Los configs traen algunas referencias de laptop que **no afectan** la instalación
(los paquetes no se instalan), pero conviene ajustar en la desktop:

- En `dotfiles/.config/i3/config`: quitar/comentar `exec ... tlp start`,
  `auto-cpufreq --monitor`, la regla `xinput ... Natural Scrolling` (touchpad),
  y `betterlockscreen` si no se usa.
- El chip de **batería** de la barra eww mostrará “no bat” en desktop (es normal).
- `XF86MonBrightness*` no hará nada si no hay backlight.

---

## Créditos

- Tema: [Catppuccin](https://catppuccin.com) (Mocha / Mauve).
- Fuentes: JetBrainsMono Nerd Font; iconos Papirus-Dark.
- WM/barra: i3, eww, picom, dunst, rofi.
- Generado/curado con OpenCode.