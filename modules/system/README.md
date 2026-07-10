# System

Configuración del sistema: sysctl, udev, modprobe, servicios systemd.

## Archivos

| Archivo | Destino | Descripción |
|---------|---------|-------------|
| `sysctl/99-sysctl.conf` | `/etc/sysctl.d/99-sysctl.conf` | TCP MTU probing |
| `udev/40-ubertooth.rules` | `/etc/udev/rules.d/40-ubertooth.rules` | Reglas Ubertooth USB |
| `modprobe/disable-usb-autosuspend.conf` | `/etc/modprobe.d/disable-usb-autosuspend.conf` | Desactivar autosuspend USB |
| `modprobe/hid-apple.conf` | `/etc/modprobe.d/hid_apple.conf` | Fn mode teclados Apple |
| `systemd/tailscale-docker.service` | `/etc/systemd/system/tailscale-docker.service` | NAT Tailscale → Docker |
| `polkit-hotspot.rules` | `/etc/polkit-1/rules.d/10-hotspot.rules` | Permite hotspot-shared sin contraseña |
