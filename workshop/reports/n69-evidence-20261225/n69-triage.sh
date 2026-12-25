#!/bin/bash
# n69-triage.sh -- verify the rdumps are complete and triage every diff bucket.
set -u
BR=$HOME/Build/Apps/buildroot
N=$HOME/n69
LOG=$BR/../build-logs/n69-v011-20261225.log   # build-logs is a SIBLING of buildroot
REF=$N/rootfs-ref-v01
NEW=$N/rootfs-n69
echo "=== rdump completeness:"
echo "ref files: $(find $REF | wc -l)  new files: $(find $NEW | wc -l)"
echo "ref du: $(du -sh $REF | cut -f1)  new du: $(du -sh $NEW | cut -f1)"
echo "spot: new usr/bin/locale: $(ls -la $NEW/usr/bin/locale 2>&1 | head -1)"
echo "spot: ref usr/bin/locale: $(ls $REF/usr/bin/locale 2>&1 | head -1)"
echo "spot: new usr/share/locale langs: $(ls $NEW/usr/share/locale 2>/dev/null | wc -l)"
echo "spot: new usr/share/fonts/xweetx: $(ls $NEW/usr/share/fonts/xweetx 2>/dev/null | wc -l) files"
echo "spot: new usr/share/xweetx/locales: $(ls $NEW/usr/share/xweetx/locales 2>/dev/null | head -3)"
echo ""
echo "=== ALL 140 Only-in lines:"
cat $N/only-in-n69.txt
echo ""
echo "=== the 1 differing .mo:"
grep '\.mo$' $N/differ-paths-n69.txt
echo ""
echo "=== non-.pyc differs, content diffs:"
for f in etc/init.d/S01growhome usr/bin/xweetx-session etc/X11/xorg.conf.d/10-fbdev.conf.inactive; do
  echo "--- $f:"; diff "$REF/$f" "$NEW/$f" | head -20
done
echo "--- etc/shadow (salt only?):"
diff "$REF/etc/shadow" "$NEW/etc/shadow" | sed 's/\$6\$[./A-Za-z0-9]*/\$6<SALT>/g; s/\$5\$[./A-Za-z0-9]*/\$5<SALT>/g' | head -6
echo ""
echo "=== .pyc tail check (body from byte 17; real changes only):"
cd $N
real=0; hdr=0; missing=0
while IFS= read -r p; do
  case "$p" in *.pyc) ;; *) continue ;; esac
  a="$REF/$p"; b="$NEW/$p"
  if [ ! -f "$a" ] || [ ! -f "$b" ]; then missing=$((missing+1)); continue; fi
  sa=$(stat -c %s "$a"); sb=$(stat -c %s "$b")
  if [ "$sa" != "$sb" ]; then real=$((real+1)); echo "SIZE-DIFFERS: $p ($sa vs $sb)"; continue; fi
  if [ "$sa" -le 17 ]; then hdr=$((hdr+1)); continue; fi
  ta=$(tail -c +18 "$a" | md5sum | cut -d' ' -f1)
  tb=$(tail -c +18 "$b" | md5sum | cut -d' ' -f1)
  if [ "$ta" = "$tb" ]; then hdr=$((hdr+1)); else real=$((real+1)); echo "BODY-DIFFERS: $p"; fi
done < differ-paths-n69.txt
echo "pyc header-only: $hdr  body-real: $real  missing: $missing"
echo ""
echo "=== fix-catalogs in the build log (correct path):"
grep -an "fix-catalog\|catalog" "$LOG" 2>/dev/null | grep -av "install -c\|mkdir -p\|\.py\b" | head -25
echo ""
echo "=== boot partition checksums, both sides:"
for d in bzalt.xo1 bzimage.xo1 k618.xo1 k74.xo1 LICENSES.txt olpc.fth; do
  a=$(sha256sum "$BR/output/sdimage-v02chat-c3031f8f/input/boot/$d" 2>/dev/null | cut -c1-16)
  b=$(sha256sum "$BR/output/sdimage-v02chat/input/boot/$d" 2>/dev/null | cut -c1-16)
  [ "$a" = "$b" ] && echo "$d: IDENTICAL ($a)" || echo "$d: DIFFERS ($a vs $b)"
done
echo ""
echo "=== module trees in rootfs (must be identical):"
for m in lib/modules usr/lib/modules; do
  echo "--- $m:"; diff -rq "$REF/$m" "$NEW/$m" 2>&1 | head -5; echo "rc=$?"
done