#!/bin/bash
set -e

WINDOWS_DIR="$HOME/.config/windows"
STORAGE_DIR="$HOME/.windows"
SHARED_DIR="$HOME/Windows"
DESKTOP_DIR="$HOME/.local/share/applications"
ICONS_DIR="$DESKTOP_DIR/icons"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

log() { echo "[install] $*"; }
ok()  { echo "[install] ✓ $*"; }

echo ""
echo "  Windows VM — instalador"
echo "  ========================"
echo ""

# 1. Dependencias
log "Instalando dependencias (qemu-full, samba, edk2-ovmf, docker)..."
sudo pacman -S --needed --noconfirm qemu-full samba edk2-ovmf docker docker-compose
ok "Dependencias instaladas"

# 2. Directorios
log "Creando directorios..."
mkdir -p "$WINDOWS_DIR" "$STORAGE_DIR" "$SHARED_DIR" "$DESKTOP_DIR" "$ICONS_DIR"
ok "Directorios listos"

# 3. Copiar scripts
log "Copiando scripts a $WINDOWS_DIR..."
cp "$SCRIPT_DIR/start-qemu.sh" "$SCRIPT_DIR/launch.sh" "$SCRIPT_DIR/docker-compose.yml" "$WINDOWS_DIR/"
chmod +x "$WINDOWS_DIR/start-qemu.sh" "$WINDOWS_DIR/launch.sh"
ok "Scripts copiados"

# 4. Ícono
if [[ -f "$SCRIPT_DIR/windows.png" ]]; then
    cp "$SCRIPT_DIR/windows.png" "$ICONS_DIR/windows.png"
    ok "Ícono copiado"
fi

# 5. Entrada en el lanzador de aplicaciones
log "Creando entrada en el lanzador..."
cat > "$DESKTOP_DIR/windows-qemu.desktop" << EOF
[Desktop Entry]
Name=Windows
Comment=Start Windows VM with QEMU/SPICE
Exec=uwsm app -- $WINDOWS_DIR/launch.sh
Icon=$ICONS_DIR/windows.png
Terminal=false
Type=Application
Categories=System;Virtualization;
EOF
ok "Entrada creada en $DESKTOP_DIR/windows-qemu.desktop"

# 6. Permisos para smbd (necesario para que QEMU pueda compartir carpetas)
log "Configurando smbd para puertos privilegiados..."
sudo setcap cap_net_bind_service=+ep /usr/bin/smbd
sudo chmod 777 /var/log/samba
ok "smbd configurado"

# 7. Habilitar docker
log "Habilitando servicio Docker..."
sudo systemctl enable --now docker
sudo usermod -aG docker "$USER"
ok "Docker habilitado"

echo ""
echo "  ✓ Instalación completa"
echo ""
echo "  Siguiente paso: instalar Windows (primera vez)"
echo ""
echo "    cd $WINDOWS_DIR"
echo "    docker compose up"
echo ""
echo "  Accede en http://localhost:8006 y sigue el instalador."
echo "  Cuando termine: docker compose down"
echo ""
echo "  Para iniciar Windows:"
echo "    $WINDOWS_DIR/launch.sh"
echo "  O busca 'Windows' en el lanzador de aplicaciones."
echo ""
echo "  NOTA: cierra sesión y vuelve a entrar para que el grupo docker"
echo "  tome efecto si es la primera vez que instalas Docker."
echo ""
