#!/bin/sh
# robot-ap-down.sh — PI SIDE. Tear down the throwaway test AP after K14(b)
# (A-14: robot-ap down between runs; A-26 hygiene). Cancels any armed revert,
# deletes the connection, shreds the psk file, shows the final network state.
set -u
SSID=robot-ap
PSK_FILE=${O12_PSK_FILE:-$HOME/.o12-robotap-psk}
REVERT_UNIT=o12-robotap-revert

sudo systemctl stop "$REVERT_UNIT.service" 2>/dev/null && echo "revert unit disarmed"
if nmcli con show 2>/dev/null | grep -q "^$SSID"; then
  sudo nmcli con down "$SSID" >/dev/null 2>&1
  sudo nmcli con del "$SSID" >/dev/null 2>&1
  echo "connection '$SSID' deleted"
else
  echo "no '$SSID' connection present"
fi
if [ -f "$PSK_FILE" ]; then
  dd if=/dev/urandom of="$PSK_FILE" bs=64 count=4 conv=notrunc 2>/dev/null
  rm -f "$PSK_FILE"
  echo "psk file shredded"
fi
echo "--- final state ---"
nmcli con show 2>/dev/null | head -5
ip -br addr 2>/dev/null | head -5
