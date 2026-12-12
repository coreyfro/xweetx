#!/bin/bash
# m2_stock_run.sh — Instruction 39, item 4 (completed per architect note A-1).
# Pi-side M2 measurement runner for stock Sugar sessions: xo-sugar-chroot rehearsals
# on .152 (trees stock113/stock1311/modern) AND the real stock XOs over SSH (M2a/M2b).
#
# Method (A-1, verified live on stock1311 2026-12-11 — report §4d):
#   launch = sugar-launch <bundle> via D-Bus (deployed helper /root/m2-sl.sh injects
#   the SUGAR_VERSION/SUGAR_BUNDLE_ID/SUGAR_BUNDLE_VERSION env vars that sugar3's
#   activityfactory.get_environment() omits — Paint's telemetry KeyErrors without
#   them — and runs detached as uid 1000 with the session's DISPLAY/DBUS).
#   5a = first xwdump line with bun=<bundle>; 5b = first line with map=viewable.
#   stop = toolbar click at RUNTIME-supplied coords, verified by window-gone poll
#   (i38_waitgone.py when staged, pipe-only xwdump scan otherwise).
#   Icon positions are NEVER hardcoded: click mode (--click bundle=x,y) is the
#   optional check; positions come from a runtime xwd frame (architect a90175f).
#
# Hard rule (stock devices): NOTHING written to internal storage. Tools are piped
# over SSH (stdin) whenever possible; staging happens ONLY in /tmp-if-tmpfs on real
# stock devices, or /root on our own test card (rehearsal). Shots come back on
# stdout (xwd piped), never stored on-device unless tmpfs. No installs, no edits.
# For M2a (stock 883 on .152's NAND, card pulled): NO tools run at all — that run
# is measured by the bench camera (Instruction 40); this script covers M2b and the
# chroot rehearsals.
#
# Usage: m2_stock_run.sh <host> <tree|native> [bundles...] [options]
#   <host>        SSH target (rehearsal: root@192.168.3.152 -> pass 192.168.3.152)
#   <tree|native> stock113 | stock1311 | modern  (chroot trees on .152)
#                 native  = tools run on the stock device's own python (M2b .65)
#   bundles...    space-separated bundle ids (e.g. org.laptop.Calculate org.laptop.Oficina)
# Options:
#   --stop-x N --stop-y N   toolbar STOP coords, valid ONLY with an activity focused
#                           (boot-specific; discover from an xwd frame at run time).
#                           Without them: launches are measured but NOT stopped (WARN).
#   --click BUNDLE=X,Y      click mode for that bundle (ring-icon click via click.py,
#                           same poll loop); repeatable. Optional A-1 cross-check.
#   --keyring-cancel X,Y    auto-click the keyring dialog's Cancel IF detected
#                           (rehearsal values: stock1311 777,277). Cancel ONLY —
#                           never type a password (RULES THAT BITE / A-1).
#   --ssh-user U            native-mode session user for the launcher (default olpc)
#   --sugar-version V       SUGAR_VERSION for the launcher (default per tree:
#                           stock1311=0.112 stock113=0.94.1 modern=native probe)
#   --timeout N             per-bundle window timeout seconds (default 120)
#   --dry                   print every command; execute nothing with side effects
#                           (read-only device probes + session discovery still run)
#   --out DIR               artifacts dir (default ~/Build/Apps/artifacts/m2-stock/runs/<host>-<tree>-<UTCstamp>)
# Exit: 0 = all bundles measured+stopped ok; 1 = a stage failed; 2 = partial (timeouts/still-present logged).
set -u

HOST=""; TREE=""; BUNDLES=(); STOPX=""; STOPTY=""; CLICKS=(); KRC=""; SV=""; TIMEOUT=120; DRY=0; OUT=""; SSHUSER=""; SL=""
while [ $# -gt 0 ]; do
  case "$1" in
    --stop-x) STOPX="$2"; shift 2;;
    --stop-y) STOPTY="$2"; shift 2;;
    --click)  CLICKS+=("$2"); shift 2;;
    --keyring-cancel) KRC="$2"; shift 2;;
    --sugar-version) SV="$2"; shift 2;;
    --timeout) TIMEOUT="$2"; shift 2;;
    --ssh-user) SSHUSER="$2"; shift 2;;
    --dry) DRY=1; shift;;
    --out) OUT="$2"; shift 2;;
    -h|--help) sed -n '2,40p' "$0"; exit 0;;
    -*) echo "unknown option: $1" >&2; exit 1;;
    *) if [ -z "$HOST" ]; then HOST="$1"; elif [ -z "$TREE" ]; then TREE="$1"; else BUNDLES+=("$1"); fi; shift;;
  esac
