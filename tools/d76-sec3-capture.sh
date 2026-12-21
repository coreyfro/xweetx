#!/bin/sh
# d76-sec3-capture.sh -- A-166 item 3: READ-ONLY register capture on .93 (7.3.9, k73d61).
# Never writes a register. Runs under busybox ash. All sections independent.
echo "=== IDENTITY GATE (A-165) ==="
uname -a
echo "--- MACs (expect 00:17:c4:2b:e7:47 and 00:10:60:33:29:e6) ---"
for d in /sys/class/net/*/address; do echo "$d = $(cat $d 2>/dev/null)"; done
echo "--- uptime ---"
uptime

echo; echo "=== DEBUGFS GPIO (DCONLOAD = cs5535-gpio line 11) ==="
echo "debugfs in /proc/filesystems: $(grep -c debugfs /proc/filesystems 2>/dev/null)"
mountpoint -q /sys/kernel/debug 2>/dev/null || mount -t debugfs none /sys/kernel/debug 2>/dev/null
cat /sys/kernel/debug/gpio 2>/dev/null || echo "UNAVAILABLE: debugfs gpio (kernel may lack CONFIG_DEBUG_FS)"

echo; echo "=== /proc/ioports (cs5535-gpio region) ==="
grep -i "gpio\|cs5535" /proc/ioports 2>/dev/null || cat /proc/ioports 2>/dev/null | head -30

echo; echo "=== RAW CS5535 GPIO LOW BANK (bit 11; PORT READS ONLY) ==="
# ioports prints HEX ranges ("1000-10ff : cs5535-gpio"); treat the base as hex.
GPIOBASE=$(awk '/[Gg][Pp][Ii][Oo]|cs5535/ {print $1; exit}' /proc/ioports 2>/dev/null | cut -d- -f1)
if [ -n "$GPIOBASE" ] && [ -e /dev/port ]; then
  echo "base (from ioports, HEX) = 0x$GPIOBASE"
  for reg in 0x00:OUTPUT_VAL 0x04:OUTPUT_ENABLE 0x08:OUTPUT_OPEN_DRAIN 0x0c:OUTPUT_INVERT; do
    off=${reg%%:*}; name=${reg##*:}
    val=$(dd if=/dev/port bs=1 skip=$(( 0x$GPIOBASE + off )) count=4 2>/dev/null | od -A n -t x4 | tr -d ' ')
    echo "$name ($off) = $val"
  done
  echo "bit 11 (DCON_LOAD): OUTPUT_VAL bit11 = level the CPU drives; OUTPUT_ENABLE bit11 = CPU drives the pin when 1"
  echo "(sanity: a real chip read should NOT be all-ff across every register; all-ff = read failed/wrong port)"
else
  echo "UNAVAILABLE: no ioports base found or no /dev/port (GPIOBASE='$GPIOBASE')"
fi

echo; echo "=== DCON SYSFS ==="
for f in /sys/devices/platform/dcon/*; do
  [ -f "$f" ] && echo "$f = $(cat $f 2>/dev/null)"
done

echo; echo "=== LSPCI 00:01.1 (display; BARs) ==="
lspci -v -s 00:01.1 2>/dev/null || { lspci -n 2>/dev/null; echo "UNAVAILABLE: verbose lspci"; }

echo; echo "=== LX DC + VP REGISTERS (read-only /dev/mem; DC=BAR2+4*idx, VP=BAR3+8*idx per lxfb.h) ==="
# This card's lspci is a busybox applet: no -v/-s. BARs come from the sysfs
# resource file instead (line 1..4 = BAR0..BAR3, "start end flags", hex).
RES=/sys/bus/pci/devices/0000:00:01.1/resource
if [ -r "$RES" ]; then
  cat -n "$RES"
  BAR2=$(awk 'NR==3 {print $1}' "$RES")
  BAR3=$(awk 'NR==4 {print $1}' "$RES")
else
  echo "UNAVAILABLE: $RES not readable"; BAR2=""; BAR3=""
fi
echo "BAR2 (DC) = $BAR2   BAR3 (VP) = $BAR3"
rd() { # rd <addr-decimal> <label>
  addr=$1
  if command -v devmem >/dev/null 2>&1; then
    v=$(devmem $(printf "0x%x" "$addr") 32 2>/dev/null)
  else
    v=$(dd if=/dev/mem bs=1 skip="$addr" count=4 2>/dev/null | od -A n -t x4 | tr -d ' ')
  fi
  echo "$2 @ $(printf "0x%x" "$addr") = ${v:-READ-FAIL}"
}
b2=${BAR2#0x}; b3=${BAR3#0x}
if [ -n "$b2" ] && [ -n "$b3" ] && [ "$b2" != "0x00000000" ] && [ "$b3" != "0x00000000" ]; then
  b2=$(( 0x$b2 )); b3=$(( 0x$b3 ))
  # DC registers (indices per lxfb.h enum dc_registers, byte offset = 4*index)
  rd $(( b2 + 0x04 )) "DC_GENERAL_CFG"
  rd $(( b2 + 0x08 )) "DC_DISPLAY_CFG"
  rd $(( b2 + 0x10 )) "DC_FB_ST_OFFSET"
  rd $(( b2 + 0x18 )) "DC_CURS_ST_OFFSET"
  rd $(( b2 + 0x30 )) "DC_LINE_SIZE"
  rd $(( b2 + 0x34 )) "DC_GFX_PITCH"
  rd $(( b2 + 0x5c )) "DC_FB_ACTIVE"
  rd $(( b2 + 0x60 )) "DC_CURSOR_X"
  rd $(( b2 + 0x64 )) "DC_CURSOR_Y"
  # VP registers (byte offset = 8*index)
  i=0
  while [ $i -le 15 ]; do
    off=$(( i * 8 ))
    rd $(( b3 + off )) "VP_reg$i"
    i=$(( i + 1 ))
  done
  echo "VP key indices: 1=DCFG(+8) 10=MISC(+0x50) 11=CCS(+0x58) 12=VYS(+0x60) 13=VXS(+0x68) 15=VDC(+0x78)"
else
  echo "UNAVAILABLE: BAR2/BAR3 missing or zero"
fi

echo; echo "=== FB0 CONTEXT ==="
ls /sys/class/graphics/fb0/ 2>/dev/null | head
for f in stride bits_per_pixel virtual_x virtual_y xres yres; do
  [ -f /sys/class/graphics/fb0/$f ] && echo "fb0/$f = $(cat /sys/class/graphics/fb0/$f)"
done
echo; echo "=== CAPTURE DONE (read-only; no register was written) ==="