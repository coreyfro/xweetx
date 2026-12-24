#!/bin/sh
# run-session.sh — D17 master runner (PI SIDE): the O12 card session,
# execution-only per A-85. Prerequisite: O12 done — the owner wrote the N17
# card (c1ddc867) AND copied sshkeys.pub onto its XOBOOT; agent SSH works.
#
# Order (A-85): identity first, then K14 a/b/c, the K15 Read re-test, K16,
# the D1 cProfile half. Each step prints PASS/FAIL lines with evidence paths;
# everything is teed to workshop/reports/o12-evidence-<stamp>/ on the Pi and the
# card-side /root/o12-ev/ is pulled back at the end (tar over an SSH pipe —
# dropbear has no scp).
#
# usage: tools/o12-session/run-session.sh [step ...]
#   steps: 00 01 02 03 04 05 06   (default: all, in order; 02 handles the
#   robot-ap + key-pipe sequence around K14(b) itself)
# Fail-closed: step 00 FAIL stops the session (A-81). Other steps record
# honest FAILs and the session continues (each check is independent evidence).
set -u
XO=root@192.168.3.152
SSHOPTS="-o BatchMode=yes -o ConnectTimeout=8 -o StrictHostKeyChecking=accept-new"
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)
STAMP=$(date +%Y%m%d-%H%M)
EVLOCAL=$REPO/workshop/reports/o12-evidence-$STAMP
LOCKNAME=cron-o12
PSK_FILE=${O12_PSK_FILE:-$HOME/.o12-robotap-psk}
mkdir -p "$EVLOCAL"

say() { _s=$1; shift; echo "[o12 $_s] $*"; }

run_step() { # run_step <script> <logname>
  s=$HERE/steps/$1
  say run "$1"
  ssh $SSHOPTS "$XO" 'sh -s' < "$s" > "$EVLOCAL/$2.log" 2>&1
  rc=$?
  cat "$EVLOCAL/$2.log"
  return $rc
}

# --- 0. reachability ---
if ! ssh $SSHOPTS "$XO" 'true' 2>"$EVLOCAL/probe.err"; then
  say ABORT "card unreachable: $(tail -1 "$EVLOCAL/probe.err")"
  say ABORT "if the owner has not written the O12 card yet, this is expected — nothing to run"
  say HINT "if the host key CHANGED (expected after a fresh card write): ssh-keygen -R 192.168.3.152"
  exit 2
fi
say ok "card answers SSH"

# --- 1. take the lock (A-31/A-8: card-changing work needs it) ---
ssh $SSHOPTS "$XO" 'xo-lock show' > "$EVLOCAL/lock-before.txt" 2>&1
cat "$EVLOCAL/lock-before.txt"
if ! ssh $SSHOPTS "$XO" "xo-lock take $LOCKNAME 'O12 session: K14+K15re+K16+D1 (run $STAMP)' --ttl 45" > "$EVLOCAL/lock-take.txt" 2>&1; then
  say ABORT "could not take the lock: $(cat "$EVLOCAL/lock-take.txt")"
  say ABORT "if it is held by a stale session of yours, release it deliberately; never --force without the owner's say-so"
  exit 3
fi
cat "$EVLOCAL/lock-take.txt"

WANT=${*:-"00 00b 01 02 03 04 05 06"}
want() { case " $WANT " in *" $1 "*) return 0 ;; *) return 1 ;; esac; }

rc_session=0

# olpc must traverse /root to source session.env and run the tools (found by
# the first full A-92 run: every as_olpc call failed with Permission denied)
ssh $SSHOPTS "$XO" 'chmod 711 /root; mkdir -p /root/o12-ev && chmod 755 /root/o12-ev' >/dev/null 2>&1

# --- 2. sync tools to the card (ssh pipe + sha256 both ends; no scp) ---
sync_tool() { # sync_tool <repo-relative path>
  f=$1; b=$(basename "$f")
  ssh $SSHOPTS "$XO" "mkdir -p /root/o12-tools && chmod 755 /root/o12-tools" 
  cat "$REPO/$f" | ssh $SSHOPTS "$XO" "cat > /root/o12-tools/$b && chmod 644 /root/o12-tools/$b"
  l=$(sha256sum "$REPO/$f" | cut -d' ' -f1)
  r=$(ssh $SSHOPTS "$XO" "sha256sum /root/o12-tools/$b 2>/dev/null" | cut -d' ' -f1)
  if [ "$l" = "$r" ] && [ -n "$l" ]; then
    say synced "$b ($l)"
  else
    say FAILSYNC "$b local=$l remote=$r"
    rc_session=1
  fi
}
if want 01 || want 02 || want 03 || want 04 || want 05; then
  for f in tools/xo-xtest.py tools/xwaitwin.py tools/sl_stop.py tools/xfocus.py \
           tools/o12-session/py/session_env.py tools/o12-session/py/find_node.py \
           tools/o12-session/py/click_xy.py tools/o12-session/py/win_count.py \
           tools/o12-session/py/journal_add.py tools/o12-session/py/journal_confirm.py \
           tools/o12-session/py/make_pdf.py tools/o12-session/py/k16_launch_one.py \
           tools/o12-session/py/ensure_list_view.py tools/o12-session/py/xshow.py; do
    sync_tool "$f"
  done