done
[ -n "$HOST" ] && [ -n "$TREE" ] && [ ${#BUNDLES[@]} -gt 0 ] || { sed -n '13,14p' "$0"; exit 1; }
[ -z "$OUT" ] && OUT="$HOME/Build/Apps/artifacts/m2-stock/runs/${HOST}-${TREE}-$(date -u +%Y%m%dT%H%M%SZ)"
mkdir -p "$OUT"
REPO_TOOLS="$(cd "$(dirname "$0")" && pwd)"
RUNLOG="$OUT/run.log"
log() { echo "$@" | tee -a "$RUNLOG"; }
run() { # run <desc> <cmd...> — the single execution gate (--dry aware)
  local d="$1"; shift
  log "+ $d"
  [ "$DRY" = 1 ] && return 0
  "$@" >> "$RUNLOG" 2>&1
}
SSH="ssh -o BatchMode=yes -o ConnectTimeout=10 root@$HOST"
xsh() { $SSH "$@"; }                      # remote command, output to log/stdout
xpipe() { local t="$1"; shift; $SSH "DISPLAY=:0 python - $*" < "$REPO_TOOLS/$t"; }  # piped tool run (argv after -)
fail() { log "=M2-FAIL $1"; exit 1; }

case "$TREE" in
  stock113) [ -z "$SV" ] && SV=0.94.1; CHROOT="/mnt/xosugar-stock113";;
  stock1311) [ -z "$SV" ] && SV=0.112; CHROOT="/mnt/xosugar-stock1311";;
  modern)  CHROOT="/mnt/xosugar-modern";;
  native)  CHROOT="";;
  *) fail "unknown tree '$TREE' (stock113|stock1311|modern|native)";;
esac

log "== m2_stock_run host=$HOST tree=$TREE bundles=${BUNDLES[*]} sugar_version=${SV:-auto} timeout=${TIMEOUT}s dry=$DRY"
log "== out=$OUT"

# [0] identity + read-only sanity + capability probes (skeleton §0, kept)
log "== [0] device identity + probes"
run "identity" xsh 'uname -a; head -2 /etc/os-release 2>/dev/null; id'
run "python"   xsh 'command -v python python2 python2.7 2>/dev/null; python -V 2>&1'
run "libs"     xsh 'ls /usr/lib/libX11.so.6* /usr/lib/libXtst.so.6* /usr/lib/i386-linux-gnu/libX11.so.6* 2>/dev/null'
XWD=$(xsh 'command -v xwd' >/dev/null 2>&1 && echo yes || echo no)
[ "$DRY" = 1 ] && XWD=yes   # dry: assume probe would pass; real runs re-probe
log "xwd-available: $XWD"
TMPFS=$(xsh 'grep " /tmp " /proc/mounts' | grep -q tmpfs && echo yes || echo no)
[ "$DRY" = 1 ] && TMPFS=yes
log "tmp-is-tmpfs: $TMPFS (stock-device staging policy: tmpfs-only)"

# [1] stage helpers. Rehearsal (our card): /root/m2-tools (persistent, our device).
# Real stock device: /tmp IF tmpfs, else pipe-only (waitgone falls back to xwdump scan).
if [ "$TREE" = native ]; then STAGE="/tmp/m2-tools-$$"; [ "$TMPFS" = yes ] || STAGE="";
else STAGE="/root/m2-tools"; fi
log "== [1] stage tools -> ${STAGE:-pipe-only}"
if [ -n "$STAGE" ]; then
  run "stage-mkdir" xsh "mkdir -p $STAGE"
  for t in xwdump.py click.py type.py i38_measure.py i38_waitgone.py; do
    run "stage-$t" bash -c "$SSH 'cat > $STAGE/$t' < '$REPO_TOOLS/$t'"
  done
  # A-1 launcher m2-sl.sh (v5: chroot|native modes; detach + SUGAR_* injection).
  # Chroot rehearsal: /root (our own card). Real stock device: ONLY under the tmpfs
  # stage dir (hard rule: no writes to internal storage).
  if [ "$TREE" = native ]; then SL="$STAGE/m2-sl.sh"; else SL="/root/m2-sl.sh"; fi
  run "stage-m2-sl" bash -c "$SSH 'cat > $SL; chmod +x $SL' < '$REPO_TOOLS/m2-sl.sh'"
