#!/bin/sh
# robot-ap-up.sh — PI SIDE. Bring up the throwaway test AP "robot-ap" on the
# Pi's wlan0 for K14(b) (A-19/A-26 rules). eth0 stays the only uplink; the
# home AP is never touched.
#
# A-14 discipline: an automatic revert is armed FIRST (systemd-run, 15 min:
# con down + con del), cancelled only after the Pi is confirmed reachable with
# eth0 as the default route. The psk is throwaway: generated here, kept ONLY in
# /root/.o12-robotap-psk (mode 600) on the Pi, shredded by robot-ap-down.sh.
# It passes through nmcli's argv briefly (bench-only, root-only, throwaway —
# never in the repo, never in a log, never stored on the card).
#
# usage: sudo -n needed for nmcli/systemd-run. Prints PSK_FILE=... on success.
set -u
SSID=robot-ap
IF=wlan0
PSK_FILE=${O12_PSK_FILE:-$HOME/.o12-robotap-psk}
REVERT_UNIT=o12-robotap-revert

# 0. refuse if already up (stale state = operator error, not ours to guess)
if nmcli con show 2>/dev/null | grep -q "^$SSID"; then
  echo "robot-ap already exists — run robot-ap-down.sh first (refusing to guess)" >&2
  exit 2
fi

# 1. A-14: arm the revert BEFORE any network change
sudo systemctl stop "$REVERT_UNIT.service" 2>/dev/null   # clear any stale arm
# A-93: a FAILED transient unit stays loaded and 'systemd-run' then refuses
# the name ("already loaded or has a fragment file") — reset-failed unloads
# it. (Run 8's K14(b) died exactly here.) The revert itself exits 0 on
# purpose: it is a best-effort safety net, and nmcli errors on an
# already-gone connection must not leave a failed unit behind.
sudo systemctl reset-failed "$REVERT_UNIT.service" 2>/dev/null
sudo systemd-run --on-active=15min --unit="$REVERT_UNIT" \
  sh -c "nmcli con down $SSID 2>/dev/null; nmcli con del $SSID 2>/dev/null; exit 0" || {
    echo "could not arm the A-14 revert — refusing to touch the network" >&2; exit 3; }

# 2. throwaway psk (never logged)
if [ ! -s "$PSK_FILE" ]; then
  openssl rand -hex 12 > "$PSK_FILE" 2>/dev/null || \
    head -c 24 /dev/urandom | sha256sum | cut -c1-24 > "$PSK_FILE"
  chmod 600 "$PSK_FILE"
fi
PSK=$(cat "$PSK_FILE")

# 3. create + bring up (autoconnect off per A-14 history; ipv4 shared = 10.42.0.1/24)
sudo nmcli con add type wifi ifname "$IF" con-name "$SSID" autoconnect no ssid "$SSID" >/dev/null || {
  echo "con add failed" >&2; sudo systemctl stop "$REVERT_UNIT.service" 2>/dev/null; exit 4; }
sudo nmcli con modify "$SSID" 802-11-wireless.mode ap ipv4.method shared wifi-sec.key-mgmt wpa-psk wifi-sec.psk "$PSK" >/dev/null || {
  echo "con modify failed" >&2; exit 4; }
sudo nmcli con up "$SSID" >/dev/null 2>&1 || {
  echo "con up failed" >&2; exit 4; }

# 4. A-14: confirm the Pi is fine over eth0, THEN cancel the revert
ip -4 -o addr show eth0 >/dev/null 2>&1 || { echo "eth0 missing — leaving revert armed" >&2; exit 5; }
route -n 2>/dev/null | awk '$1 == "0.0.0.0" {print $8; exit}' | grep -q . || {
  echo "no default route — leaving revert armed" >&2; exit 5; }
ping -c 1 -W 3 -I eth0 192.168.3.1 >/dev/null 2>&1 || ping -c 1 -W 3 1.1.1.1 >/dev/null 2>&1 || {
  echo "uplink unconfirmed — leaving revert armed" >&2; exit 5; }
sudo systemctl stop "$REVERT_UNIT.service" 2>/dev/null
echo "robot-ap up on $IF (ssid $SSID, 10.42.0.1/24 shared); revert disarmed; eth0 uplink confirmed"
echo "PSK_FILE=$PSK_FILE"
