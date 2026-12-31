#!/bin/sh
# D112 -- keep the bench XO-1's (.152) USB Ethernet up by itself.
#
# The failure (k44 report, a376 report, dmesg on .152): the USB-Ethernet adapter
# hangs. The asix driver's register read/write times out (-110, ETIMEDOUT), the PHY
# link check fails, and the interface goes Link Down -- but the USB device stays
# enumerated, so nothing re-probes it and the machine sits offline until a hand
# replugs it. Seen 12-20, 12-27 and 12-28 21:39 PST (~12 h offline).
#
# The cure (A-347, proven twice by the owner's replug): unbind and re-bind the USB
# device's interface from its driver. This watcher does that automatically:
#
#   trigger : the wired NIC had carrier, and has now had none for DOWN_SECS
#             (60 s by default). A -110 in the kernel log is logged as evidence.
#   action  : echo <usbif> > .../drivers/<drv>/unbind ; sleep 1 ; .../bind
#   at boot : no carrier since the start, but there was one on an earlier start
#             (12-31), or the adapter is there without a network card: the same
#             cure, at most BOOT_TRIES times per start.
#   limit   : at most MAX_PER_HOUR attempts an hour, spaced ATTEMPT_COOLDOWN apart.
#   logging : one line per decision to /var/log/usb-net-watch.log + syslog.
#
# NOT for Wi-Fi (wlp0s15f5u1). Only the asix-handled wired NIC is touched.
#
# BusyBox sh on the XO: no bash, no timeout, no stat. POSIX sh only.
#
# Usage:
#   usb-net-watch.sh --daemon          run forever (what init.d starts)
#   usb-net-watch.sh --check-once      one evaluation, print the decision, exit 0
#   usb-net-watch.sh --dry-run         evaluate; report what it WOULD do; no action
#   usb-net-watch.sh --show            print the discovered interface + state
#
# Install: tools/d112/install-d112.sh (copies this to .152, keeps any replaced
# file as .orig, adds an init.d hook). Source of truth lives in this repo.

PROG="usb-net-watch"
DOWN_SECS=60              # no-carrier must persist this long before acting
MAX_PER_HOUR=3            # rate limit: attempts in any 60-minute window
ATTEMPT_COOLDOWN=180      # min seconds between two attempts
BOOT_TRIES=3              # cures per start while there was no carrier at all yet
# The adapters we look after: .152 has Apple's, with an ASIX chip inside
ADAPTERS="${USBNETWATCH_ADAPTERS:-05ac:1402 0b95:7720 0b95:772a 0b95:772b}"
DRIVER="${USBNETWATCH_DRIVER:-asix}"    # another one only for tests on a VM
CHECK_SECS=15             # poll interval in --daemon mode
LOG="${USBNETWATCH_LOG:-/var/log/usb-net-watch.log}"
STATE="${USBNETWATCH_STATE:-/run/usb-net-watch.state}"
SEEN="${USBNETWATCH_SEEN:-/var/lib/usb-net-watch.seen}"  # survives a restart
IFACE=""                  # discovered at runtime
DRYRUN=0                  # set by --dry-run
# Sysfs root; overridable only so the trigger logic can be exercised against a
# fake tree in tests. Default is the real sysfs and nothing else sets it.
SYSROOT="${USBNETWATCH_SYSROOT:-/sys}"

# ---- helpers ---------------------------------------------------------------

log() {
    # One line. To the log file and, if present, syslog. Never fatal.
    line="$1  [pid $$]"
    printf '%s %s\n' "$(date '+%Y-%m-%dT%H:%M:%S%z' 2>/dev/null)" "$line" \
        >> "$LOG" 2>/dev/null
    if command -v logger >/dev/null 2>&1; then
        logger -t "$PROG" "$line" 2>/dev/null
    fi
    return 0
}

