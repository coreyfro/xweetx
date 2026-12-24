#!/bin/sh
# run-v1.sh — V1 pre-flight runner (PI SIDE), per A-88/A-93 (cron lane).
#
# Runs the D17 card-session steps against the throwaway virtual XO-1 on
# smarty — the SAME step files the card lane uses, unmodified (they live in
# tools/o12-session/steps/ and the TUI session iterates on them; VM
# adaptations belong HERE, never in the shared files).
#
# Transport: double-hop SSH  Pi -> smarty -> guest (127.0.0.1:2222, the QEMU
# hostfwd). The guest regenerates its host key per boot (-snapshot), so the
# inner hop is StrictHostKeyChecking=no against /dev/null known_hosts — same
# as every D24/cron probe. Scripts travel via stdin (`sh -s`); dropbear has
# no scp.
#
# VM differences vs the card (all documented, none edited into the steps):
#   - no /dev/fb0: each step's inline fbcap() dd fails harmlessly (empty
#     .raw); visual evidence = HOST-side xwd of Xvfb :17 around each step.
#   - no pgrep/pidof (busybox userland): v1-identity.sh uses ps instead of
#     the card's 00-identity.sh.
#   - no Wi-Fi: K14(b)/02/02v skipped (robot-AP is Pi-side anyway).
#   - TCG CPU: K16 launch timings are STRUCTURAL only, never hardware
#     figures (D24 pitfall 3). D1/06 skipped for the same reason.
#   - no card lock: the VM lease is /tmp/xo-lease.json on smarty (renew it
#     while working; release with `vxo.sh stop` when V1 is done).
#
# Steps run: 00b (intro no-op check), 01 (K14a Terminal), 03 (K14c double
# resume), 04 (K15 Read re-test), 05 (K16 nine launches). Usage:
#   tools/v1-session/run-v1.sh [step ...]   (default: all five, in order)
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
STEPS=$REPO/tools/o12-session/steps
STAMP=$(date +%Y%m%d-%H%M)
EVLOCAL=$REPO/workshop/reports/v1-evidence-$STAMP
mkdir -p "$EVLOCAL/shots"

SSH="ssh -o ConnectTimeout=8"
GUEST="ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=8 -p 2222 root@127.0.0.1"

say() { _s=$1; shift; echo "[v1 $_s] $*"; }

# run_step <local-script> <logname>: pipe a script into the guest's sh
run_step() {
  say run "$2"
  $SSH smarty "$GUEST 'sh -s'" < "$1" > "$EVLOCAL/$2.log" 2>&1
  cat "$EVLOCAL/$2.log"
}

# gcmd <command>: simple one-liner in the guest (no single quotes inside!)
gcmd() { $SSH smarty "$GUEST '$*'" 2>/dev/null; }

# shot <name>: host-side capture of Xvfb :17 -> converted to PNG locally
shot() {
  $SSH smarty 'DISPLAY=:17 timeout 15 xwd -root -silent 2>/dev/null | convert xwd:- /tmp/v1-shot-xwd.png 2>/dev/null && echo OK' >/dev/null 2>&1
  if scp -q smarty:/tmp/v1-shot-xwd.png "$EVLOCAL/shots/$1.png" 2>/dev/null; then
    say shot "$1"
  else
    say warn "shot $1 failed"
  fi
}

WANT=${*:-"00b 01 03 04 05"}
want() { case " $WANT " in *" $1 "*) return 0 ;; *) return 1 ;; esac; }
rc_session=0

# --- 0. pre-flight: VM up, lease fresh, session alive ---
say ok "pre-flight"
gcmd true || { say ABORT "guest unreachable via smarty:2222 — is the VM running? (tools/vxo.sh status)"; exit 2; }
LEASE=$($SSH smarty 'cat /tmp/xo-lease.json 2>/dev/null' | tr -d '\n')
case "$LEASE" in *v1-cron*) say ok "lease held by v1-cron" ;; *) say warn "lease not held by v1-cron: ${LEASE:-none}" ;; esac
gcmd 'mkdir -p /root/o12-ev && chmod 755 /root/o12-ev && chmod 711 /root' >/dev/null 2>&1
NS=$($SSH smarty "$GUEST 'ps w | grep -c jarabe.main'" 2>/dev/null | tr -dc '0-9')
if [ "${NS:-0}" -lt 1 ]; then
  say ABORT "no live Sugar session in the guest (no jarabe.main process)"
  exit 2
