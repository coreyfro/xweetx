#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# xo-smoke.sh EXPECTED_ARCH -- quick health check of a running XO, one key=value per line.
# Read-only. Run it ON the XO, normally piped over SSH by tools/kernel-ab.sh:
#     ssh root@XO 'sh -s -- i586' < tools/xo-smoke.sh
# BusyBox-compatible. Every value is a short token, so results from different kernels line up.
want=${1:?expected uname -m: i586 or armv7l}
m=$(uname -m)
case "$m" in i?86) m=i586 ;; esac
[ "$m" = "$want" ] || { echo "identity=WRONG-MACHINE($m)"; exit 3; }
echo "identity=ok"
echo "kernel=$(uname -r)"

# Boot timing, in seconds since the kernel started
echo "uptime_s=$(cut -d' ' -f1 /proc/uptime)"
init=$(dmesg | sed -n 's/^\[ *\([0-9.]*\)\] Run \/sbin\/init.*/\1/p' | head -1)
echo "init_s=${init:-?}"
hz=$(getconf CLK_TCK 2>/dev/null || echo 100)
p=$(pidof dropbear | awk '{print $NF}')
if [ -n "$p" ]; then
  echo "sshd_up_s=$(awk -v hz="$hz" '{printf "%.1f", $22/hz}' "/proc/$p/stat")"
else
  echo "sshd_up_s=?"
fi

# Kernel log: lines at error level or worse
echo "dmesg_errors=$(dmesg -r 2>/dev/null | grep -c '^<[0-3]>')"

# Services
missing=""
for s in dropbear dbus-daemon NetworkManager chronyd crond; do pidof "$s" >/dev/null || missing="$missing,$s"; done
echo "services_missing=${missing#,}"
[ -z "$missing" ] && echo "services=ok" || echo "services=MISSING"

# Drivers that matter on these machines
mods=$(cut -d' ' -f1 /proc/modules)
has() { echo "$mods" | grep -qx "$1" && echo yes || echo no; }
echo "mod_olpc_dcon=$(has olpc_dcon)"
if [ "$m" = i586 ]; then
  echo "mod_usb8xxx=$(has usb8xxx)"
  grep -qi 'hgpk\|OLPC.*touchpad' /proc/bus/input/devices && echo "touchpad=yes" || echo "touchpad=no"
else
  echo "mod_mwifiex=$(has mwifiex_sdio)"
fi
[ -e /sys/class/backlight/dcon-bl ] && echo "backlight=yes" || echo "backlight=no"
ls /sys/class/net | grep -q '^wl' && echo "wifi_if=yes" || echo "wifi_if=no"

# Network and time
gw=$(ip route 2>/dev/null | awk '/^default/ {print $3; exit}')
echo "default_route=${gw:-none}"
if [ -n "$gw" ] && ping -c 1 -W 2 "$gw" >/dev/null 2>&1; then echo "gateway_ping=ok"; else echo "gateway_ping=FAIL"; fi
echo "year=$(date +%Y)"
chronyc tracking 2>/dev/null | grep -q 'Leap status *: Normal' && echo "time_sync=ok" || echo "time_sync=no"

# Memory and a tiny CPU-bound timing (Python 2 start-up, 5 runs)
echo "mem_available_kb=$(awk '/MemAvailable/ {print $2}' /proc/meminfo)"
if command -v python2 >/dev/null 2>&1; then
  a=$(cut -d' ' -f1 /proc/uptime)
  for i in 1 2 3 4 5; do python2 -c pass; done
  b=$(cut -d' ' -f1 /proc/uptime)
  echo "py2_start_x5_s=$(awk -v a="$a" -v b="$b" 'BEGIN {printf "%.2f", b-a}')"
else
  echo "py2_start_x5_s=n/a"
fi
