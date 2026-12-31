#!/bin/sh
# D112 test harness for usb-net-watch.sh.
#
# Exercises the watcher's DECISION logic against a fake sysfs tree under /tmp --
# no real hardware is touched, no root needed. Verifies: interface discovery,
# the "had carrier, now down >= DOWN_SECS" trigger, the no-false-trigger case
# (cable never up), the <60 s debounce, the per-hour rate limit, the attempt
# cooldown, and that the action resets the whole USB DEVICE (2-2) through
# drivers/usb -- not the interface -- keeping the name, and re-binds a card
# that vanished instead of waiting forever (A-393).
#
# The real-hardware proof (a VM USB NIC taken away and given back, then .152) is
# the task's next step; this harness proves the logic that drives it.
#
# Run:  sh tools/d112/test-usb-net-watch.sh
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
WATCH="$HERE/usb-net-watch.sh"
ROOT=$(mktemp -d /tmp/d112test.XXXXXX)
SYS="$ROOT/sys"
STATE="$ROOT/state"
LOG="$ROOT/watch.log"
export USBNETWATCH_SYSROOT="$SYS" USBNETWATCH_STATE="$STATE" USBNETWATCH_LOG="$LOG" USBNETWATCH_SEEN="$ROOT/seen"

GOOD=0 FAIL=0
ok()   { GOOD=$((GOOD+1)); echo "  PASS: $1"; }
bad()  { FAIL=$((FAIL+1)); echo "  FAIL: $1"; }
check(){ # check <desc> <expected-substring> <actual>
    case "$3" in *"$2"*) ok "$1";; *) bad "$1 (expected '$2', got: $3)";; esac
}

# --- build the fake sysfs tree ----------------------------------------------
mkdir -p "$SYS/class/net/asixtest0" "$SYS/usbdev/2-2:1.0" "$SYS/driver/asix" \
         "$SYS/bus/usb/drivers/asix" "$SYS/bus/usb/drivers/usb"
ln -sfn "$SYS/usbdev/2-2:1.0"      "$SYS/class/net/asixtest0/device"
ln -sfn "$SYS/driver/asix"         "$SYS/usbdev/2-2:1.0/driver"
: > "$SYS/bus/usb/drivers/asix/unbind"
: > "$SYS/bus/usb/drivers/asix/bind"
: > "$SYS/bus/usb/drivers/usb/unbind"
: > "$SYS/bus/usb/drivers/usb/bind"
set_carrier(){ echo "$1" > "$SYS/class/net/asixtest0/carrier"; }
set_state(){ # key value
    printf '%s=%s\n' "$1" "$2" >> "$STATE"
}
reset_state(){ : > "$STATE"; }
NOW=$(date +%s)

echo "== T1 --show discovers the fake asix NIC =="
set_carrier 1; reset_state
out=$(sh "$WATCH" --show 2>&1)
check "T1 iface"   "iface=asixtest0" "$out"
check "T1 driver"  "driver=asix"     "$out"
check "T1 usbif"   "usbif=2-2:1.0"   "$out"
check "T1 carrier" "carrier=1"       "$out"

echo "== T2 healthy NIC => no action, LAST_UP recorded =="
set_carrier 1; reset_state
out=$(sh "$WATCH" --check-once 2>&1)
check "T2 no-action" "healthy/no-action" "$out"
lu=$(awk -F= '$1=="LAST_UP"{print $2}' "$STATE")
[ -n "$lu" ] && [ "$lu" != "0" ] && ok "T2 LAST_UP recorded" || bad "T2 LAST_UP recorded (got '$lu')"

echo "== T3 had carrier, down 120s => WOULD act (dry-run) =="
set_carrier 0; reset_state
set_state LAST_UP $((NOW-300)); set_state DOWN_SINCE $((NOW-120))
out=$(sh "$WATCH" --dry-run 2>&1)
check "T3 would-act" "would-act" "$out"
check "T3 log line"  "WOULD unbind/bind" "$(cat "$LOG" 2>/dev/null)"

echo "== T4 cable never had carrier => NO false trigger =="
set_carrier 0; reset_state; rm -f "$ROOT/seen"
set_state DOWN_SINCE $((NOW-120))   # LAST_UP absent => 0
out=$(sh "$WATCH" --check-once 2>&1)
check "T4 no-action" "healthy/no-action" "$out"

echo "== T5 down only 30s (< DOWN_SECS) => debounce, no action =="
set_carrier 0; reset_state
set_state LAST_UP $((NOW-60)); set_state DOWN_SINCE $((NOW-30))
out=$(sh "$WATCH" --check-once 2>&1)
check "T5 no-action" "healthy/no-action" "$out"

