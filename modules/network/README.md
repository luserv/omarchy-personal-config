# Network

Configuración de red: NetworkManager, hostapd, nftables.

## Archivos

| Archivo | Destino | Descripción |
|---------|---------|-------------|
| `NetworkManager.conf` | `/etc/NetworkManager/NetworkManager.conf` | WiFi backend iwd + interfaz wlan0_ap no gestionada |
| `hostapd.conf` | `/etc/hostapd/hostapd-wlan0_ap.conf` | Punto de acceso WiFi (SSID/pswd en template) |
| `nftables.conf` | `/etc/nftables.conf` | Firewall básico |
| `hotspot.sh` | `/usr/local/bin/hotspot-shared` | Script para encender/apagar hotspot compartido |

## Hotspot

El script `hotspot.sh` crea un AP virtual que comparte la conexión WiFi actual:

```bash
sudo hotspot-shared start   # encender
sudo hotspot-shared stop    # apagar
sudo hotspot-shared status  # estado
```

Requiere: `hostapd`, `dnsmasq`, `iptables`

**Limitación**: No funciona en canales 5GHz DFS (52-144). Solución: usar 2.4GHz o ethernet como WAN.
