#!/bin/sh
# d35-wizard.sh — D35: complete Sugar's first-boot intro wizard inside the
# vxo guest, with D35T markers around every step. Adapted from
# tools/o12-session/steps/00b-intro.sh (A-93; D28 dry-run fixes kept:
# quoted NEEDLEs, 755/644 perms for the dropbear umask). Runs ON THE GUEST
# as root; depends on the o12 py tools staged at /tmp/d35-tools and a live
# Sugar session. BusyBox-safe. If the intro is not on screen: no-op PASS.
EV=/tmp/d35-ev
T=/tmp/d35-tools
mkdir -p "$EV" 2>/dev/null
pass=0 fail=0
ok()   { echo "PASS $1 ${2:-}"; pass=$((pass+1)); }
bad()  { echo "FAIL $1 ${2:-}"; fail=$((fail+1)); }
info() { echo "INFO $1 ${2:-}"; }
M()    { /usr/bin/d35-mark "WIZARD-$1" 2>/dev/null || true; }
fbcap() { dd if=/dev/fb0 bs=4320000 count=1 2>/dev/null > "$EV/$1.raw"; }
as_olpc() { su olpc -c "set -a; . $EV/session.env; set +a; $1"; }
M BEGIN

# --- stage A: session env ---
if ! python3 "$T/session_env.py" "$EV/session.env" > "$EV/wizard-session.txt" 2>&1; then
  bad session-env "no live Sugar session (cat wizard-session.txt)"
  tail -3 "$EV/wizard-session.txt"
  echo "RESULT d35-wizard pass=$pass fail=$fail"; exit 1
fi
ok session-env "$(head -1 "$EV/wizard-session.txt")"
chmod 755 "$EV" 2>/dev/null || true
chmod 644 "$EV/session.env" 2>/dev/null || true
fbcap 00-before

# find_node HIT format (A-92 fix): HIT <x> <y> <w> <h> <role> <name...>
click_node() { # click_node NEEDLE -> double-click first HIT centre
  hit=$(as_olpc "python3 $T/find_node.py '$1'" 2>/dev/null | grep '^HIT' | head -1)
  [ -z "$hit" ] && return 1
  set -- $hit
  as_olpc "python3 $T/click_xy.py $(( $2 + $4 / 2 )) $(( $3 + $5 / 2 )) --dclick" \
    >> "$EV/wizard-clicks.txt" 2>&1
}
has_node() { # has_node NEEDLE -> 0 when at least one HIT
  as_olpc "python3 $T/find_node.py '$1'" 2>/dev/null | grep -q '^HIT'
}

# --- stage B: detect + walk the wizard ---
if ! has_node "change color" && ! has_node "Select grade" && ! has_node "Select gender"; then
  info intro "not on screen — nothing to do"
  ok intro-absent
  M DONE-absent
  fbcap 99-after
  echo "RESULT d35-wizard pass=$pass fail=$fail"; exit 0
fi
info intro "wizard detected — walking it with XTEST clicks"

i=0
while [ $i -lt 8 ]; do
  i=$((i+1))
  M "STEP-$i-detect"
  if has_node "change color"; then
    click_node Next || { bad walk "no Next button on the colour step"; break; }
    sleep 3
  elif has_node "Select grade"; then
    lab=$(as_olpc "python3 $T/find_node.py Adult" 2>/dev/null | grep '^HIT' | head -1)
    if [ -n "$lab" ]; then
      set -- $lab
      as_olpc "python3 $T/click_xy.py $(( $2 + $4 / 2 )) $(( $3 + $5 / 2 - 50 ))" \
        >> "$EV/wizard-clicks.txt" 2>&1
      sleep 2
    else
      info grade-label "no 'Adult' label found — trying Done without selecting"
    fi
    click_node Done || { bad walk "no Done button on the grade step"; break; }
    sleep 3
  elif has_node "Select gender"; then
    opt=$(as_olpc "python3 $T/find_node.py gender" 2>/dev/null | grep '^HIT' | head -1)
    [ -n "$opt" ] && { set -- $opt; as_olpc "python3 $T/click_xy.py $(( $2 + $4 / 2 )) $(( $3 + $5 / 2 ))" >> "$EV/wizard-clicks.txt" 2>&1; sleep 2; }
    click_node Next || click_node Done || { bad walk "gender step: neither Next nor Done worked"; break; }
    sleep 3
  else
    break   # no known wizard marker left -> assume complete
  fi
done

# --- stage C: verify the intro is gone (give the frame 8 s; it blanks for
# ~6 s after Done before the home View paints — observed on c1ddc867) ---
M DONE-CLICKS-done
sleep 8
fbcap 98-after-done
if has_node "change color" || has_node "Select grade" || has_node "Select gender"; then
  bad intro-gone "wizard markers still in the AT-SPI tree after $i iteration(s)"
  echo "RESULT d35-wizard pass=$pass fail=$fail"; exit 1
fi
ok intro-gone "wizard completed (or never present) after $i iteration(s)"
M DONE
fbcap 99-after
echo "RESULT d35-wizard pass=$pass fail=$fail"
[ $fail = 0 ] && exit 0 || exit 1