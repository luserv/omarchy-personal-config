#!/bin/bash
set -e

IFACE="wlan0_ap"
SSID="MiHotspot"
PASS="12345678"
AP_ADDR="192.168.12.1"
DHCP_RANGE="192.168.12.50,192.168.12.200,12h"

cleanup() {
    killall hostapd dnsmasq 2>/dev/null || true
    iw dev "$IFACE" del 2>/dev/null || true
}

get_wan_iface() {
    ip route show default 0.0.0.0/0 2>/dev/null | awk "{print \$5}" | head -1
}

start() {
    local chan freq hw_mode band output wan_iface

    output=$(iw dev wlan0 info 2>&1)
    if ! echo "$output" | grep -q "channel"; then
        echo "Error: wlan0 no esta conectado a ninguna red"
        exit 1
    fi

    chan=$(echo "$output" | sed -n "s/.*channel \([0-9]*\) .*/\1/p")
    freq=$(echo "$output" | sed -n "s/.*(\([0-9]*\) MHz).*/\1/p")

    if [ "$freq" -ge 5000 ]; then
        hw_mode="a"; band="5GHz"
    else
        hw_mode="g"; band="2.4GHz"
    fi

    echo "Red actual: $band (canal $chan, $freq MHz)"

    wan_iface="$(get_wan_iface)"
    echo "WAN: $wan_iface"

    if iw list 2>/dev/null | grep -F "MHz [$chan]" | grep -q "radar detection"; then
        echo ""
        echo "=== Canal $chan requiere deteccion de radar (DFS) ==="
        echo "El driver no permite crear un AP virtual en canales DFS."
        echo ""
        echo "Soluciones:"
        echo "  1) Conectate a una red 2.4GHz (canales 1-11):"
        echo "     nmcli connection down DIANISPORT"
        echo "     nmcli device wifi connect <red> password <pass>"
        echo "     sudo hotspot-shared start"
        echo ""
        echo "  2) Conecta ethernet como WAN y usa WiFi como hotspot"
        echo ""
        echo "  3) Usa un adaptador WiFi USB externo para el hotspot"
        exit 1
    fi

    cleanup
    sleep 1

    iw dev wlan0 interface add "$IFACE" type __ap
    ip link set "$IFACE" up

    cat > /etc/hostapd/hostapd-"$IFACE".conf << EOF
interface=$IFACE
driver=nl80211
ssid=$SSID
hw_mode=$hw_mode
channel=$chan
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

    hostapd -B /etc/hostapd/hostapd-"$IFACE".conf
    sleep 2

    if ! iw dev "$IFACE" info 2>/dev/null | grep -q "type AP"; then
        echo "Error: No se pudo iniciar hostapd"
        cleanup
        exit 1
    fi

    ip addr add "$AP_ADDR/24" dev "$IFACE"
    dnsmasq --interface="$IFACE" \
            --dhcp-range="$DHCP_RANGE" \
            --dhcp-option=3,"$AP_ADDR" \
            --dhcp-option=6,"$AP_ADDR" \
            --no-resolv \
            --bind-interfaces \
            --pid-file=/run/dnsmasq-"$IFACE".pid

    iptables -t nat -A POSTROUTING -o "$wan_iface" -j MASQUERADE 2>/dev/null || true
    iptables -A FORWARD -i "$IFACE" -o "$wan_iface" -j ACCEPT 2>/dev/null || true
    iptables -A FORWARD -i "$wan_iface" -o "$IFACE" -m state --state RELATED,ESTABLISHED -j ACCEPT 2>/dev/null || true
    sysctl -w net.ipv4.ip_forward=1 >/dev/null

    local ssid_name
    ssid_name=$(iw dev wlan0 info | sed -n "s/.*ssid \(.*\)/\1/p" 2>/dev/null || echo "desconocida")

    echo ""
    echo "=== Hotspot COMPARTIDO activo ==="
    echo "SSID:      $SSID"
    echo "Password:  $PASS"
    echo "Red AP:    $band (canal $chan)"
    echo "Internet:  compartida desde $wan_iface ($ssid_name)"
    echo ""
    echo "Para detener: sudo hotspot-shared stop"
}

stop() {
    local wan_iface
    wan_iface="$(get_wan_iface)"
    cleanup
    iptables -t nat -D POSTROUTING -o "$wan_iface" -j MASQUERADE 2>/dev/null || true
    iptables -D FORWARD -i wlan0_ap -o "$wan_iface" -j ACCEPT 2>/dev/null || true
    iptables -D FORWARD -i "$wan_iface" -o wlan0_ap -m state --state RELATED,ESTABLISHED -j ACCEPT 2>/dev/null || true
    echo "Hotspot detenido"
}

status() {
    if iw dev "$IFACE" info 2>/dev/null | grep -q "type AP"; then
        local stas
        stas=$(iw dev "$IFACE" station dump 2>/dev/null | grep -c "Station" || echo 0)
        echo "Hotspot: ACTIVO"
        echo "SSID: $SSID"
        echo "Conectados: $stas"
    else
        echo "Hotspot: INACTIVO"
    fi
}

case "${1:-}" in
    start)   start ;;
    stop)    stop ;;
    restart) stop; start ;;
    status)  status ;;
    *)       echo "Uso: $0 {start|stop|restart|status}" ;;
esac
