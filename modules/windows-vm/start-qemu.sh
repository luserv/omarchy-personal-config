#!/bin/bash
set -e

DISK="$HOME/.windows/data.img"
OVMF_CODE="/usr/share/edk2/x64/OVMF_CODE.4m.fd"
VARS="$HOME/.windows/windows.vars"
MAC="02:D0:47:5B:F1:4A"
SPICE_PORT=5930
RDP_PORT=3389

if [ ! -f "$OVMF_CODE" ]; then
    OVMF_CODE="/usr/share/ovmf/x64/OVMF_CODE.fd"
fi
if [ ! -f "$OVMF_CODE" ]; then
    OVMF_CODE=$(find /usr/share -name "OVMF_CODE*.fd" 2>/dev/null | head -1)
fi

log() { echo "[$(date +%T)] $*"; }

port_open() { (echo > /dev/tcp/localhost/"$1") 2>/dev/null; }

log "OVMF : $OVMF_CODE"
log "Disco: $DISK"
log "Share: $HOME/Windows  →  \\\\10.0.2.4\\qemu  (desde Windows)"
echo ""
log "Iniciando QEMU..."

taskset -c 4-7 qemu-system-x86_64 \
    -enable-kvm \
    -cpu host,hv_relaxed,hv_spinlocks=0x1fff,hv_vapic,hv_time \
    -m 10G \
    -smp 4 \
    -drive if=pflash,format=raw,readonly=on,file="$OVMF_CODE" \
    -drive if=pflash,format=raw,file="$VARS" \
    -drive file="$DISK",format=raw,if=virtio,cache=writeback,aio=threads \
    -netdev user,id=net0,hostfwd=tcp::${RDP_PORT}-:3389,smb="$HOME/Windows" \
    -device virtio-net-pci,netdev=net0,mac="$MAC" \
    -device virtio-serial-pci \
    -spice port=${SPICE_PORT},disable-ticketing=on,seamless-migration=on \
    -device qxl-vga,ram_size=67108864,vram_size=67108864,vgamem_mb=32 \
    -chardev spicevmc,id=vdagent,name=vdagent \
    -device virtserialport,chardev=vdagent,name=com.redhat.spice.0 \
    -rtc base=localtime,clock=host,driftfix=slew \
    -audiodev spice,id=audio0 \
    -device intel-hda,id=sound0 \
    -device hda-duplex,audiodev=audio0 \
    -device usb-ehci,id=ehci \
    -device usb-tablet,bus=ehci.0 \
    -chardev spicevmc,name=usbredir,id=usbredirchardev1 \
    -device usb-redir,chardev=usbredirchardev1,id=usbredirdev1,bus=ehci.0 \
    -chardev spicevmc,name=usbredir,id=usbredirchardev2 \
    -device usb-redir,chardev=usbredirchardev2,id=usbredirdev2,bus=ehci.0 \
    -chardev spicevmc,name=usbredir,id=usbredirchardev3 \
    -device usb-redir,chardev=usbredirchardev3,id=usbredirdev3,bus=ehci.0 \
    -machine type=q35,accel=kvm \
    -global ICH9-LPC.disable_s3=1 \
    -nodefaults \
    -display none \
    -monitor unix:/tmp/qemu-monitor.sock,server=on,wait=off &

QEMU_PID=$!

# QEMU crea smb.conf pero no arranca smbd en este sistema; lo lanzamos manualmente
sleep 1
SMBDIR=$(ls -d /tmp/qemu-smb.* 2>/dev/null | head -1)
if [[ -n "$SMBDIR" && ! $(pgrep -f "smbd.*$SMBDIR") ]]; then
    smbd --configfile="$SMBDIR/smb.conf" --no-process-group -D 2>/dev/null
    SMBD_PID=$(pgrep -f "smbd.*$SMBDIR" | head -1)
fi

_cleanup() {
    [[ -n "$_cleaned" ]] && return; _cleaned=1
    log "Deteniendo QEMU..."
    kill "$QEMU_PID" 2>/dev/null
    [[ -n "$SMBD_PID" ]] && kill "$SMBD_PID" 2>/dev/null
}
trap _cleanup EXIT INT TERM

log "QEMU corriendo (PID: $QEMU_PID)"
[[ -n "$SMBD_PID" ]] && log "smbd corriendo (PID: $SMBD_PID)  →  \\\\10.0.2.4\\qemu"

# Fase 1: SPICE disponible = QEMU listo
while ! port_open $SPICE_PORT; do sleep 1; done
log "SPICE listo  → remote-viewer spice://localhost:${SPICE_PORT}"
echo ""

# Fase 2: RDP disponible = Windows cargado
log "Esperando que Windows arranque (esto puede tomar varios minutos)..."
i=0
while ! port_open $RDP_PORT; do
    sleep 5
    i=$((i + 1))
    printf "\r[$(date +%T)] Arrancando%-*s" $((i % 4 + 1)) '...'
done
echo ""
log "Windows listo"
echo ""
echo "  SPICE : remote-viewer spice://localhost:${SPICE_PORT}"
echo "  RDP   : localhost:${RDP_PORT}"
echo "  Share : \\\\10.0.2.4\\qemu"
echo "  Monitor QEMU: socat - UNIX-CONNECT:/tmp/qemu-monitor.sock"
echo ""

wait $QEMU_PID
