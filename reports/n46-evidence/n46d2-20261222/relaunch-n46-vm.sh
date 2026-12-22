#!/bin/sh
# relaunch-n46-vm.sh <a|b> — restart an N46 VM after the quit-command incident.
# B listens on 127.0.0.1:4444 (LAN pair); A connects to it. Start B FIRST.
V="$1"
case "$V" in
  a) D="$HOME/n46-vm-a"; LAN="connect=127.0.0.1:4444"; MACL=52:54:00:46:00:01; MACM=52:54:00:46:00:11; PORT=2246 ;;
  b) D="$HOME/n46-vm-b"; LAN="listen=127.0.0.1:4444";  MACL=52:54:00:46:00:02; MACM=52:54:00:46:00:12; PORT=2247 ;;
  *) echo "usage: $0 a|b"; exit 2 ;;
esac
if pgrep -f "n46-vm-$V/rootfs.img" >/dev/null 2>&1; then
  echo "ALREADY-RUNNING n46-vm-$V"; exit 0
fi
mkdir -p "$D/run"
setsid nohup qemu-system-i386 \
  -M pc -cpu pentium2 -m 256 -smp 1 \
  -kernel "$HOME/d74/kernels/var-618-vm.xo1" \
  -append "console=ttyS0,115200 root=/dev/vda rw rootwait loglevel=4" \
  -drive "file=$D/rootfs.img,format=raw,if=virtio" \
  -drive "file=$D/boot.img,format=raw,if=virtio" \
  -drive "file=$D/home.img,format=raw,if=virtio" \
  -netdev "socket,id=nLan,$LAN" -device "virtio-net-pci,netdev=nLan,mac=$MACL" \
  -netdev "user,id=nMgmt,hostfwd=tcp:127.0.0.1:$PORT-:22" -device "virtio-net-pci,netdev=nMgmt,mac=$MACM" \
  -display none -serial "file:$D/console.log" \
  -monitor "unix:$D/run/mon.sock,server,nowait" -pidfile "$D/qemu.pid" \
  >> "$D/qemu-out.log" 2>&1 < /dev/null &
echo "LAUNCHED n46-vm-$V pid=$!"
