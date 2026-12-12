#!/bin/sh
# Usage: lab-dhcp.sh eth0 [eth1:nogw] [eth2:nogw] ...
# Keeps requesting a DHCP lease until every interface has an IP.
# ":nogw" = address only, no default route (Kali eth1/eth2).
HN=$(hostname)
mkdir -p /var/lib/dhcp /run
ip link set lo up

has_ip() { ip -4 addr show dev "$1" | grep -q 'inet '; }

start_client() {
    IF=$1
    [ -f "/run/dhclient-$IF.pid" ] && kill "$(cat /run/dhclient-$IF.pid)" 2>/dev/null
    ip link set "$IF" up
    if command -v dhclient >/dev/null 2>&1; then
        dhclient -nw -cf /shared/dhclient-lab.conf \
            -pf "/run/dhclient-$IF.pid" -lf "/var/lib/dhcp/dhclient-$IF.leases" "$IF"
    elif command -v udhcpc >/dev/null 2>&1; then
        udhcpc -b -i "$IF" -x "hostname:$HN" -F "$HN"
    else
        echo "[lab-dhcp] no DHCP client (dhclient/udhcpc) installed in this image"
    fi
}

for ARG in "$@"; do ip -4 addr flush dev "${ARG%%:*}" 2>/dev/null; done

while true; do
    for ARG in "$@"; do
        IF=${ARG%%:*}
        if ! has_ip "$IF"; then
            echo "[lab-dhcp] $(date +%T) $IF has no IP - requesting lease"
            start_client "$IF"
            n=0
            while [ "$n" -lt 20 ] && ! has_ip "$IF"; do n=$((n + 1)); sleep 1; done
            has_ip "$IF" && ip -4 addr show dev "$IF" | grep 'inet ' | sed "s/^/[lab-dhcp] $IF: /"
        fi
    done
    sleep 5
done
