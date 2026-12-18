#!/bin/sh
# d35-inject.sh — inject the D35 instrumentation into the vxo rootfs COPY
# (throwaway; the source image is never touched). Run with the VM STOPPED,
# AFTER a vxo.sh start has made the copy + done the standard injection
# (sshkeys + display shim). Idempotent: every write is rm+write+stat-verify
# (the vxo.sh dwrite pattern). Files come from ~/d35-inject/.
set -eu
DBFS=/sbin/debugfs
# D40: D35_IMG/D35_SRC overrides keep the default paths but let the harness
# instrument a copy under a different VXO_DIR (default behaviour unchanged).
IMG=${D35_IMG:-$HOME/vxo/rootfs.img}
SRC=${D35_SRC:-$HOME/d35-inject}
[ -f "$IMG" ] || { echo "FAIL: no $IMG (start vxo.sh once first)"; exit 1; }
for f in d35-mark d35-watch.py d35-rcS d35-vxo-session; do
    [ -f "$SRC/$f" ] || { echo "FAIL: missing $SRC/$f"; exit 1; }
done

T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT

dwrite() { # dwrite LOCAL REMOTE — overwrite-safe debugfs write + verify
    "$DBFS" -w -R "rm $2" "$IMG" >/dev/null 2>&1 || true
    "$DBFS" -w -R "write $1 $2" "$IMG" >/dev/null 2>&1 || { echo "FAIL: write $2"; exit 1; }
}
sif() { "$DBFS" -w -R "sif $2 mode $1" "$IMG" >/dev/null; }
verify() { # verify REMOTE EXPECTED_MODE_SUBSTR
    "$DBFS" -R "stat $1" "$IMG" 2>/dev/null | grep -q "Mode:.*$2" || { echo "FAIL: verify $1"; exit 1; }
}

cp "$SRC/d35-mark"        "$T/d35-mark"
cp "$SRC/d35-watch.py"    "$T/d35-watch.py"
cp "$SRC/d35-rcS"         "$T/d35-rcS"
cp "$SRC/d35-vxo-session" "$T/d35-vxo-session"
sh -n "$T/d35-mark" "$T/d35-rcS" "$T/d35-vxo-session" || { echo "FAIL: sh -n"; exit 1; }
python3 -c "import ast,sys; ast.parse(open('$T/d35-watch.py').read())" || { echo "FAIL: py syntax"; exit 1; }

dwrite "$T/d35-mark"        /usr/bin/d35-mark;        sif 0100755 /usr/bin/d35-mark;        verify /usr/bin/d35-mark 0755
dwrite "$T/d35-watch.py"    /usr/bin/d35-watch.py;    sif 0100644 /usr/bin/d35-watch.py;    verify /usr/bin/d35-watch.py 0644
dwrite "$T/d35-rcS"         /etc/init.d/rcS;          sif 0100755 /etc/init.d/rcS;          verify /etc/init.d/rcS 0755
dwrite "$T/d35-vxo-session" /usr/bin/vxo-session;     sif 0100755 /usr/bin/vxo-session;     verify /usr/bin/vxo-session 0755

# inittab: PREPEND the INIT-START marker (read-modify-write: zero transcription risk)
"$DBFS" -R "cat /etc/inittab" "$IMG" > "$T/inittab.orig" 2>/dev/null
[ -s "$T/inittab.orig" ] || { echo "FAIL: could not read inittab"; exit 1; }
grep -q "d35-mark INIT-START" "$T/inittab.orig" && echo "inittab already injected" || {
    { echo '::sysinit:/usr/bin/d35-mark INIT-START'; cat "$T/inittab.orig"; } > "$T/inittab.new"
    dwrite "$T/inittab.new" /etc/inittab; sif 0100644 /etc/inittab; verify /etc/inittab 0644
}
# verify the prepend landed
"$DBFS" -R "cat /etc/inittab" "$IMG" 2>/dev/null | head -2 | grep -q "INIT-START" \
    && echo "inittab INIT-START verified" || { echo "FAIL: inittab prepend not visible"; exit 1; }
echo "D35 INJECT DONE"