fi
say ok "Sugar session alive in the guest (jarabe.main x${NS})"

# --- 1. sync the tool set (flat /root/o12-tools, 644, umask-proof) ---
sync_tool() {
  f=$1; b=$(basename "$f")
  cat "$REPO/$f" | $SSH smarty "$GUEST \"mkdir -p /root/o12-tools && chmod 711 /root && chmod 755 /root/o12-tools && cat > /root/o12-tools/$b && chmod 644 /root/o12-tools/$b\"" 2>/dev/null \
    || { say FAILSYNC "$b"; rc_session=1; }
}
for f in tools/xo-xtest.py tools/xwaitwin.py tools/sl_stop.py tools/xfocus.py \
         tools/o12-session/py/session_env.py tools/o12-session/py/find_node.py \
         tools/o12-session/py/click_xy.py tools/o12-session/py/win_count.py \
         tools/o12-session/py/journal_add.py tools/o12-session/py/journal_confirm.py \
         tools/o12-session/py/make_pdf.py tools/o12-session/py/k16_launch_one.py \
         tools/o12-session/py/ensure_list_view.py tools/o12-session/py/xshow.py; do
  sync_tool "$f"
done
say ok "tools synced (sha spot-check)"
l=$(sha256sum "$REPO/tools/o12-session/py/find_node.py" | cut -d' ' -f1)
r=$(gcmd "sha256sum /root/o12-tools/find_node.py" | cut -d' ' -f1)
[ "$l" = "$r" ] && say ok "find_node.py sha matches" || { say FAILSYNC "find_node.py $l vs $r"; rc_session=1; }

# --- 2. VM identity (ps-based; the card's 00-identity needs pgrep) ---
if want 00b || want 01 || want 03 || want 04 || want 05; then
  run_step "$HERE/steps/v1-identity.sh" v1-identity
  [ $? -ne 0 ] && { say ABORT "VM identity FAIL — stopping (fail-closed like the card's step 00)"; exit 1; }
fi

# --- 3. the checks (card step files, unmodified) ---
shot pre-session
if want 00b; then run_step "$STEPS/00b-intro.sh" 00b-intro || rc_session=1; fi
if want 01; then shot k14a-pre; run_step "$STEPS/01-k14a-terminal.sh" 01-k14a || rc_session=1; shot k14a-post; fi
if want 03; then shot k14c-pre; run_step "$STEPS/03-k14c-double-resume.sh" 03-k14c || rc_session=1; shot k14c-post; fi
if want 04; then shot k15rt-pre; run_step "$STEPS/04-k15-read-retest.sh" 04-k15-read-retest || rc_session=1; shot k15rt-post; fi
if want 05; then shot k16-pre; run_step "$STEPS/05-k16-timed-launches.sh" 05-k16 || rc_session=1; shot k16-post; fi
shot post-session

# --- 4. pull guest evidence back (plain tar; BusyBox tar has no -z) ---
say pull "guest evidence -> $EVLOCAL/guest-evidence/"
$SSH smarty "$GUEST 'tar cf - -C /root o12-ev 2>/dev/null'" > "$EVLOCAL/guest-evidence.tar" 2>/dev/null
if [ -s "$EVLOCAL/guest-evidence.tar" ]; then
  mkdir -p "$EVLOCAL/guest-evidence"
  tar xf "$EVLOCAL/guest-evidence.tar" -C "$EVLOCAL/guest-evidence" 2>/dev/null \
    && say ok "guest evidence unpacked" || say warn "unpack failed"
fi

# --- 5. summary ---
echo
say summary "PASS/FAIL counts per step:"
grep -h '^RESULT' "$EVLOCAL"/*.log 2>/dev/null
echo
say done "evidence in $EVLOCAL (VM visuals in shots/; guest .raw fb captures are EMPTY by design — no /dev/fb0)"
exit $rc_session