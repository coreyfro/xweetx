#!/usr/bin/env python3
"""n95-stage.py -- stage the N95 kernel files the way N91 staged its own.

Inputs: the fresh build's images/zImage.mmp3-olpc-xo-4 (zImage with the board
DTB appended), the build tree's own copy of that DTB, and the build tree's
bare arch/arm/boot/zImage (the images/ copy's header end field was raised by
the OFW fix to cover the appended DTB, so it cannot serve as the bare source).
Outputs, all under
~/n95-kernel/ (kept ready, per N95 step 3 -- NOT deployed anywhere):

  zImage.n95   the bare zImage (the build tree's arch/arm/boot/zImage; its
               header ends at its own end, and images/ copy == this file with
               the DTB appended and the header end field raised)
  board.dtb    the DTB exactly as the build appended it
  one.dtb      board DTB + " crashkernel=128M@512M" (keeps nr_cpus=1 -- the
               real-machine shape, N91's "one")
  two.dtb      board DTB with "nr_cpus=1 " removed + crashkernel (N91's "two")
  one.z        zImage.n95 + one.dtb, header fixed for OFW
  two.z        zImage.n95 + two.dtb, header fixed for OFW
  sha256sums.txt

The DTB variants go through dtc -I dtb -O dts / -I dts -O dtb (the round trip
N91's file sizes show it used: orig 16,478 -> one 16,502 -> two 16,490, i.e.
exactly the bootargs string deltas). Content is verified after the round trip:
the DTB totalsize field must equal the file length and the bootargs must read
back exactly as intended. The zimage-dtb-fix.py used for the .z headers is the
repo's own (idempotent, refuses anything that is not a zImage with a DTB
directly after the declared end).
"""
import os
import re
import struct
import subprocess
import sys

EXT = os.path.expanduser("~/Build/Apps/xweetx")
STAGE = os.path.expanduser("~/n95-kernel")
CRASH = " crashkernel=128M@512M"         # the space in front belongs to it


def sh(cmd, **kw):
    r = subprocess.run(cmd, shell=True, capture_output=True, text=True, **kw)
    if r.returncode != 0:
        sys.exit(f"FAIL: {cmd}\n{r.stderr[:500]}")
    return r.stdout


def dtb_totalsize(path):
    d = open(path, "rb").read()
    if d[:4] != b"\xd0\x0d\xfe\xed":
        sys.exit(f"{path}: not a DTB")
    return struct.unpack(">I", d[4:8])[0], len(d)


def main():
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    new_z, build_dtb, bare_z = sys.argv[1], sys.argv[2], sys.argv[3]
    os.makedirs(STAGE, exist_ok=True)

    full = open(new_z, "rb").read()
    bare = open(bare_z, "rb").read()
    print(f"build zImage: {len(full)} bytes; bare zImage: {len(bare)} bytes")

    # the bare image's own header must end at its own end (the build tree's
    # arch/arm/boot/zImage; the images/ copy had its end field fixed upward
    # to cover the appended DTB, so it must NOT be used as the bare source)
    magic, start, end = struct.unpack_from("<III", bare, 0x24)
    if magic != 0x016F2818 or end != len(bare):
        sys.exit("bare zImage header does not end at its own end -- wrong file")

    # 1. the appended DTB: the build tree's copy must match the tail exactly
    bd = open(build_dtb, "rb").read()
    ts, bl = dtb_totalsize(build_dtb)
    if bl != ts:
        sys.exit(f"build DTB inconsistent: totalsize {ts} vs length {bl}")
    if not full.endswith(bd):
        sys.exit("build DTB does not match the tail of the build zImage -- "
                 "wrong DTB?")
    if len(full) != len(bare) + len(bd):
        sys.exit("bare + DTB != build zImage length")
    # the images/ copy differs from bare only in the header's end field
    # (0x2c..0x30), which the OFW fix raised to cover the DTB
    if full[:0x2C] != bare[:0x2C] or full[0x30:len(bare)] != bare[0x30:]:
        sys.exit("bare zImage is not the images/ zImage minus the DTB")
    print(f"appended DTB verified: {len(bd)} bytes (totalsize ok)")

    # 2. stage the bare image and the board DTB
    p = os.path.join(STAGE, "zImage.n95")
    open(p, "wb").write(bare)
    open(os.path.join(STAGE, "board.dtb"), "wb").write(bd)
    print(f"zImage.n95: {len(bare)} bytes (header self-consistent)")

    # 3. DTB variants via dtc round trip
    d = os.path.join(STAGE, "board.dts")
    sh(f"dtc -I dtb -O dts -o {d} {os.path.join(STAGE, 'board.dtb')} 2>/dev/null")
    dts = open(d).read()
    m = re.search(r'bootargs = "([^"]*)"', dts)
    if not m:
        sys.exit("no bootargs in the DTB")
    base = m.group(1)
    if "nr_cpus=1" not in base:
        sys.exit("board DTB lost its nr_cpus=1 -- unexpected")
    one_args = base + CRASH                  # keep nr_cpus=1, add crashkernel
    two_args = base.replace("nr_cpus=1 ", "").replace("nr_cpus=1", "") + CRASH

    for name, args in (("one", one_args), ("two", two_args)):
        open(d, "w").write(dts.replace(base, args, 1))
        out = os.path.join(STAGE, f"{name}.dtb")
        sh(f"dtc -I dts -O dtb -o {out} {d} 2>/dev/null")
        ts2, bl2 = dtb_totalsize(out)
        if bl2 != ts2:
            sys.exit(f"{name}.dtb inconsistent: totalsize {ts2} vs {bl2}")
        back = sh(f"dtc -I dtb -O dts {out} 2>/dev/null")
        got = re.search(r'bootargs = "([^"]*)"', back).group(1)
        if got != args:
            sys.exit(f"{name}.dtb bootargs mismatch:\n want {args}\n  got {got}")
        print(f"{name}.dtb: {bl2} bytes, bootargs verified")

    # 4. the .z files: bare zImage + variant DTB, OFW header fixed
    for name in ("one", "two"):
        z = os.path.join(STAGE, f"{name}.z")
        with open(z, "wb") as f:
            f.write(bare)
            f.write(open(os.path.join(STAGE, f"{name}.dtb"), "rb").read())
        sh(f"python3 -I {EXT}/scripts/zimage-dtb-fix.py {z}")
        sh(f"python3 -I {EXT}/scripts/zimage-dtb-fix.py --check {z}")
        print(f"{name}.z: {os.path.getsize(z)} bytes, header checked")

    # 5. sums
    lines = []
    for f in sorted(os.listdir(STAGE)):
        if f.endswith((".z", ".dtb")) or f == "zImage.n95":
            h = sh(f"sha256sum {os.path.join(STAGE, f)}").split()[0]
            lines.append(f"{h}  {f}")
    open(os.path.join(STAGE, "sha256sums.txt"), "w").write("\n".join(lines) + "\n")
    print("\n".join(lines))
    print(f"staged in {STAGE}")


if __name__ == "__main__":
    main()