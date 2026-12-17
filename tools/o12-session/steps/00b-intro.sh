#!/bin/sh
# 00b-intro.sh — A-93: a fresh card ALWAYS boots into Sugar's first-boot
# intro wizard (colour picker -> grade picker -> Done; the intro state is
# persisted once completed). Complete it with human-like XTEST clicks (the
# D24 xo-xtest recipe: AT-SPI extents -> libXtst motion+button) BEFORE any
# GUI step, or every name-driven check fails against wizard chrome instead
# of the Frame. If the intro is not on screen this is a no-op PASS.
# Runs ON THE CARD (root): ssh root@192.168.3.152 'sh -s' < 00b-intro.sh
# Depends on: step 00 PASS, tools synced, Sugar session up. BusyBox-safe.
EV=${O12_EV:-/root/o12-ev}
T=/root/o12-tools
mkdir -p "$EV" 2>/dev/null
pass=0 fail=0
ok()   { echo "PASS $1 ${2:-}"; pass=$((pass+1)); }
bad()  { echo "FAIL $1 ${2:-}"; fail=$((fail+1)); }
info() { echo "INFO $1 ${2:-}"; }
fbcap() { dd if=/dev/fb0 bs=4320000 count=1 2>/dev/null > "$EV/$1.raw"; }
as_olpc() { su olpc -c "set -a; . $EV/session.env; set +a; $1"; }

# --- stage A: session env ---
if ! python3 "$T/session_env.py" "$EV/session.env" > "$EV/00b-session.txt" 2>&1; then
  bad session-env "no live Sugar session (cat 00b-session.txt)"
  tail -3 "$EV/00b-session.txt"
  echo "RESULT 00b-intro pass=$pass fail=$fail"; exit 1
fi
ok session-env "$(head -1 "$EV/00b-session.txt")"
# D28 dry run, bug 8: under the VM guest's dropbear umask (077) the
# root-created session.env lands 600 and $EV (under /root) is not traversable,
# so every as_olpc call died sourcing it and the wizard check took the FALSE
# "intro absent" no-op (the wizard was on screen). k8-mem.sh stages the same
# env under /tmp 644 for this reason; make 00b's copies readable too.
chmod 755 "$EV" 2>/dev/null || true
chmod 644 "$EV/session.env" 2>/dev/null || true
fbcap 00b-00-before

# find_node HIT format (A-92 fix): HIT <x> <y> <w> <h> <role> <name...>
# -> $2=x $3=y $4=w $5=h; centre = x+w/2, y+h/2.
# NEEDLE quoting (D28 fix, 2026-12-17): the needle must survive su -c as ONE
# argument -- unquoted, "change color" arrived as two and find_node.py parsed
# "color" as its max-depth int -> ValueError -> no HIT -> the wizard was
# NEVER detected and every fresh boot took the false "intro absent" no-op.
click_node() { # click_node NEEDLE -> double-click first HIT centre
  hit=$(as_olpc "python3 $T/find_node.py '$1'" 2>/dev/null | grep '^HIT' | head -1)
  [ -z "$hit" ] && return 1
  set -- $hit
  as_olpc "python3 $T/click_xy.py $(( $2 + $4 / 2 )) $(( $3 + $5 / 2 )) --dclick" \
    >> "$EV/00b-clicks.txt" 2>&1
}
has_node() { # has_node NEEDLE -> 0 when at least one HIT
  as_olpc "python3 $T/find_node.py '$1'" 2>/dev/null | grep -q '^HIT'
}

# --- stage B: detect + walk the wizard ---
if ! has_node "change color" && ! has_node "Select grade" && ! has_node "Select gender"; then
  info intro "not on screen — nothing to do (fresh-card assumption from A-93)"
  ok intro-absent
  fbcap 00b-99-after
  echo "RESULT 00b-intro pass=$pass fail=$fail"; exit 0
fi
info intro "wizard detected — walking it with XTEST clicks"

i=0
while [ $i -lt 8 ]; do
  i=$((i+1))
  if has_node "change color"; then
    # colour step: the icon itself is optional (default colour stands);
    # Next advances. (Observed on c1ddc867: colour -> grade.)
    click_node Next || { bad walk "no Next button on the colour step"; break; }
    sleep 3
  elif has_node "Select grade"; then
    # grade step: pick a figure — the stick figures are UNNAMED panels above
    # the grade labels, so click ~50 px above the centre of the "Adult"
    # label (verified to select Adult on c1ddc867), then Done.
    lab=$(as_olpc "python3 $T/find_node.py Adult" 2>/dev/null | grep '^HIT' | head -1)
    if [ -n "$lab" ]; then
      set -- $lab
      as_olpc "python3 $T/click_xy.py $(( $2 + $4 / 2 )) $(( $3 + $5 / 2 - 50 ))" \
        >> "$EV/00b-clicks.txt" 2>&1
      sleep 2
    else
      info grade-label "no 'Adult' label found — trying Done without selecting"
    fi
    click_node Done || { bad walk "no Done button on the grade step"; break; }
    sleep 3
  elif has_node "Select gender"; then
    # gender step (not observed on c1ddc867, but the intro module ships a
    # genderpicker): click the first visible option-looking row, then Next.
    opt=$(as_olpc "python3 $T/find_node.py gender" 2>/dev/null | grep '^HIT' | head -1)
    [ -n "$opt" ] && { set -- $opt; as_olpc "python3 $T/click_xy.py $(( $2 + $4 / 2 )) $(( $3 + $5 / 2 ))" >> "$EV/00b-clicks.txt" 2>&1; sleep 2; }
    click_node Next || click_node Done || { bad walk "gender step: neither Next nor Done worked"; break; }
    sleep 3
  else
    break   # no known wizard marker left -> assume complete
  fi
done

# --- stage C: verify the intro is gone (give the frame 8 s; it blanks for
# ~6 s after Done before the home View paints — observed on c1ddc867) ---
sleep 8
fbcap 00b-98-after-done
if has_node "change color" || has_node "Select grade" || has_node "Select gender"; then
  bad intro-gone "wizard markers still in the AT-SPI tree after $i iterations"
  echo "RESULT 00b-intro pass=$pass fail=$fail"; exit 1
fi
ok intro-gone "wizard completed (or never present) after $i iteration(s)"
fbcap 00b-99-after
echo "RESULT 00b-intro pass=$pass fail=$fail"
[ $fail -eq 0 ] && exit 0 || exit 1