find_iface() {
    # The wired NIC handled by the asix driver. Discovered, never hardcoded:
    # the USB bus/port (and so the sysfs path) changes between boots.
    for n in $SYSROOT/class/net/*; do
        name=$(basename "$n")
        [ "$name" = "lo" ] && continue
        drv=$(basename "$(readlink -f "$n/device/driver" 2>/dev/null)" 2>/dev/null)
        if [ "$drv" = "$DRIVER" ]; then
            printf '%s' "$name"
            return 0
        fi
    done
    return 1
}

drv_of()  { basename "$(readlink -f "$SYSROOT/class/net/$1/device/driver" 2>/dev/null)" 2>/dev/null; }
usbif_of(){ basename "$(readlink -f "$SYSROOT/class/net/$1/device" 2>/dev/null)" 2>/dev/null; }

carrier() {
    # 1 = carrier present, 0 = none/unknown. Missing file => 0.
    c=$(cat "$SYSROOT/class/net/$1/carrier" 2>/dev/null)
    [ "$c" = "1" ] && printf '1' || printf '0'
}

# State: simple KEY=value file. sread/writes rewrite the whole file (busybox-safe,
# no associative arrays, no bash).
sread() {  # sread KEY -> value, or 0 if absent
    [ -f "$STATE" ] || { printf '0'; return; }
    awk -F= -v k="$1" '$1==k{v=$2} END{print (v==""?"0":v)}' "$STATE" 2>/dev/null
}

writes() {  # writes KEY value
    k="$1"; v="$2"; tmp="$STATE.tmp.$$"; : > "$tmp"
    if [ -f "$STATE" ]; then
        while IFS='=' read -r ek ev; do
            [ -z "$ek" ] && continue
            [ "$ek" = "$k" ] && continue
            printf '%s=%s\n' "$ek" "$ev" >> "$tmp"
        done < "$STATE"
    fi
    printf '%s=%s\n' "$k" "$v" >> "$tmp"
    mv "$tmp" "$STATE" 2>/dev/null
}

now() { date +%s 2>/dev/null || echo 0; }

attempts_last_hour() {
    t_now=$(now); cnt=0
    for t in $(sread ATTEMPTS); do
        [ "$t" -gt $((t_now - 3600)) ] 2>/dev/null && cnt=$((cnt + 1))
    done
    printf '%s' "$cnt"
}

prune_attempts() {
    t_now=$(now); out=""
    for t in $(sread ATTEMPTS); do
        [ "$t" -gt $((t_now - 3600)) ] 2>/dev/null && out="$out $t"
    done
    writes ATTEMPTS "${out# }"
}

# ---- the action ------------------------------------------------------------

recover() {
    # Reset the USB DEVICE -- not the interface -- by unbind/bind on the usb bus
    # driver. That is the cure that worked by hand on 12-28 (A-393): resetting the
    # asix interface (2-2:1.0) just times out again; the whole-device reset (2-2)
    # through drivers/usb does not. Returns 0 if issued.
    usbif=$(usbif_of "$IFACE"); usbdev=${usbif%%:*}
    [ -n "$usbif" ] && [ -n "$usbdev" ] || { log "recover: no interface/device for $IFACE"; return 1; }
    if [ "$DRYRUN" = "1" ]; then
        log "DRY-RUN: would unbind/bind usb device $usbdev (iface $usbif) via drivers/usb"
        return 0
    fi
    # Keep the name BEFORE unbinding: the device reset makes the net interface
    # disappear, and find_iface alone would then never bring it back (A-393 §2b).
    writes USBDEV "$usbdev"; writes USBIF "$IFACE"
    printf '%s' "$usbdev" > "$SYSROOT/bus/usb/drivers/usb/unbind" 2>/dev/null
    sleep 3
    printf '%s' "$usbdev" > "$SYSROOT/bus/usb/drivers/usb/bind" 2>/dev/null
    return 0
}

rebind_stuck() {
    # The net interface is gone but we reset its device earlier: bind it back now
    # instead of waiting forever for a card that is one bind away (A-393 §2b).
    # Prints the device re-bound (or that WOULD be), or nothing if there is no
    # remembered device (genuinely no NIC). Returns 1 in that last case.
    usbdev=$(sread USBDEV)
    if [ -z "$usbdev" ] || [ "$usbdev" = "0" ]; then
        usbdev=$(adapter_without_card) && another_boot_try || return 1
        if [ "$DRYRUN" != "1" ]; then
            printf '%s' "$usbdev" > "$SYSROOT/bus/usb/drivers/usb/unbind" 2>/dev/null
            sleep 3
        fi
    fi
    if [ "$DRYRUN" != "1" ]; then
        printf '%s' "$usbdev" > "$SYSROOT/bus/usb/drivers/usb/bind" 2>/dev/null
    fi
    printf '%s' "$usbdev"
}

verify_up() {
    # Wait up to ~16 s for carrier to come back; print 1 if it did.
    [ "$DRYRUN" = "1" ] && { printf '1'; return; }
    i=0
    while [ "$i" -lt 8 ]; do
        [ "$(carrier "$IFACE")" = "1" ] && { printf '1'; return; }
        sleep 2; i=$((i + 1))
    done
    printf '0'
}

another_boot_try() {  # 0 while this start still has a try left; counts it
    n=$(sread BOOT_TRIED)
    [ "$n" -lt "$BOOT_TRIES" ] || return 1
    [ "$DRYRUN" = "1" ] || writes BOOT_TRIED $((n + 1))
}

adapter_without_card() {  # the USB device of an adapter whose driver gave up
    for v in "$SYSROOT"/bus/usb/devices/*/idVendor; do
        dev=$(dirname "$v")
        id=$(cat "$v" 2>/dev/null):$(cat "$dev/idProduct" 2>/dev/null)
        case " $ADAPTERS " in *" $id "*) basename "$dev"; return 0 ;; esac
    done
    return 1
}

