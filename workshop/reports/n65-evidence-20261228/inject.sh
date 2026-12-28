#!/bin/sh
# N65 phase 2: build the two proof rootfs copies and inject. Run on smarty.
# WITH arm    = v0.1.1 image + the whole zygote system as it will ship in
#               v02next (new session, watcher, starter, zygote.py, D26
#               client) + the boot detector.
# WITHOUT arm = v0.1.1 image as shipped + the same boot detector (fair A/B:
#               identical measurement overhead, no zygote).
set -e
DBG=$HOME/Build/Apps/buildroot/output/xo1-v02chat/host/sbin/debugfs
SRC=$HOME/Build/Apps/buildroot/output/sdimage-v02chat-8595f162/input/xo1-rootfs.ext4
N=$HOME/scratch/n65
cd "$N"

# debugfs write may carry the source mode; make sure the sources are +x.
chmod +x xweetx-session sugar-zygote-watch sugar-zygote sugar-activity3 S95n65frame S00n65prep harness.sh 2>/dev/null || true

rm -f rootfs-with.ext4 rootfs-without.ext4
cp --sparse=always "$SRC" rootfs-with.ext4
cp --sparse=always "$SRC" rootfs-without.ext4

R=rootfs-with.ext4
"$DBG" -w -R "rm /usr/bin/xweetx-session" $R
"$DBG" -w -R "write $N/xweetx-session /usr/bin/xweetx-session" $R
"$DBG" -w -R "write $N/sugar-zygote-watch /usr/bin/sugar-zygote-watch" $R
"$DBG" -w -R "write $N/sugar-zygote /usr/bin/sugar-zygote" $R
"$DBG" -w -R "mkdir /usr/lib/sugar-zygote" $R 2>/dev/null || true
"$DBG" -w -R "write $N/zygote.py /usr/lib/sugar-zygote/zygote.py" $R
"$DBG" -w -R "rm /usr/bin/sugar-activity3" $R
"$DBG" -w -R "write $N/sugar-activity3 /usr/bin/sugar-activity3" $R
"$DBG" -w -R "write $N/S95n65frame /etc/init.d/S95n65frame" $R
"$DBG" -w -R "write $N/S00n65prep /etc/init.d/S00n65prep" $R
"$DBG" -w -R "write $N/xwaitframe.py /root/xwaitframe.py" $R

R2=rootfs-without.ext4
"$DBG" -w -R "write $N/S95n65frame /etc/init.d/S95n65frame" $R2
"$DBG" -w -R "write $N/xwaitframe.py /root/xwaitframe.py" $R2

echo "=== modes/owners debugfs left behind (WITH arm) ==="
for f in /usr/bin/xweetx-session /usr/bin/sugar-zygote-watch /usr/bin/sugar-activity3 /etc/init.d/S95n65frame /etc/init.d/S00n65prep /root/xwaitframe.py /usr/lib/sugar-zygote/zygote.py; do
  echo "--- $f"; "$DBG" -R "stat $f" $R 2>&1 | grep -E 'type:|mode:|owner|gid' | head -4
done
ls -la rootfs-with.ext4 rootfs-without.ext4