echo "== T6 3 attempts in last hour => RATE-LIMITED =="
set_carrier 0; reset_state
set_state LAST_UP $((NOW-300)); set_state DOWN_SINCE $((NOW-120))
set_state ATTEMPTS "$((NOW-60)) $((NOW-120)) $((NOW-1800))"
out=$(sh "$WATCH" --check-once 2>&1)
check "T6 rate-limited" "rate-limited" "$out"
check "T6 log line"     "RATE-LIMITED" "$(cat "$LOG" 2>/dev/null)"

echo "== T7 condition met, under limit => ACTS: resets the USB DEVICE via drivers/usb =="
set_carrier 0; reset_state
set_state LAST_UP $((NOW-300)); set_state DOWN_SINCE $((NOW-120))
out=$(sh "$WATCH" --check-once 2>&1)
check "T7 acted" "acted" "$out"
check "T7 unbind wrote device" "2-2" "$(cat "$SYS/bus/usb/drivers/usb/unbind")"
check "T7 bind wrote device"   "2-2" "$(cat "$SYS/bus/usb/drivers/usb/bind")"
check "T7 TRIGGER log" "TRIGGER" "$(cat "$LOG" 2>/dev/null)"

echo "== T8 immediately after => cooldown suppresses a second attempt =="
out=$(sh "$WATCH" --check-once 2>&1)
check "T8 suppressed" "healthy/no-action" "$out"
n=$(grep -c "TRIGGER" "$LOG" 2>/dev/null)
[ "$n" = "1" ] && ok "T8 only one TRIGGER logged" || bad "T8 only one TRIGGER logged (got $n)"

echo "== T9 device name kept in state before the reset (A-393 §2b) =="
ud=$(awk -F= '$1=="USBDEV"{print $2}' "$STATE" | tail -1)
[ "$ud" = "2-2" ] && ok "T9 USBDEV kept (2-2)" || bad "T9 USBDEV kept (got '$ud')"

echo "== T10 NIC gone but device remembered => re-bind, not wait forever (A-393 §2b) =="
reset_state
set_state USBDEV "2-2"; set_state USBIF "asixtest0"
rm -rf "$SYS/class/net/asixtest0"          # the interface vanished after the reset
: > "$SYS/bus/usb/drivers/usb/bind"
out=$(sh "$WATCH" --check-once 2>&1)
check "T10 re-bound" "re-bound" "$out"
check "T10 bind wrote device" "2-2" "$(cat "$SYS/bus/usb/drivers/usb/bind")"

echo "== T11 no carrier since the start, but on an earlier one => acts, three times per start =="
mkdir -p "$SYS/class/net/asixtest0"; ln -sfn "$SYS/usbdev/2-2:1.0" "$SYS/class/net/asixtest0/device"
set_carrier 0; reset_state; : > "$ROOT/seen"
set_state DOWN_SINCE $((NOW-120))
out=$(sh "$WATCH" --dry-run 2>&1);    check "T11 would act" "would-act" "$out"
out=$(sh "$WATCH" --dry-run 2>&1);    check "T11 dry run counts nothing" "would-act" "$out"
set_state BOOT_TRIED 3
out=$(sh "$WATCH" --check-once 2>&1); check "T11 not a fourth time" "healthy/no-action" "$out"

echo "== T12 the adapter is there, its network card never came => resets the adapter =="
rm -rf "$SYS/class/net/asixtest0"; reset_state
mkdir -p "$SYS/bus/usb/devices/2-2"; echo 05ac > "$SYS/bus/usb/devices/2-2/idVendor"; echo 1402 > "$SYS/bus/usb/devices/2-2/idProduct"
: > "$SYS/bus/usb/drivers/usb/unbind"
out=$(sh "$WATCH" --check-once 2>&1); check "T12 reset" "re-bound usb device 2-2" "$out"
check "T12 unbind wrote device" "2-2" "$(cat "$SYS/bus/usb/drivers/usb/unbind")"
echo 0220 > "$SYS/bus/usb/devices/2-2/idProduct"    # an Apple keyboard
out=$(sh "$WATCH" --check-once 2>&1); check "T12 other USB devices left alone" "no asix-handled" "$out"

echo
echo "PASS=$GOOD FAIL=$FAIL  (fake tree: $ROOT)"
[ "$FAIL" = "0" ] && { rm -rf "$ROOT"; echo "ALL PASS"; exit 0; } || { echo "tree kept for inspection: $ROOT"; exit 1; }