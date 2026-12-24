#!/bin/sh
# Instruction 19/20 A/B: asyncio sitecustomize switch, alternating, 3 runs each side.
SC=/mnt/xosugar-modern/usr/lib/python3.14/site-packages/sitecustomize.py
IT() {
  XO_SUGAR_TREE=modern /usr/sbin/xo-sugar-chroot run python3 -X importtime -c "import gi; gi.require_version('Gtk','3.0'); from gi.repository import Gtk" 2>/tmp/it-$1.txt
  echo "it-$1: asyncio=$(grep -c asyncio /tmp/it-$1.txt) lines=$(wc -l < /tmp/it-$1.txt)"
}
HW() {
  XO_SUGAR_TREE=modern DISPLAY=:0 GDK_GL=disable /usr/sbin/xo-sugar-chroot run python3 /tmp/hello-window-breakdown.py 2>/tmp/hw-$1.err | tee /tmp/hw-$1.out
}
echo "bootid-before: $(cat /proc/sys/kernel/random/boot_id)"
free -m | head -2
i=1
for side in before after before after before after; do
  if [ "$side" = before ]; then
    echo "import asyncio" > $SC
  else
    rm -f $SC
  fi
  echo "=== block $i: $side ==="
  IT $side$i
  HW $side$i
  i=$((i+1))
done
echo "bootid-after: $(cat /proc/sys/kernel/random/boot_id)"
rm -f $SC
free -m | head -2