# ---- one evaluation --------------------------------------------------------
# Returns: 0 = healthy/no action, 1 = acted (or would act), 2 = rate-limited.

evaluate() {
    t_now=$(now)
    c=$(carrier "$IFACE")

    if [ "$c" = "1" ]; then
        [ "$DRYRUN" = "1" ] || {
            writes LAST_UP "$t_now"; writes DOWN_SINCE 0
            [ -e "$SEEN" ] || { mkdir -p "$(dirname "$SEEN")"; : > "$SEEN"; } 2>/dev/null
        }
        return 0
    fi

    # carrier is 0
    ds=$(sread DOWN_SINCE)
    if [ "$ds" = "0" ]; then
        [ "$DRYRUN" = "1" ] || { writes DOWN_SINCE "$t_now"; ds="$t_now"; }
        ds="$t_now"   # in dry-run, evaluate against "just went down" => not yet
    fi

    lu=$(sread LAST_UP)
    # No carrier on this start and none ever: there may be no cable at all.
    [ "$lu" = "0" ] && [ ! -e "$SEEN" ] && return 0

    [ $((t_now - ds)) -lt "$DOWN_SECS" ] && return 0   # not persistent enough

    # Condition met: had carrier, down >= DOWN_SECS.
    ev=""
    if command -v dmesg >/dev/null 2>&1 && dmesg 2>/dev/null | tail -40 | grep -q -- "-110"; then
        ev=" (kernel log shows -110)"
    fi

    if [ "$DRYRUN" = "1" ]; then
        log "DRY-RUN: $IFACE had carrier, none for >=${DOWN_SECS}s$ev -- WOULD unbind/bind"
        return 1
    fi

    prune_attempts
    cnt=$(attempts_last_hour)
    if [ "$cnt" -ge "$MAX_PER_HOUR" ]; then
        log "RATE-LIMITED: $IFACE down >=${DOWN_SECS}s but $cnt attempts in last hour (max $MAX_PER_HOUR); leaving it for a hand"
        return 2
    fi
    la=$(sread LAST_ATTEMPT)
    if [ "$la" != "0" ] && [ $((t_now - la)) -lt "$ATTEMPT_COOLDOWN" ]; then
        return 0   # cooldown; try again next tick
    fi
    [ "$lu" != "0" ] || another_boot_try || return 0

    log "TRIGGER: $IFACE had carrier, none for >=${DOWN_SECS}s$ev -- unbind/bind"
    recover || { log "TRIGGER: recover failed for $IFACE"; return 1; }
    writes LAST_ATTEMPT "$t_now"
    a=$(sread ATTEMPTS); writes ATTEMPTS "${a:+$a }$t_now"

    if [ "$(verify_up)" = "1" ]; then
        log "RESULT: $IFACE recovered (carrier back after unbind/bind)"
    else
        log "RESULT: $IFACE still down after unbind/bind -- may need a USB reset or a hand"
    fi
    return 1
}

