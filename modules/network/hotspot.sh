#!/bin/bash
set -e

SSID="MiHotspot"
PASS="12345678"
AP_ADDR="192.168.12.1"
DHCP_RANGE="192.168.12.50,192.168.12.200,12h"

get_wan_iface() {
    ip route show default 0.0.0.0/0 2>/dev/null | awk '{print $5}' | head -1
}

is_wifi() {
    local iface="$1"
    iw dev "$iface" info 2>/dev/null | grep -q "type managed"
}

cleanup() {
    killall hostapd dnsmasq 2>/dev/null || true
    iw dev wlan0_ap del 2>/dev/null || true
    iw dev wlan0 set type managed 2>/dev/null || true
}

start() {
    local wan_iface ap_iface hw_mode band channel

    wan_iface="$(get_wan_iface)"
    if [ -z "$wan_iface" ]; then
        echo "Error: No hay conexión a Internet (sin ruta por defecto)"
        exit 1
    fi
    echo "WAN: $wan_iface"

    cleanup
    sleep 1

    # ─── Modo 1: WAN por ethernet → AP directo en wlan0 ───────────
    if ! is_wifi "$wan_iface"; then
        echo "Modo: Ethernet → WiFi AP directo"
        ap_iface="wlan0"
        channel=6
        hw_mode="g"
        band="2.4GHz"

        # Desconectar wlan0 de cualquier red WiFi
        nmcli device disconnect wlan0 2>/dev/null || true
        sleep 1

        # Poner wlan0 en modo AP (no necesita interfaz virtual)
        ip link set wlan0 down
        iw dev wlan0 set type ap 2>/dev/null || true
        ip link set wlan0 up

    # ─── Modo 2: WAN por WiFi → interfaz virtual wlan0_ap ────────
    else
        echo "Modo: WiFi cliente → AP virtual (wlan0_ap)"
        ap_iface="wlan0_ap"

        local chan freq output
        output=$(iw dev "$wan_iface" info 2>&1)
        chan=$(echo "$output" | sed -n 's/.*channel \([0-9]*\) .*/\1/p')
        freq=$(echo "$output" | sed -n 's/.*(\([0-9]*\) MHz).*/\1/p')

        if [ "$freq" -ge 5000 ]; then
            hw_mode="a"; band="5GHz"
        else
            hw_mode="g"; band="2.4GHz"
        fi
        channel="$chan"

        # Verificar DFS
        if iw list 2>/dev/null | grep -F "MHz [$chan]" | grep -q "radar detection"; then
            echo ""
            echo "=== Canal $chan requiere detección de radar (DFS) ==="
            echo "El driver no permite crear un AP virtual en canales DFS."
            echo ""
            echo "Soluciones:"
            echo "  1) Conéctate a una red 2.4GHz (canales 1-11)"
            echo "  2) Conecta ethernet como WAN (funcionaría automáticamente)"
            echo "  3) Usa un adaptador WiFi USB externo"
            exit 1
        fi

        # Crear interfaz virtual
        iw dev "$wan_iface" interface add "$ap_iface" type __ap
        ip link set "$ap_iface" up
    fi

    # ─── hostapd ───────────────────────────────────────────────────
    cat > /etc/hostapd/hostapd-"$ap_iface".conf << EOF
interface=$ap_iface
driver=nl80211
ssid=$SSID
hw_mode=$hw_mode
channel=$channel
ieee80211d=1
country_code=US
wmm_enabled=1
macaddr_acl=0
auth_algs=1
ignore_broadcast_ssid=0
wpa=2
wpa_passphrase=$PASS
wpa_key_mgmt=WPA-PSK
wpa_pairwise=TKIP
rsn_pairwise=CCMP
EOF

    hostapd -B /etc/hostapd/hostapd-"$ap_iface".conf
    sleep 2

    if ! iw dev "$ap_iface" info 2>/dev/null | grep -q "type AP"; then
        echo "Error: No se pudo iniciar hostapd en $ap_iface"
        cleanup
        exit 1
    fi

    # ─── IP + DHCP ─────────────────────────────────────────────────
    ip addr add "$AP_ADDR/24" dev "$ap_iface"
    dnsmasq --interface="$ap_iface" \
            --dhcp-range="$DHCP_RANGE" \
            --dhcp-option=3,"$AP_ADDR" \
            --dhcp-option=6,"$AP_ADDR" \
            --no-resolv \
            --bind-interfaces \
            --pid-file=/run/dnsmasq-"$ap_iface".pid

    # ─── NAT ───────────────────────────────────────────────────────
    iptables -t nat -A POSTROUTING -o "$wan_iface" -j MASQUERADE 2>/dev/null || true
    iptables -A FORWARD -i "$ap_iface" -o "$wan_iface" -j ACCEPT 2>/dev/null || true
    iptables -A FORWARD -i "$wan_iface" -o "$ap_iface" -m state --state RELATED,ESTABLISHED -j ACCEPT 2>/dev/null || true
    sysctl -w net.ipv4.ip_forward=1 >/dev/null

    echo ""
    echo "=== Hotspot COMPARTIDO activo ==="
    echo "SSID:      $SSID"
    echo "Password:  $PASS"
    echo "Red AP:    $band (canal $channel)"
    echo "AP iface:  $ap_iface"
    echo "Internet:  compartida desde $wan_iface"
    echo ""
    echo "Para detener: sudo hotspot-shared stop"
}

stop() {
    local wan_iface
    wan_iface="$(get_wan_iface)"
    cleanup
    iptables -t nat -D POSTROUTING -o "$wan_iface" -j MASQUERADE 2>/dev/null || true
    iptables -D FORWARD -i wlan0_ap -o "$wan_iface" -j ACCEPT 2>/dev/null || true
    iptables -D FORWARD -i wlan0 -o "$wan_iface" -j ACCEPT 2>/dev/null || true
    iptables -D FORWARD -i "$wan_iface" -o wlan0_ap -m state --state RELATED,ESTABLISHED -j ACCEPT 2>/dev/null || true
    iptables -D FORWARD -i "$wan_iface" -o wlan0 -m state --state RELATED,ESTABLISHED -j ACCEPT 2>/dev/null || true
    # Restaurar modo managed en wlan0 si es necesario
    if iw dev wlan0 info 2>/dev/null | grep -q "type AP"; then
        ip link set wlan0 down
        iw dev wlan0 set type managed 2>/dev/null || true
        ip link set wlan0 up
    fi
    echo "Hotspot detenido"
}

status() {
    local found=""
    for d in wlan0 wlan0_ap; do
        if iw dev "$d" info 2>/dev/null | grep -q "type AP"; then
            local stas
            stas=$(iw dev "$d" station dump 2>/dev/null | grep -c "Station" || echo 0)
            echo "Hotspot: ACTIVO ($d)"
            echo "SSID: $SSID"
            echo "Conectados: $stas"
            found=1
        fi
    done
    [ -z "$found" ] && echo "Hotspot: INACTIVO"
}

case "${1:-}" in
    start)   start ;;
    stop)    stop ;;
    restart) stop; start ;;
    status)  status ;;
    *)       echo "Uso: $0 {start|stop|restart|status}" ;;
esac
