#!/bin/sh
# v1-identity.sh — VM twin of the card's 00-identity.sh for V1 pre-flight.
# Runs ON THE GUEST (root), piped via run-v1.sh. Same fail-closed marker
# checks (same rootfs: c1ddc867), but busybox-safe WITHOUT pgrep/pidof and
# without card-only facts (bench IP). VM facts are INFO; markers are PASS/FAIL.
EV=${O12_EV:-/root/o12-ev}
mkdir -p "$EV" 2>/dev/null
pass=0 fail=0
ok()   { echo "PASS $1 ${2:-}"; pass=$((pass+1)); }
bad()  { echo "FAIL $1 ${2:-}"; fail=$((fail+1)); }
info() { echo "INFO $1 ${2:-}"; }

# --- VM facts (INFO) ---
m=$(uname -m)
case "$m" in i?86) m=i586 ;; esac
if [ "$m" = i586 ]; then ok arch "i586 (VM, TCG)"; else bad arch "want i586, got $m"; fi
bootid=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null)
info bootid "$bootid"
echo "$bootid" > "$EV/bootid" 2>/dev/null
info kernel "$(uname -r)"
info hostname "$(cat /proc/sys/kernel/hostname 2>/dev/null)"
info uptime-s "$(cut -d' ' -f1 /proc/uptime 2>/dev/null)"
info net "$(ip -4 -o addr 2>/dev/null | awk '{print $2, $4}' | head -2 | tr '\n' ';')"
info note "V1 pre-flight: rootfs provenance (c1ddc867) verified host-side in ~/vxo/source.txt by the runner; -snapshot overlay, DO NOT reboot (intro state lives only in this boot)"

# --- xo-kernel present (same image as the card) ---
if [ -x /usr/sbin/xo-kernel ]; then ok xo-kernel present; else bad xo-kernel "missing /usr/sbin/xo-kernel"; fi

# --- N17 patch markers (identical checks to the card's 00-identity.sh) ---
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
tdir=$(find /usr/share/sugar/activities -maxdepth 2 -name terminal.py 2>/dev/null | head -1)
[ -z "$tdir" ] && tdir=$(find /usr/share/activities -maxdepth 2 -name terminal.py 2>/dev/null | head -1)
[ -z "$tdir" ] && tdir=$(find /usr/lib/python3.14/site-packages -maxdepth 3 -name terminal.py -path '*erminal*' 2>/dev/null | head -1)
if [ -n "$tdir" ] && grep -qa read_file "$tdir" && ! grep -qa readfp "$tdir"; then
  ok marker-term0002 "read_file present, readfp absent ($tdir)"
else
  bad marker-term0002 "terminal.py check failed (found: ${tdir:-none})"
fi
if [ -s /usr/share/mime/mime.cache ]; then
  ok marker-n17-mime "/usr/share/mime/mime.cache present and non-empty"
else
  bad marker-n17-mime "mime.cache missing or empty"
fi

echo "RESULT v1-identity pass=$pass fail=$fail"
[ "$fail" -eq 0 ] || exit 1
exit 0