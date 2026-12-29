#!/bin/bash
# D26 proof harness — OUTER (runs on smarty, host bash).
# Builds the client under test (the .mk's compile: sugar-activity3.c with the
# image toolchain), sets up Xvfb + a fresh D-Bus session, runs the proof body
# (d26-inner.sh) inside it, cleans up, and reports. Evidence lands in $EV.
#
# Usage: bash d26-proof.sh   (all paths derived below; override with env)
set -u

O="${O:-$HOME/Build/Apps/buildroot/output/xo1-v02chat}"
T="$O/target"
Q="$O/host/bin/qemu-i386"
CC="${CC:-$O/host/bin/i586-buildroot-linux-musl-gcc}"
OBJDUMP="${OBJDUMP:-$O/host/bin/i586-buildroot-linux-musl-objdump}"
SRC="${SRC:-$HOME/Build/Apps/xweetx/tools/wp13-zygote}"
RUN="${RUN:-$HOME/Build/Apps/scratch/d26-zygote}"
EV="$RUN/evidence-$(date +%Y%m%d-%H%M%S)"
BIN_DIR="$RUN/bin"
SHIM_DIR="$RUN/shim"
ACTS_DIR="$T/usr/share/sugar/activities"

fail() { echo "PRECONDITION-FAIL: $*" >&2; exit 3; }
[ -x "$Q" ]                 || fail "no qemu-i386 at $Q"
[ -x "$CC" ]                || fail "no toolchain gcc at $CC"
[ -x "$T/usr/bin/python3" ] || fail "no target python3 at $T/usr/bin/python3"
[ -d "$ACTS_DIR" ]          || fail "no activities dir at $ACTS_DIR"
[ -f "$SRC/zygote.py" ]     || fail "no zygote.py at $SRC/zygote.py"
[ -f "$SRC/sugar-activity3.c" ] || fail "no client source at $SRC/sugar-activity3.c"
[ -f "$SRC/sugar-activity3.py" ] || fail "no wrapper at $SRC/sugar-activity3.py"
[ -f "$SRC/d21-datastore-stub.py" ] || fail "no stub at $SRC/d21-datastore-stub.py"
[ -f "$SRC/d26-inner.sh" ]  || fail "no d26-inner.sh at $SRC/d26-inner.sh"
command -v Xvfb >/dev/null || fail "no Xvfb"
command -v dbus-run-session >/dev/null || fail "no dbus-run-session"
command -v xwininfo >/dev/null || fail "no xwininfo"
mkdir -p "$EV" "$RUN/home" "$RUN/sugar-home"

# ---------- build the client under test ----------
# Flags = buildroot's TARGET_CFLAGS expansion for this config
# (package/Makefile.in: CPPFLAGS + ABI + OPTIMIZATION + DEBUGGING + HARDENED;
# here ABI and HARDENED are empty, OPTIMIZATION=-O2 from BR2_OPTIMIZE_2,
# DEBUGGING=-g0). Verified byte-identical to a plain -O2 build: the client
# uses no stat/off_t, so the largefile defines change nothing. This is the
# same compile sugar-zygote.mk runs ($(TARGET_CC) $(TARGET_CFLAGS) -Wall),
# so the bytes proved here are the bytes the image ships (pre-strip).
echo "=== building the client under test with $CC"
mkdir -p "$BIN_DIR"
XFLAGS="-D_LARGEFILE_SOURCE -D_LARGEFILE64_SOURCE -D_FILE_OFFSET_BITS=64 -O2 -g0"
# shellcheck disable=SC2086
"$CC" $XFLAGS -Wall -o "$BIN_DIR/sugar-activity3" "$SRC/sugar-activity3.c" \
    || fail "cross-compile of sugar-activity3.c failed"
cp "$SRC/sugar-activity3.py" "$BIN_DIR/sugar-activity3.py"

# Verify: i386 ELF, no SSE (the card requires i586/no-SSE), deterministic.
"$OBJDUMP" -f "$BIN_DIR/sugar-activity3" > "$EV/build-info.txt" 2>&1 \
    || fail "objdump -f failed on the compiled client"
