#!/bin/sh
# 06-d1-cprofile.sh — D17 step 06: D1's pending confirm/refute half (A-49),
# verbatim recipe from workshop/reports/d1-import-cost-by-cause-2026-12-16.md §Pending
# card half. tmpfs-only (/tmp), headless, 3 cProfile runs + 1 -X importtime
# cross-check. The REG registration-vs-bytecode split is the gating measurement
# for sizing P3 (compiled Sugar).
# Runs ON THE CARD (root): ssh root@192.168.3.152 'sh -s' < 06-d1-cprofile.sh
# PASS = all 3 runs completed with stats and the importtime cross-check ran;
# the verdict (registration-dominated vs bytecode) is the agent's analysis of
# the evidence, not this script's. BusyBox-safe.
EV=${O12_EV:-/root/o12-ev}
mkdir -p "$EV" 2>/dev/null
PY=/root/o12-tools/cprofile_import.py
pass=0 fail=0
ok()   { echo "PASS $1 ${2:-}"; pass=$((pass+1)); }
bad()  { echo "FAIL $1 ${2:-}"; fail=$((fail+1)); }

[ -f "$PY" ] || { echo "FAIL tooling $PY missing (run the sync step)"; exit 1; }

# The module under profile lives in the image's site-packages; root's default
# path already includes it (the in-build probes ran the same way). Sanity:
python3 -c 'import sugar3.graphics.toolbutton' 2>"$EV/d1-preimport.err"
rc=$?
if [ $rc -eq 0 ]; then
  ok preimport "sugar3.graphics.toolbutton imports headless as root"
else
  bad preimport "import failed rc=$rc (see d1-preimport.err)"
  tail -5 "$EV/d1-preimport.err"
fi

i=1
while [ $i -le 3 ]; do
  out=$EV/d1-cprof-run$i.txt
  python3 "$PY" > "$out" 2>"$EV/d1-cprof-run$i.err"
  rc=$?
  if [ $rc -eq 0 ] && grep -q 'function calls' "$out" 2>/dev/null; then
    ok cprof-run$i "completed (stats in $(basename $out))"
  else
    bad cprof-run$i "rc=$rc (see d1-cprof-run$i.err)"
  fi
  i=$((i+1))
done

# -X importtime cross-check (one run; the report asks for it alongside)
python3 -X importtime "$PY" > "$EV/d1-importtime.txt" 2>"$EV/d1-importtime.err"
rc=$?
if [ $rc -eq 0 ] && [ -s "$EV/d1-importtime.txt" ]; then
  ok importtime "cross-check completed"
else
  bad importtime "rc=$rc"
fi

# Rough registration-vs-python split hint (analysis aid; final read is manual):
# count tottime rows whose function names look like GObject/GLib registration
# machinery vs plain Python frames, across the 3 runs.
for f in "$EV"/d1-cprof-run*.txt; do
  [ -f "$f" ] || continue
  reg=$(grep -E 'type_register|__init_subclass__|MetaType|g_object|GType|_gobject' "$f" | wc -l)
  tot=$(grep -cE '^ +[0-9]+ ' "$f")
  echo "INFO split-hint $(basename $f): registration-ish rows=$reg of $tot timed rows"
done

echo "RESULT 06-d1-cprofile pass=$pass fail=$fail"
[ "$fail" -eq 0 ] || exit 1
exit 0