fi
[ -f "$REPO/tools/o12-session/py/journal_open.py" ] && (want 01 || want 03 || want 04) && sync_tool tools/o12-session/py/journal_open.py
[ -f "$REPO/tools/o12-session/py/cprofile_import.py" ] && want 06 && sync_tool tools/o12-session/py/cprofile_import.py

# --- 3. step 00: identity (fail-closed) ---
if want 00; then
  run_step 00-identity.sh 00-identity
  rc0=$?
  if [ $rc0 -ne 0 ]; then
    say ABORT "identity/marker FAIL — card lane stops per A-81; one status line for the owner"
    ssh $SSHOPTS "$XO" "tar cf - -C /root o12-ev 2>/dev/null | gzip" > "$EVLOCAL/card-evidence.tar.gz" 2>/dev/null # BusyBox tar has no -z (first A-92 run)
    ssh $SSHOPTS "$XO" "xo-lock release $LOCKNAME" >/dev/null 2>&1
    exit 1
  fi
fi

# --- 3b. first-boot intro (A-93): a fresh card ALWAYS boots into the Sugar
# wizard; until it is completed every GUI step fails against wizard chrome.
if want 00b; then run_step 00b-intro.sh 00b-intro || rc_session=1; fi

# --- 4. the checks, in A-85's order ---
if want 01; then run_step 01-k14a-terminal.sh 01-k14a || rc_session=1; fi

if want 02; then
  # K14(b): robot-ap up (A-14 revert armed inside), first-join timeout test,
  # second join opened, psk piped through stdin (never on the card's disk),
  # verify, tear down.
  if $HERE/robot-ap-up.sh > "$EVLOCAL/robot-ap-up.log" 2>&1; then
    say ok "robot-ap up ($(grep PSK_FILE "$EVLOCAL/robot-ap-up.log" | head -1))"
    run_step 02-k14b-keydialog.sh 02-k14b
    rc2=$?
    if [ "$rc2" -eq 42 ]; then
      say run "key pipe (throwaway psk via stdin; never argv-on-card, never logged)"
      cat "$PSK_FILE" | ssh $SSHOPTS "$XO" "su olpc -c 'set -a; . /root/o12-ev/session.env; set +a; python3 /root/o12-tools/xo-xtest.py type -'" > "$EVLOCAL/02-keytype.log" 2>&1
      cat "$EVLOCAL/02-keytype.log"
      sleep 1
      ssh $SSHOPTS "$XO" "su olpc -c 'set -a; . /root/o12-ev/session.env; set +a; python3 /root/o12-tools/xo-xtest.py key Return'" >> "$EVLOCAL/02-keytype.log" 2>&1
      run_step 02v-join-verify.sh 02v-join-verify || rc_session=1
    else
      say warn "02 did not reach WAIT-FOR-KEY (rc=$rc2); skipping the keyed second join"
      run_step 02v-join-verify.sh 02v-join-verify || true   # hygiene: shred any sa.log, clean connections
    fi
  else
    say FAIL "robot-ap-up failed — see $EVLOCAL/robot-ap-up.log; K14(b) cannot run"
    rc_session=1
  fi
  $HERE/robot-ap-down.sh > "$EVLOCAL/robot-ap-down.log" 2>&1
  cat "$EVLOCAL/robot-ap-down.log"
fi

if want 03; then run_step 03-k14c-double-resume.sh 03-k14c || rc_session=1; fi
if want 04; then run_step 04-k15-read-retest.sh 04-k15-read-retest || rc_session=1; fi
if want 05; then run_step 05-k16-timed-launches.sh 05-k16 || rc_session=1; fi
if want 06; then run_step 06-d1-cprofile.sh 06-d1-cprofile || rc_session=1; fi

# --- 5. pull evidence back, decode fb raws, release the lock ---
say pull "card evidence -> $EVLOCAL/card-evidence/"
ssh $SSHOPTS "$XO" "tar cf - -C /root o12-ev 2>/dev/null | gzip" > "$EVLOCAL/card-evidence.tar.gz" 2>/dev/null # BusyBox tar has no -z (first A-92 run)
if [ -s "$EVLOCAL/card-evidence.tar.gz" ]; then
  mkdir -p "$EVLOCAL/card-evidence"
  tar xzf "$EVLOCAL/card-evidence.tar.gz" -C "$EVLOCAL/card-evidence" 2>/dev/null
fi
for raw in $(find "$EVLOCAL" -name '*.raw' 2>/dev/null); do
  python3 "$REPO/tools/fb2png.py" "$raw" "${raw%.raw}.png" >/dev/null 2>&1 || say warn "fb2png failed on $raw"
done
ssh $SSHOPTS "$XO" "xo-lock release $LOCKNAME" > "$EVLOCAL/lock-release.txt" 2>&1
cat "$EVLOCAL/lock-release.txt"

# --- 6. summary ---
echo
say summary "PASS/FAIL counts per step:"
grep -h '^RESULT' "$EVLOCAL"/*.log 2>/dev/null
echo
if [ $rc_session -eq 0 ]; then
  say done "session complete with no step failures — evidence in $EVLOCAL"
else
  say done "session complete WITH failures — read the logs above; honest FAILs are results, not errors"
fi
exit $rc_session
