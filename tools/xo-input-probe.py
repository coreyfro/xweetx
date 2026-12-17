# XO-1 input probe (A-103): what the touchpad and the special keys really send.
# Run from smarty:  ssh root@192.168.3.152 python3 -u - < tools/xo-input-probe.py
# Then press each brightness key, each volume key, touch and drag on the pad, click both pad buttons.
# Ctrl+C ends it. Reads only; changes nothing.
import glob, os, re, select, struct
try:
    print("hgpk_mode:", open("/sys/bus/serio/devices/serio1/hgpk_mode").read().strip())
except OSError as e:
    print("hgpk_mode: unreadable", e)
names = {}
for blk in open("/proc/bus/input/devices").read().split("\n\n"):
    n = re.search(r'N: Name="(.*)"', blk); h = re.search(r"(event\d+)", blk)
    if n and h: names["/dev/input/" + h.group(1)] = n.group(1)
fds = {}
for p in sorted(glob.glob("/dev/input/event*")):
    fds[os.open(p, os.O_RDONLY)] = p
    print("device", p, names.get(p, "?"))
print("--- press keys, touch the pad, click its buttons; Ctrl+C to stop ---")
seen = set()
while True:
    for fd in select.select(list(fds), [], [])[0]:
        d = os.read(fd, 4096)
        for i in range(0, len(d) - 15, 16):
            _, _, t, c, v = struct.unpack("IIHHi", d[i:i + 16])
            if t == 1 and v != 2:
                print(fds[fd], names.get(fds[fd], "?"), "KEY code", c, "down" if v else "up")
            elif t in (2, 3) and (fds[fd], t, c) not in seen:
                seen.add((fds[fd], t, c))
                print(fds[fd], names.get(fds[fd], "?"), "REL" if t == 2 else "ABS", "axis", c, "moving (first event)")
