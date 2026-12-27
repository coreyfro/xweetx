# Sourced by the original's own initramfs (dash), as /pre-pivot/05ogclick.sh, when its flash is already mounted.
# 1. Take the SD controller away, so the original neither sees nor can touch our card.
# 2. Start ogclick. If either fails, restart at once: that brings our own system back.
og_back() { echo "ogclick: $1; restarting" >/dev/console; sync; echo b >/proc/sysrq-trigger; sleep 60; }
case "$root" in
	mtd*)
		for d in /sys/bus/pci/drivers/sdhci-pci/0000:*; do
			[ -e "$d" ] && echo "${d##*/}" >/sys/bus/pci/drivers/sdhci-pci/unbind
		done
		for d in /sys/block/mmcblk*; do [ -e "$d" ] && og_back "the card is still there"; done ;;
esac
for d in "$NEWROOT"/versions/run/*/lib/modules/*/kernel/drivers/input/misc/uinput.ko \
	 "$NEWROOT"/lib/modules/*/kernel/drivers/input/misc/uinput.ko; do
	[ -f "$d" ] && insmod "$d" && break
done
i=0
while [ ! -c /dev/uinput ] && [ $i -lt 50 ]; do sleep 0.1; i=$((i + 1)); done
/og/ogclick /og/plan </dev/null >/dev/null 2>&1 || og_back "the helper failed"
