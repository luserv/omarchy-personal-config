#!/bin/bash
# =============================================================================
# omarchy-personal-config — Bootstrap / Installer
# =============================================================================
# Symlink all modules to their target locations.
# Uso: ./bootstrap.sh [--dry-run] [module1 module2 ...]
#      ./bootstrap.sh --all        (instala todo)
#      ./bootstrap.sh --list       (lista módulos disponibles)
#      ./bootstrap.sh network git  (solo esos módulos)
# =============================================================================

set -euo pipefail

DOTFILES="$HOME/Projects/programming/omarchy-personal-config"
DRY_RUN=false

# ─── Modulos ─────────────────────────────────────────────────────────────────

declare -A MODULES
MODULES[network]="Configuración de red: NetworkManager, hostapd, nftables"
MODULES[system]="Configuración del sistema: sysctl, udev, modprobe, systemd services"
MODULES[shell]="Shell: fish, bash, starship"
MODULES[git]="Git: config, ignore"
MODULES[desktop]="Escritorio: Hyprland, Waybar, Mako, Walker, SwayOSD, autostart, uwsm"
MODULES[terminal]="Terminales: Alacritty, Kitty, Ghostty, Foot"
MODULES[editors]="Editores: Neovim, micro"
MODULES[tmux]="Tmux"
MODULES[scripts]="Scripts personalizados: hotspot, pcores, etc."
MODULES[ai-tools]="Herramientas AI: opencode, claude, etc."
MODULES[windows-vm]="VM Windows con QEMU"

# ─── Mapa de archivos: origen -> destino ─────────────────────────────────────

declare -A FILES
FILES["modules/network/NetworkManager.conf"]="/etc/NetworkManager/NetworkManager.conf"
FILES["modules/network/hostapd.conf"]="/etc/hostapd/hostapd-wlan0_ap.conf"
FILES["modules/network/nftables.conf"]="/etc/nftables.conf"
FILES["modules/network/hotspot.sh"]="/usr/local/bin/hotspot-shared"

FILES["modules/system/sysctl.conf"]="/etc/sysctl.d/99-sysctl.conf"
FILES["modules/system/udev-ubertooth.rules"]="/etc/udev/rules.d/40-ubertooth.rules"
FILES["modules/system/modprobe-usb-autosuspend.conf"]="/etc/modprobe.d/disable-usb-autosuspend.conf"
FILES["modules/system/modprobe-hid-apple.conf"]="/etc/modprobe.d/hid_apple.conf"
FILES["modules/system/systemd-tailscale-docker.service"]="/etc/systemd/system/tailscale-docker.service"

FILES["modules/shell/fish/config.fish"]="$HOME/.config/fish/config.fish"
FILES["modules/shell/bashrc"]="$HOME/.bashrc"
FILES["modules/shell/starship.toml"]="$HOME/.config/starship.toml"

FILES["modules/git/config"]="$HOME/.config/git/config"
FILES["modules/git/ignore"]="$HOME/.config/git/ignore"

FILES["modules/desktop/hyprland/hyprland.conf"]="$HOME/.config/hypr/hyprland.conf"
FILES["modules/desktop/hyprland/bindings.conf"]="$HOME/.config/hypr/bindings.conf"
FILES["modules/desktop/hyprland/input.conf"]="$HOME/.config/hypr/input.conf"
FILES["modules/desktop/hyprland/monitors.conf"]="$HOME/.config/hypr/monitors.conf"
FILES["modules/desktop/hyprland/looknfeel.conf"]="$HOME/.config/hypr/looknfeel.conf"
FILES["modules/desktop/hyprland/autostart.conf"]="$HOME/.config/hypr/autostart.conf"
FILES["modules/desktop/hyprland/hypridle.conf"]="$HOME/.config/hypr/hypridle.conf"
FILES["modules/desktop/hyprland/hyprlock.conf"]="$HOME/.config/hypr/hyprlock.conf"
FILES["modules/desktop/waybar/config.jsonc"]="$HOME/.config/waybar/config.jsonc"
FILES["modules/desktop/waybar/style.css"]="$HOME/.config/waybar/style.css"
FILES["modules/desktop/mako/config"]="$HOME/.config/mako/config"
FILES["modules/desktop/walker/config.toml"]="$HOME/.config/walker/config.toml"
FILES["modules/desktop/swayosd/config.toml"]="$HOME/.config/swayosd/config.toml"
FILES["modules/desktop/swayosd/style.css"]="$HOME/.config/swayosd/style.css"
FILES["modules/desktop/uwsm/default"]="$HOME/.config/uwsm/default"
FILES["modules/desktop/uwsm/env"]="$HOME/.config/uwsm/env"