fi
dump() { # window dump -> $1 file
  if [ -n "$STAGE" ]; then xsh "DISPLAY=:0 python $STAGE/xwdump.py" > "$1"
  else xpipe xwdump.py > "$1"; fi
}
clickat() { # clickat x y
  if [ -n "$STAGE" ]; then xsh "DISPLAY=:0 python $STAGE/click.py $1 $2" >> "$RUNLOG" 2>&1
  else xpipe click.py "$1" "$2" >> "$RUNLOG" 2>&1; fi
}
[ "$DRY" = 1 ] && { log "(dry: skipping execution stages)"; }

# [2] session discovery: shell pid + DISPLAY + DBUS_SESSION_BUS_ADDRESS (A-1)
log "== [2] session discovery"
SHELL_PID=""; DBUS=""; SDISPLAY=":0"
if [ -n "$CHROOT" ]; then
  SHELL_PID=$(xsh "for p in /proc/[0-9]*; do r=\$(readlink \$p/root 2>/dev/null); case \"\$r\" in $CHROOT) c=\$(tr '\\0' ' ' < \$p/cmdline 2>/dev/null); case \"\$c\" in *jarabe.main*|*sugar-session*|*sugar-profiles*) echo \${p#/proc/}; break;; esac;; esac; done" | head -1)
else
  SHELL_PID=$(xsh "pgrep -f 'sugar-session|sugar-profiles|jarabe.main' | head -1" | head -1)
fi
if [ -n "$SHELL_PID" ]; then
  DBUS=$(xsh "tr '\\0' '\\n' < /proc/$SHELL_PID/environ | grep ^DBUS_SESSION_BUS_ADDRESS= | cut -d= -f2-" | head -1)
  SDISPLAY=$(xsh "tr '\\0' '\\n' < /proc/$SHELL_PID/environ | grep ^DISPLAY= | cut -d= -f2-" | head -1)
  SDISPLAY="${SDISPLAY:-:0}"
fi
log "shell_pid=$SHELL_PID display=$SDISPLAY dbus=${DBUS:+present}${DBUS:-MISSING}"
[ -z "$DBUS" ] && log "=WARN no session D-Bus found — sugar-launch mode will fail; click mode may still work"

# [3] pre-capture + frame-vs-wizard check (campaign SOP, architect b59c55f)
log "== [3] pre-capture (verify FRAME, not first-run wizard, before on-screen runs)"
SHOT="$OUT/pre.xwd"
if [ "$DRY" != 1 ]; then
  if [ "$XWD" = yes ]; then xsh "DISPLAY=$SDISPLAY xwd -root -silent" > "$SHOT" 2>/dev/null
  else log "=WARN no xwd on device — camera (Instruction 40) or owner-by-eye required for the frame check"; fi
fi
[ -s "$SHOT" ] && log "pre-capture: $SHOT ($(stat -c%s "$SHOT" 2>/dev/null) bytes) — confirm frame vs wizard by vision/human BEFORE trusting click-mode results"

# [4] keyring dialog detection (Cancel-only policy; never type a password)
log "== [4] keyring check"
if [ "$DRY" != 1 ]; then
  KW=$(dump /dev/stdout | grep -icE "keyring|choose password" || true)
else KW=0; fi
if [ "${KW:-0}" != 0 ]; then
  if [ -n "$KRC" ]; then log "keyring dialog detected — clicking Cancel at $KRC (Cancel-only per A-1)"; clickat ${KRC/,/ }; sleep 2
  else log "=WARN keyring dialog detected; no --keyring-cancel given. Icons below y~300 stay clickable (proven on stock1311); search UI is blocked while it is open."; fi
