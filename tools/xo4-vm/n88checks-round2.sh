#!/bin/sh
# n88checks-round2.sh -- second run: let the machine boot, then `reboot`.
# Acceptance (N88 card step 3): the chip log says "EC command 4b", not 4c.
# On the virtual XO-4 the board model treats 4b as a shutdown request too
# (xo4.c: 0x4b/0x4c/0x28 -> qemu_system_shutdown_request), so QEMU exiting
# here is expected; the proof is the 4b line in the chip log. The "comes back
# again" half of the claim belongs to the real machine (K54/K55).
# Also pulls /sys/fs/pstore: ramoops is enabled in this kernel, so round 1's
# early-boot Call trace (if it was a panic/oops) may be persisted there.
exec >/root/n88round2.txt 2>&1
echo "round2 start $(date)"
sleep 90
echo "=== second boot confirm ==="; uname -a
echo "=== pstore (round 1 crash logs, if any) ==="
ls -la /sys/fs/pstore/ 2>&1
for f in /sys/fs/pstore/*; do
  [ -f "$f" ] && { echo "--- $f ---"; head -40 "$f"; }
done 2>/dev/null
echo "=== issuing reboot ==="; sync
reboot
echo "reboot rc=$? (only reached if reboot did not take)"
sleep 10
echo "round2 end"