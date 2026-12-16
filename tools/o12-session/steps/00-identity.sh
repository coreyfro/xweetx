#!/bin/sh
# 00-identity.sh — D17 step 00: Rule-8 identity + N17 (c1ddc867) card markers.
# Runs ON THE CARD (root): ssh root@192.168.3.152 'sh -s' < 00-identity.sh
# FAIL-CLOSED per A-81: any required marker missing -> the card lane stops and
# one status line goes for the owner. Required: machine, xo-kernel, bench IP,
# the three patch markers (0007/0008/Terminal-0002) and the N17 mime cache.
# Everything else is INFO. BusyBox-safe (no bash/timeout/stat).
EV=${O12_EV:-/root/o12-ev}
mkdir -p "$EV" 2>/dev/null
pass=0 fail=0
ok()   { echo "PASS $1 ${2:-}"; pass=$((pass+1)); }
bad()  { echo "FAIL $1 ${2:-}"; fail=$((fail+1)); }
info() { echo "INFO $1 ${2:-}"; }

# --- Rule 8 (HERMES-START): machine identity ---
m=$(uname -m)
case "$m" in i?86) m=i586 ;; esac
if [ "$m" = i586 ]; then ok arch "i586"; else bad arch "want i586, got $m"; fi
if [ -x /usr/sbin/xo-kernel ]; then ok xo-kernel present; else bad xo-kernel "missing /usr/sbin/xo-kernel"; fi
if ip -4 -o addr 2>/dev/null | grep -q ' 192\.168\.3\.152/'; then
  ok bench-ip "192.168.3.152 present"
else
  bad bench-ip "192.168.3.152 NOT on any interface"
fi

# --- card facts ---
bootid=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null)
info bootid "$bootid"
echo "$bootid" > "$EV/bootid" 2>/dev/null
info kernel "$(uname -r)"
grep '^NAME=' /usr/lib/os-release 2>/dev/null | sed 's/^/INFO os-release /'
info mac "$(cat /sys/class/net/*/address 2>/dev/null | head -1)"
info dropbear "$(grep -a . /proc/1/cmdline 2>/dev/null | tr '\0' ' ' | cut -c1-60)"

# --- N17 patch markers (A-81 recipe, updated for c1ddc867) ---
SP=/usr/lib/python3.14/site-packages
net_pyc=$SP/jarabe/model/network.pyc
misc_pyc=$SP/jarabe/journal/misc.pyc
if [ -f "$net_pyc" ] && grep -qa SECRETS_TIMEOUT "$net_pyc"; then
  ok marker-0007 "SECRETS_TIMEOUT in jarabe/model/network.pyc"
else
  bad marker-0007 "SECRETS_TIMEOUT not found in $net_pyc"
fi
if [ -f "$misc_pyc" ] && grep -qa 'is still starting' "$misc_pyc"; then
  ok marker-0008 "'is still starting' in jarabe/journal/misc.pyc"
else
  bad marker-0008 "'is still starting' not found in $misc_pyc"
fi
# Terminal 0002: read_file in the activity's terminal.py (source ships for this
# activity; locate the dir rather than hard-coding the layout)
tdir=$(find /usr/share/sugar/activities -maxdepth 2 -name terminal.py 2>/dev/null | head -1)
[ -z "$tdir" ] && tdir=$(find /usr/share/activities -maxdepth 2 -name terminal.py 2>/dev/null | head -1)
[ -z "$tdir" ] && tdir=$(find /usr/lib/python3.14/site-packages -maxdepth 3 -name terminal.py -path '*erminal*' 2>/dev/null | head -1)
if [ -n "$tdir" ] && grep -qa read_file "$tdir" && ! grep -qa readfp "$tdir"; then
  ok marker-term0002 "read_file present, readfp absent ($tdir)"
else
  bad marker-term0002 "terminal.py check failed (found: ${tdir:-none})"
fi
# --- N17: shared-mime-info compiled cache (the Read fix) ---
if [ -s /usr/share/mime/mime.cache ]; then
  ok marker-n17-mime "/usr/share/mime/mime.cache present ($(wc -c < /usr/share/mime/mime.cache) bytes)"
else
  bad marker-n17-mime "/usr/share/mime/mime.cache missing or empty (this is the N17 fix; card may be the wrong image)"
fi

# --- session presence (needed by every later step) ---
if pidof sugar-session >/dev/null 2>&1 || ps | grep -q '[s]ugar-session'; then
  ok session "sugar-session running"
else
  info session "no sugar-session process seen (check before running steps 01+)"
fi

echo "RESULT 00-identity pass=$pass fail=$fail"
[ "$fail" -eq 0 ] || exit 1
exit 0