else log "no keyring dialog window seen (or detection limited to window-name match)"; fi

# [5] measure each bundle
log "== [5] measure bundles"
RC=0
for B in "${BUNDLES[@]}"; do
  CX=""; CY=""
  for c in "${CLICKS[@]:-}"; do case "$c" in "$B="*) pair="${c#*=}"; CX="${pair%%,*}"; CY="${pair##*,}";; esac; done
  log "-- bundle $B mode=$([ -n "$CX" ] && echo click || echo sugar-launch)"
  T0=$(date +%s.%N)
  if [ -n "$CX" ]; then
    run "click-launch $B at $CX,$CY" clickat "$CX" "$CY"
  else
    [ -z "$DBUS" ] && { log "=WARN no D-Bus — cannot sugar-launch $B"; RC=2; continue; }
    if [ -n "$STAGE" ] && [ -n "$SL" ]; then
      MODE=chroot; [ "$TREE" = native ] && MODE=native
      run "sugar-launch $B ($MODE)" xsh "M2SL_LOGDIR=$STAGE $SL $B '$DBUS' $TREE $SV $MODE ${SSHUSER:-olpc}"
    else
      log "=WARN launcher not staged (native device w/o /tmp tmpfs?) — sugar-launch unavailable; skipping $B"; RC=2; continue
    fi
  fi
  T1=$(date +%s.%N); log "   launch cmd returned after $(python3 -c "print(round($T1-$T0,1))")s"
  # poll: 5a = first bun= line; 5b = first map=viewable line
  F=""; V=""; W=""
  for i in $(seq 1 "$TIMEOUT"); do
    [ "$DRY" = 1 ] && break
    sleep 1
    W=$(dump /dev/stdout | grep "bun=$B" | head -1)
    if [ -n "$W" ]; then
      T2=$(date +%s.%N); F=$(python3 -c "print(round($T2-$T0,1))")
      case "$W" in *map=viewable*) T3=$(date +%s.%N); V=$(python3 -c "print(round($T3-$T0,1))"); break;; esac
    fi
  done
  if [ -n "$V" ]; then log "   $B: 5a=${F}s 5b=${V}s :: $W"
  else log "   $B: TIMEOUT ${TIMEOUT}s (last window line: ${W:-none})"; RC=2; fi
  # draw-confirm capture 10 s after viewable (campaign 5b rule)
  if [ "$DRY" != 1 ] && [ -n "$V" ]; then
    sleep 10
    xsh "DISPLAY=$SDISPLAY xwd -root -silent" > "$OUT/$B-5b.xwd" 2>/dev/null && log "   shot: $OUT/$B-5b.xwd"
  fi
  # stop + verify
  if [ -n "$STOPX" ] && [ -n "$STOPTY" ]; then
    run "stop-click $B at $STOPX,$STOPTY" clickat "$STOPX" "$STOPTY"
    sleep 2
    if [ "$DRY" = 1 ]; then log "   stop-verify($B): skipped (dry)"
    elif [ -n "$STAGE" ]; then
      WG=$($SSH "cd $STAGE && DISPLAY=:0 python i38_waitgone.py $B 30 1" 2>&1); WGR=$?
    else
      WG=""; for i in $(seq 1 30); do sleep 1; GW=$(dump /dev/stdout | grep "bun=$B" | head -1); [ -z "$GW" ] && { WG="GONE after ${i}s (pipe scan)"; WGR=0; break; }; done
      [ -z "$WG" ] && { WG="STILL-PRESENT after 30s (pipe scan): $GW"; WGR=1; }
    fi
    log "   stop-verify($B): rc=$WGR $WG"
    [ "$WGR" != 0 ] && { RC=2; log "   =WARN leftover activity poisons the next launch (i38_waitgone rationale)"; }
  else
    log "   =WARN no --stop-x/--stop-y: $B left running (stacked launches invalidate later timings)"
  fi
done

log "== [6] cleanup"
if [ "$TREE" = native ] && [ -n "$STAGE" ] && [ "$DRY" != 1 ]; then
  run "device-cleanup" xsh "rm -rf $STAGE"
fi
log "=M2-RUN-DONE host=$HOST tree=$TREE rc=$RC log=$RUNLOG"
exit $RC