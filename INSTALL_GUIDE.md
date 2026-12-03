# Guía de instalación — Arch nuevo (flujo en 2 etapas)

Este repo clona el entorno en **dos etapas infalibles**:

1. **`archinstall`** instala el sistema base (kernel, bootloader, red, audio, usuario).
2. **`post-install.sh`** (ya booteado, como usuario normal) clona el entorno:
   paquetes, dotfiles, configs de `/etc`, servicios, AUR y secretos.

> Todo se ejecuta como **usuario normal**; `post-install.sh` usa `sudo` solo
> cuando hace falta. Es **idempotente** (se puede re-ejecutar).

---

## Etapa 1 — Instalar el sistema base con `archinstall`

### 1.1 Arrancar el ISO live de Arch
Booteá el USB con el ISO oficial. Al entrar al prompt `root@archiso ~ #`:

### 1.2 Conectar internet
- **Cable Ethernet:** suele funcionar automático. Verificá con `ping -c3 archlinux.org`.
- **WiFi:**
  ```bash
  iwctl
  # dentro de iwctl:
  device list
  station wlan0 scan
  station wlan0 get-networks
  station wlan0 connect "NOMBRE_DE_LA_RED"
  exit
  ```
  Verificá de nuevo con `ping -c3 archlinux.org`.

### 1.3 Correr `archinstall`
```bash
archinstall
```
Elegí exactamente estas opciones (navegá con Tab/Enter, confirmá al final):

| Opción | Valor a elegir |
|---|---|
| **Mirrors** | `Select region` → Argentina/Brazil (o cercano) |
| **Disk configuration** | `Partitioning` → `Default` (UEFI). Confirmá el disco correcto y `ext4`. |
| **Disk encryption** | `No` (salvo que quieras cifrado; no es el caso) |
| **Bootloader** | `Grub` |
| **Unified kernel images** | `No` |
| **Kernels** | `linux` (y `linux-lts` si lo querés como respaldo) |
| **Graphics drivers** | `No` / omitir (los drivers de GPU se instalan en la desktop con OpenCode) |
| **Audio** | `pipewire` |
| **Network configuration** | `NetworkManager` |
| **Timezone** | `America/Argentina/Buenos_Aires` |
| **Locale** | `en_US.UTF-8` (+ `es_AR.UTF-8` si querés) |
| **Root password** | definí una |
| **User account** | creá tu usuario, **con `sudo`** (rol `wheel`) |
| **Profile** | `minimal` (o `desktop` **sin** WM; NO elijas un WM que no sea i3) |
| **Swap** | `Enable zram` o `None` (a gusto) |
| **Additional packages** | dejalo vacío (los instala `post-install.sh`) |

Confirmá con `Install` y esperá a que termine. Al finalizar, `archinstall`
te deja la opción de **`chroot`** (no hace falta) y de **reiniciar**.

### 1.4 Reiniciar
```bash
reboot
```
Quitá el USB. Booteá el sistema nuevo y logueate con tu usuario.

---

## Etapa 2 — Clonar el entorno con `post-install.sh`

### 2.1 Clonar este repo
```bash
git clone git@github.com:USUARIO/arch-clone.git ~/arch-clone
# o con HTTPS:
# git clone https://github.com/USUARIO/arch-clone.git ~/arch-clone
```

### 2.2 Ejecutar el post-install (como usuario normal)
```bash
bash ~/arch-clone/post-install.sh
```
El script, en orden:
1. `sudo pacman -Syu` + instala `pkglist-official.txt` (tolerante a fallos).
2. Backup de archivos existentes en `~/.dotfiles-backup/` y copia de `dotfiles/`.
3. Copia `pacman.conf`, `locale.gen`, `vconsole.conf` a `/etc/` + `locale-gen`
   (sin tocar `fstab`, `passwd`, `shadow` ni systemd).
4. Habilita servicios esenciales instalados (NetworkManager, bluetooth, lightdm,
   systemd-timesyncd, fstrim.timer).
5. Instala `yay` si falta + `pkglist-aur.txt` uno por uno (resume fallidos).
6. Pregunta por `secrets-backup.tar.gz.gpg` para restaurar secretos.

Al final imprime un resumen de paquetes que fallaron (si hubo).

### 2.3 Verificar
```bash
# Sesión gráfica
loginctl show-session $XDG_SESSION_TYPE   # o: echo $XDG_SESSION_TYPE
# Debería levantar i3 + eww. Si no:
i3-msg -t get_tree | head

# Servicios
systemctl status NetworkManager --no-pager
systemctl status bluetooth --no-pager
```

---

## Etapa 3 — Restaurar secretos y verificar

### 3.1 Restaurar `secrets-backup.tar.gz.gpg`
Si no lo hiciste durante el post-install:
```bash
gpg --decrypt ~/secrets-backup.tar.gz.gpg | tar -xz -C ~/
chmod 700 ~/.ssh ~/.gnupg
```

### 3.2 Verificar SSH / GitHub
```bash
ssh -T git@github.com          # debe saludar "Hi USUARIO!"
git config --global --list     # revisá user.name / user.email
```

### 3.3 Verificar el WM / entorno
```bash
# Barra eww
pgrep -a eww
# Reload si hace falta
~/.config/eww/reload.sh
# i3 reload
i3-msg reload
```

---

## Etapa 4 — Drivers de GPU / hardware (con OpenCode en la desktop)

Los drivers específicos **no** están en las listas (se omitieron a propósito).
Una vez booteada la desktop, usá **OpenCode** para detectar e instalar lo que
corresponda:

```bash
# Detectar hardware
lspci -nn | grep -Ei 'vga|3d|display|wifi|ethernet|audio'
# Ejemplos (según lo que muestre lspci):
#   NVIDIA:  sudo pacman -S nvidia nvidia-utils
#   AMD:     sudo pacman -S mesa vulkan-radeon libva-mesa-driver
#   Intel:   sudo pacman -S mesa vulkan-intel intel-media-driver
#   WiFi:    sudo pacman -S <driver> (ipw2200, broadcom-wl, rtw88, etc.)
```

---

## Notas

- `post-install.sh` **no** particiona discos ni toca el bootloader: de eso se
  encarga `archinstall`. Por eso es mucho más robusto que un script “todo en uno”.
- Los paquetes `-debug` y helpers AUR duplicados (`paru`) se quitaron de las
  listas; queda `yay` como único helper.
- Los secretos **nunca** están en el repo; se restauran desde el `.gpg`.
- Si un paquete falla, el script continúa y te dice cuál fue.