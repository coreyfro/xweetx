#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# setup-hotspot.sh -- make a Raspberry Pi 5 (Raspberry Pi OS, NetworkManager)
# a Wi-Fi hotspot that the OLPC XO-1's old Marvell radio can join.
#
#   sudo ./setup-hotspot.sh CoderBot-01 'a-long-passphrase' 6
#
# XO-1 constraints baked in: 2.4 GHz only, WPA2-PSK with CCMP (AES) only,
# no WPA3, Protected Management Frames DISABLED.  Use channels 1, 6 or 11
# and give neighbouring robots different channels.
# STATUS: written without a Pi to test on.  Check `nmcli con show robot-ap`.
set -eu
SSID=${1:?usage: $0 SSID PASSPHRASE [CHANNEL]}
PSK=${2:?usage: $0 SSID PASSPHRASE [CHANNEL]}
CHAN=${3:-6}
case "$CHAN" in 1|6|11) ;; *) echo "channel must be 1, 6 or 11" >&2; exit 1 ;; esac
[ ${#PSK} -ge 8 ] || { echo "passphrase must be at least 8 characters" >&2; exit 1; }
[ "$(id -u)" = 0 ] || { echo "run with sudo" >&2; exit 1; }

nmcli con delete robot-ap >/dev/null 2>&1 || true
nmcli con add type wifi ifname wlan0 con-name robot-ap autoconnect yes ssid "$SSID" \
    802-11-wireless.mode ap 802-11-wireless.band bg 802-11-wireless.channel "$CHAN" \
    802-11-wireless.powersave 2 \
    ipv4.method shared ipv6.method disabled \
    wifi-sec.key-mgmt wpa-psk wifi-sec.proto rsn \
    wifi-sec.pairwise ccmp wifi-sec.group ccmp \
    wifi-sec.pmf disable wifi-sec.psk "$PSK"
nmcli con up robot-ap

# Power saving off on the AP side too (avoids latency spikes for NX sessions).
cat > /etc/NetworkManager/dispatcher.d/90-robot-ap-powersave <<'EOD'
#!/bin/sh
[ "$1" = wlan0 ] && [ "$2" = up ] && iw dev wlan0 set power_save off
exit 0
EOD
chmod 755 /etc/NetworkManager/dispatcher.d/90-robot-ap-powersave
iw dev wlan0 set power_save off || true

echo
echo "Hotspot '$SSID' on channel $CHAN is up. The Pi is 10.42.0.1 for the XOs."
nmcli -f GENERAL.STATE,IP4.ADDRESS con show robot-ap | sed 's/^/  /'
