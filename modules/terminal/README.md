# Terminal

Configuración de emuladores de terminal: Alacritty, Kitty, Ghostty, Foot.

Todos comparten:
- **Font**: `JetBrainsMono Nerd Font` size 9
- **Padding**: 14px
- **Cursor**: block (sin blink)

| Emulador | Archivo | Destino | Particularidad |
|----------|---------|---------|----------------|
| Alacritty | `alacritty.toml` | `~/.config/alacritty/alacritty.toml` | Sin decoraciones, OSC52 clipboard |
| Kitty | `kitty.conf` | `~/.config/kitty/kitty.conf` | Powerline tabs, remote control |
| Ghostty | `config` | `~/.config/ghostty/config` | SSH integration, epoll backend (fix Hyprland) |
| Foot | `foot.ini` | `~/.config/foot/foot.ini` | 10k scrollback |

Adicional:
- `xdg-terminals.list` → `~/.config/xdg-terminals.list` (default: Alacritty)
- `browser-flags.conf` → flags para Brave/Chromium/Edge (Wayland)
