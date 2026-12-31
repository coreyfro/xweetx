#!/bin/bash
# D112 VM round (A-426 §4): XO-1 VM with a QEMU usb-net device. v4.
# - pci-ohci (NOT uhci: guest kernel has no CONFIG_USB_UHCI_HCD; NOT
#   usb-ehci: QEMU refuses a full-speed usb-net on an EHCI port)
# - rootfs copy: n46-lan leftover profile removed, d112-eth0 DHCP profile added
# - serial via chardev socket (live console) + logfile
# - loglevel=7 so USB enumeration is visible on the console
# - nUsb gets its own subnet (10.0.3.0/24): two qemu user netdevs on the
#   same 10.0.2.0/24 would both hand the guest 10.0.2.15 -> route confusion
# - run3/ fresh dir: no stale sockets to fight
set -u
WT="$HOME/d112-vm"
KERN="$HOME/d74/kernels/var-618-vm-6.18.70.xo1"
QEMU="$HOME/qemu-fixed/bin/qemu-system-i386"

for f in "$WT/base-rootfs.img" "$WT/base-boot.img" "$WT/base-home.img" "$KERN" "$QEMU"; do
    [ -e "$f" ] || { echo "GUARD: missing $f" >&2; exit 3; }
done
if [ -f "$WT/qemu.pid" ]; then
    OLD_PID=$(cat "$WT/qemu.pid" 2>/dev/null)
    if [ -n "$OLD_PID" ] && kill -0 "$OLD_PID" 2>/dev/null; then
        echo "GUARD: qemu pid $OLD_PID alive" >&2; exit 3
    fi
fi
mkdir -p "$WT/run3"

echo "=== d112-vm launch $(date '+%F %T %z') ==="
exec "$QEMU" -M pc -cpu pentium2 -m 384 -smp 1 \
    -kernel "$KERN" \
    -append "console=ttyS0,115200 root=/dev/vda rw rootwait loglevel=7" \
    -drive "file=$WT/base-rootfs.img,format=raw,if=virtio" \
    -drive "file=$WT/base-boot.img,format=raw,if=virtio" \
    -drive "file=$WT/base-home.img,format=raw,if=virtio" \
    -netdev user,id=nMgmt,hostfwd=tcp:127.0.0.1:2250-:22 \
    -device virtio-net-pci,netdev=nMgmt \
    -netdev user,id=nUsb,net=10.0.3.0/24,hostfwd=tcp:127.0.0.1:2252-:22 \
    -device pci-ohci \
    -device usb-net,netdev=nUsb,id=usbnic0 \
    -display none \
    -chardev "socket,id=ser0,path=$WT/run3/con.sock,server=on,wait=off,logfile=$WT/console.log,logappend=off" \
    -serial chardev:ser0 \
    -monitor "unix:$WT/run3/mon.sock,server,nowait" \
    -pidfile "$WT/qemu.pid"