grep -q "architecture: i386" "$EV/build-info.txt" \
    || fail "compiled client is not i386: $(head -1 "$EV/build-info.txt")"
SSE=$("$OBJDUMP" -d "$BIN_DIR/sugar-activity3" | grep -cE 'xmm|%mm')
echo "SSE/3DNow-vector instruction count: $SSE" >> "$EV/build-info.txt"
[ "$SSE" = 0 ] || fail "compiled client contains SSE instructions ($SSE)"
# shellcheck disable=SC2086
"$CC" $XFLAGS -Wall -o "$EV/sugar-activity3.rebuild" "$SRC/sugar-activity3.c" \
    || fail "rebuild for the determinism check failed"
sha256sum "$SRC/sugar-activity3.c" "$BIN_DIR/sugar-activity3" \
    "$EV/sugar-activity3.rebuild" "$BIN_DIR/sugar-activity3.py" "$SRC/zygote.py" \
    >> "$EV/build-info.txt"
R1=$(sha256sum "$BIN_DIR/sugar-activity3" | cut -d' ' -f1)
R2=$(sha256sum "$EV/sugar-activity3.rebuild" | cut -d' ' -f1)
if [ "$R1" = "$R2" ]; then
    echo "determinism: PASS (two compiles, identical sha256 $R1)" >> "$EV/build-info.txt"
else
    fail "compile is not deterministic ($R1 vs $R2)"
fi
rm -f "$EV/sugar-activity3.rebuild"
echo "client built: $BIN_DIR/sugar-activity3 (sha256 $R1)"

# ---------- python3 shim for the fallback arm ----------
# The C client's miss path execs sugar-activity3.py ("#!/usr/bin/env python3")
# next to itself. Under qemu-user the host kernel cannot exec i386 binaries,
# so `env python3` would land on the HOST python (no sugar3). The shim below
# stands in for the image's /usr/bin/python3: argv/cwd/env/stdio pass through
# unchanged and it bridges to the target python3 under qemu. In the image the
# kernel's binfmt_script execs /usr/bin/python3 directly — same contract.
mkdir -p "$SHIM_DIR"
cat > "$SHIM_DIR/python3" <<EOF
#!/bin/sh
# D26 harness shim — see d26-proof.sh. Do not edit; regenerated per run.
exec "$Q" -cpu pentium2 -L "$T" "$T/usr/bin/python3" "\$@"
EOF
chmod +x "$SHIM_DIR/python3"

# Pick a free display (90-99) — never delete stale locks (cron-mode rule).
D=""
for n in 97 96 95 94 93 92 91 90 99 98; do
    if [ ! -e "/tmp/.X${n}-lock" ] && [ ! -e "/tmp/.X11-unix/X${n}" ]; then
        D=$n; break
    fi
done
[ -n "$D" ] || fail "no free display in 90-99"

echo "=== D26 proof: display :$D, evidence $EV"
Xvfb ":$D" -screen 0 1024x600x24 -nolisten tcp > "$EV/xvfb.log" 2>&1 &
XVFB_PID=$!
up=0
for _ in $(seq 1 40); do
    if [ -S "/tmp/.X11-unix/X${D}" ] && xwininfo -root -display ":$D" >/dev/null 2>&1; then
        up=1; break
    fi
    sleep 0.5
done
if [ "$up" != 1 ]; then
    echo "XVFB-FAIL: display :$D never came up" >&2
    kill "$XVFB_PID" 2>/dev/null
    exit 3
fi
echo "XVFB: up on :$D (pid $XVFB_PID)"

export O T Q SRC RUN EV
export D
export BIN_DIR SHIM_DIR
export CLIENT_BIN="$BIN_DIR/sugar-activity3"
dbus-run-session -- bash "$SRC/d26-inner.sh" > "$EV/proof.log" 2>&1
RC=$?

kill "$XVFB_PID" 2>/dev/null
wait "$XVFB_PID" 2>/dev/null

echo "=== proof rc=$RC; summary:"
grep -E "^PROOF:|^MARKER|VERDICT" "$EV/proof.log" 2>/dev/null | tail -60
echo "=== evidence: $EV"
exit $RC