# ---- modes -----------------------------------------------------------------

show() {
    IFACE=$(find_iface) || { printf 'no asix-handled wired NIC found\n'; return 1; }
    printf 'iface=%s driver=%s usbif=%s carrier=%s\n' \
        "$IFACE" "$(drv_of "$IFACE")" "$(usbif_of "$IFACE")" "$(carrier "$IFACE")"
    printf 'state: LAST_UP=%s DOWN_SINCE=%s LAST_ATTEMPT=%s ATTEMPTS=[%s]\n' \
        "$(sread LAST_UP)" "$(sread DOWN_SINCE)" "$(sread LAST_ATTEMPT)" "$(sread ATTEMPTS)"
}

check_once() {
    IFACE=$(find_iface)
    if [ -z "$IFACE" ]; then
        dev=$(rebind_stuck)
        if [ -n "$dev" ]; then
            [ "$DRYRUN" = "1" ] && echo "NIC gone, would re-bind usb device $dev" \
                                || echo "re-bound usb device $dev (NIC was gone)"
            return 1
        fi
        echo "no asix-handled wired NIC found"; return 1
    fi
    evaluate; rc=$?
    case "$rc" in
        0) echo "healthy/no-action (iface=$IFACE carrier=$(carrier "$IFACE"))" ;;
        1) echo "$([ "$DRYRUN" = 1 ] && echo 'would-act' || echo acted) (iface=$IFACE)" ;;
        2) echo "rate-limited (iface=$IFACE)" ;;
    esac
    return 0
}

daemon() {
    log "daemon start (DOWN_SECS=$DOWN_SECS MAX_PER_HOUR=$MAX_PER_HOUR CHECK_SECS=$CHECK_SECS)"
    while :; do
        IFACE=$(find_iface)
        if [ -z "$IFACE" ]; then
            # The net interface is gone. If we reset its device earlier, bind it
            # back now rather than wait forever (A-393 §2b); otherwise announce
            # the no-NIC case ONCE until it changes, not every 30 s (A-393 §2c).
            dev=$(rebind_stuck)
            if [ -n "$dev" ]; then
                [ "$(sread RETRY_LOGGED)" = "1" ] || { log "RETRY-BIND: iface gone, re-bound usb device $dev"; writes RETRY_LOGGED 1; }
            elif [ "$(sread NO_NIC_LOGGED)" != "1" ]; then
                log "no asix-handled wired NIC present; retrying"
                writes NO_NIC_LOGGED 1
            fi
            sleep 30; continue
        fi
        if [ "$(sread NO_NIC_LOGGED)" = "1" ] || [ "$(sread RETRY_LOGGED)" = "1" ]; then
            writes NO_NIC_LOGGED 0; writes RETRY_LOGGED 0
            log "asix NIC present again (iface=$IFACE)"
        fi
        evaluate >/dev/null 2>&1
        sleep "$CHECK_SECS"
    done
}

case "$1" in
    --daemon)     daemon ;;
    --check-once) check_once ;;
    --dry-run)    DRYRUN=1; check_once ;;
    --show)       show ;;
    *) echo "usage: $0 --daemon|--check-once|--dry-run|--show"; exit 2 ;;
esac