FILES["modules/terminal/alacritty/alacritty.toml"]="$HOME/.config/alacritty/alacritty.toml"
FILES["modules/terminal/kitty/kitty.conf"]="$HOME/.config/kitty/kitty.conf"
FILES["modules/terminal/ghostty/config"]="$HOME/.config/ghostty/config"
FILES["modules/terminal/foot/foot.ini"]="$HOME/.config/foot/foot.ini"
FILES["modules/terminal/xdg-terminals.list"]="$HOME/.config/xdg-terminals.list"
FILES["modules/terminal/brave-flags.conf"]="$HOME/.config/brave-flags.conf"
FILES["modules/terminal/chromium-flags.conf"]="$HOME/.config/chromium-flags.conf"
FILES["modules/terminal/microsoft-edge-stable-flags.conf"]="$HOME/.config/microsoft-edge-stable-flags.conf"

FILES["modules/tmux/tmux.conf"]="$HOME/.config/tmux/tmux.conf"

FILES["modules/ai-tools/opencode"]="$HOME/.local/bin/opencode"
FILES["modules/ai-tools/claude"]="$HOME/.local/bin/claude"
FILES["modules/ai-tools/gemini"]="$HOME/.local/bin/gemini"
FILES["modules/ai-tools/copilot"]="$HOME/.local/bin/copilot"

FILES["modules/desktop/autostart/1password.desktop"]="$HOME/.config/autostart/1password.desktop"
FILES["modules/desktop/autostart/Nextcloud.desktop"]="$HOME/.config/autostart/Nextcloud.desktop"
FILES["modules/desktop/autostart/walker.desktop"]="$HOME/.config/autostart/walker.desktop"

FILES["modules/scripts/hotspot-shared"]="/usr/local/bin/hotspot-shared"
FILES["modules/scripts/pcores-off"]="/usr/local/bin/pcores-off"
FILES["modules/scripts/pcores-on"]="/usr/local/bin/pcores-on"
FILES["modules/scripts/remove-nvidia"]="/usr/local/bin/remove-nvidia"

# ─── Funciones ───────────────────────────────────────────────────────────────

list_modules() {
    echo "Módulos disponibles:"
    for mod in "${!MODULES[@]}"; do
        printf "  %-15s %s\n" "$mod" "${MODULES[$mod]}"
    done
}

install_module() {
    local mod="$1"
    local count=0

    if [[ ! -v "MODULES[$mod]" ]]; then
        echo "  [SKIP] Módulo '$mod' no existe"
        return
    fi

    echo ""
    echo "=== $mod: ${MODULES[$mod]} ==="

    for src in "${!FILES[@]}"; do
        [[ "$src" != "modules/$mod/"* ]] && continue

        local dst="${FILES[$src]}"
        local full_src="$DOTFILES/$src"

        if [[ ! -f "$full_src" ]]; then
            echo "  [MISS] $src (no encontrado)"
            continue
        fi

        if $DRY_RUN; then
            echo "  [LINK] $src -> $dst"
        else
            mkdir -p "$(dirname "$dst")"
            if [[ -f "$dst" && ! -L "$dst" ]]; then
                mv "$dst" "${dst}.bak" 2>/dev/null || true
                echo "  [BACKUP] ${dst}.bak"
            fi
            rm -f "$dst"
            ln -sf "$full_src" "$dst"
            echo "  [LINK] $src"
        fi
        : $((count++))
    done

    if $DRY_RUN; then
        echo "  → $count archivos (dry-run)"
    else
        echo "  → $count archivos instalados"
    fi
}

install_all() {
    for mod in "${!MODULES[@]}"; do
        install_module "$mod"
    done
}

# ─── Main ────────────────────────────────────────────────────────────────────

cd "$DOTFILES"

case "${1:-}" in
    --list|-l)
        list_modules
        exit 0
        ;;
    --all|-a)
        install_all
        ;;
    --dry-run|-n)
        DRY_RUN=true
        shift
        if [[ $# -eq 0 ]]; then
            install_all
        else
            for mod in "$@"; do
                install_module "$mod"
            done
        fi
        ;;
    *)
        if [[ $# -eq 0 ]]; then
            echo "Uso: $0 [--all|--list|--dry-run|<modulo> ...]"
            echo ""
            list_modules
            exit 1
        fi
        for mod in "$@"; do
            install_module "$mod"
        done
        ;;
esac

echo ""
echo "Hecho."
