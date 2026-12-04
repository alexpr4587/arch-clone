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
| **Graphics drivers** | `NVIDIA (proprietary)` para la GTX 1080 (o `No` y hacelo en la Etapa 4) |
| **Audio** | `pipewire` |
| **Network configuration** | `NetworkManager` |
| **Timezone** | `America/Argentina/Buenos_Aires` |
| **Locale** | `en_US.UTF-8` (+ `es_AR.UTF-8` si querés) |
| **Root password** | definí una |
| **User account** | creá tu usuario, **con `sudo`** (rol `wheel`) |
| **Profile** | `minimal` (NO elijas un WM; i3 lo instala `post-install.sh`) |
| **Swap** | `Enable zram` o `None` (a gusto) |
| **Additional packages** | dejalo vacío (los instala `post-install.sh`) |

Confirmá con `Install` y esperá a que termine. Al finalizar, `archinstall`
te deja la opción de **`chroot`** (no hace falta) y de **reiniciar**.

> **Dual-boot con Windows:** `archinstall` no toca `/boot` ni la EFI de Windows
> más allá de agregar GRUB. No edites `/etc/fstab` ni `/etc/default/grub` a mano
> después; si GRUB no lista Windows, corré `sudo grub-mkconfig -o /boot/grub/grub.cfg`
> (necesita `os-prober` habilitado en `/etc/default/grub`).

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
4. Habilita servicios ligeros instalados (NetworkManager, bluetooth, lightdm,
   systemd-timesyncd, tailscaled, fstrim.timer) + `syncthing` de usuario.
5. Governor de CPU a `performance` y deshabilita daemons de laptop
   (`tlp`, `auto-cpufreq`, `thermald`).
6. Instala `yay` si falta + `pkglist-aur.txt` uno por uno (resume fallidos).
7. Pregunta por `secrets-backup.tar.gz.gpg` para restaurar secretos.

Al final imprime un resumen de paquetes que fallaron (si hubo).

### 2.3 Verificar
```bash
# Sesión gráfica (i3 + eww)
echo $XDG_SESSION_TYPE
i3-msg -t get_tree | head
pgrep -a eww

# Servicios
systemctl status NetworkManager --no-pager
systemctl status lightdm --no-pager
tailscale status
nvidia-smi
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

## Etapa 4 — NVIDIA GTX 1080 y rendimiento

Los drivers NVIDIA **no** están en las listas (se eligen en `archinstall` o acá).
En la desktop con GTX 1080:

```bash
# Instalar driver propietario + utilidades
sudo pacman -S --needed nvidia nvidia-utils nvidia-settings

# Verificar
nvidia-smi

# Asegurar modeset (si archinstall no lo agregó):
#   kernel param: nvidia_drm.modeset=1  (en /etc/default/grub, si hace falta)
#   sudo grub-mkconfig -o /boot/grub/grub.cfg

# Persistencia (opcional, evita micro-lag al abrir apps):
sudo systemctl enable --now nvidia-persistenced
```

Si `archinstall` ya instaló `nvidia`, estos comandos solo verifican/completan.
No edites `/etc/fstab` ni `/boot` a mano (dual-boot con Windows).

> Hardware distinto (otra desktop): usá OpenCode para detectar con
> `lspci -nn | grep -Ei 'vga|3d|wifi|ethernet'` e instalar el driver correcto
> (AMD: `mesa vulkan-radeon`; Intel: `mesa vulkan-intel`).

---

## Notas

- `post-install.sh` **no** particiona discos ni toca el bootloader: de eso se
  encarga `archinstall`. Por eso es mucho más robusto que un script “todo en uno”.
- Los paquetes `-debug` y helpers AUR duplicados (`paru`) se quitaron de las
  listas; queda `yay` como único helper.
- Los secretos **nunca** están en el repo; se restauran desde el `.gpg`.
- Si un paquete falla, el script continúa y te dice cuál fue.