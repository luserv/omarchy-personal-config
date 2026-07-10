# omarchy-personal-config

Configuraciones y scripts personales para [Omarchy](https://github.com/anomalyco/omarchy).

Repositorio modular organizado por aspecto. Cada módulo tiene su propio `README.md` con detalles.

## Estructura

```
modules/
├── network/     — NetworkManager, hostapd, nftables, hotspot
├── system/      — sysctl, udev, modprobe, systemd services
├── shell/       — fish, bash, starship
├── git/         — git config, gitignore global
├── desktop/     — Hyprland, Waybar, Mako, Walker, SwayOSD, UWSM, autostart
├── terminal/    — Alacritty, Kitty, Ghostty, Foot, browser flags
├── editors/     — Neovim (LazyVim), micro
├── tmux/        — tmux.conf
├── scripts/     — hotspot-shared, pcores-off/on, remove-nvidia
├── ai-tools/    — opencode, claude, gemini, copilot wrappers
└── windows-vm/  — VM Windows con QEMU
```

## Instalación

```bash
# Clonar
git clone <repo-url> ~/Projects/programming/omarchy-personal-config

# Instalar todo (necesita sudo para archivos del sistema)
cd ~/Projects/programming/omarchy-personal-config
./bootstrap.sh --all

# O solo módulos específicos
./bootstrap.sh network git shell
```

Para ver los módulos disponibles:

```bash
./bootstrap.sh --list
```

## Módulo: Network — Hotspot Compartido

El script detecta automáticamente cómo compartir Internet:

| WAN | Modo AP | Canales |
|-----|---------|---------|
| Ethernet | `wlan0` directo | Cualquiera (default canal 6) |
| WiFi cliente | `wlan0_ap` virtual | Mismo canal que el cliente (no DFS) |

```bash
sudo hotspot-shared start    # encender
sudo hotspot-shared stop     # apagar
sudo hotspot-shared status   # estado
```

Atajo: `SUPER + SHIFT + I` (toggle con notificación).

Ver `modules/network/README.md` para más detalles.
