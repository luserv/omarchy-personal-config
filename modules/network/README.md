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

El script `hotspot.sh` detecta automáticamente el modo de uso:

### Modo 1: Ethernet como WAN (recomendado)
Conectá el cable ethernet y ejecutá el hotspot. `wlan0` se usa directamente como AP (sin interfaz virtual, sin problemas de DFS).

```bash
sudo hotspot-shared start
# → AP en wlan0, canal 6 (2.4GHz), Internet por ethernet
```

### Modo 2: WiFi como WAN (compartir misma WiFi)
Cuando estás conectado a una red WiFi, crea una interfaz virtual `wlan0_ap` y comparte Internet desde `wlan0`.

```bash
sudo hotspot-shared start
# → AP virtual en wlan0_ap, mismo canal que wlan0
```

Requiere: `hostapd`, `dnsmasq`, `iptables`

**Limitación (Modo 2)**: No funciona en canales 5GHz DFS (52-144). Solución: conectarse a 2.4GHz o usar ethernet.

### Comandos

```bash
sudo hotspot-shared start    # encender
sudo hotspot-shared stop     # apagar
sudo hotspot-shared status   # estado
sudo hotspot-shared restart  # reiniciar
```
