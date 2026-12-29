#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""check-bootmedia.py IMAGE_OR_DEVICE [--expect BOOTFILES.sha256] [--signature 0x4f4c5043]

Read-only check of an OLPC Modern SD card / boot stick (or its .img file), for
everything the XO firmware tripped over in M0 (2026-11-10):
  * MBR partition 1 is type 0x0C (FAT32 LBA) and bootable
  * the filesystem in it really is FAT32, by the FAT specification's cluster count AND by
    Open Firmware's own count (ofw/fs/fatfs/device.fth: it does not subtract the reserved and
    FAT sectors, so a FAT16 volume within a few hundred clusters of 65525 is parsed as FAT32;
    that is what scrambled the 2026-11-09 card)
  * \\boot holds olpc.fth, the active and alternate kernels (bzimage/bzalt.xo1, zimage/zalt.xo4), 8.3 names
    (no FAT long-name entries: the XO-1 firmware cannot read them)
  * with --expect: each boot file's SHA-256 matches the build's BOOTFILES.sha256
Opens the target read-only and never writes.  A target that is not an XOBOOT
layout (e.g. a stock OLPC release image with all-ext partitions) is reported
as such and exits 1 -- no traceback (N13, A-76).  Exit status 0 = PASS.
"""
import argparse
import hashlib
import struct
import sys

WANT = ["olpc.fth", "bzimage.xo1", "zimage.xo4", "bzalt.xo1", "zalt.xo4"]
WANT_XO4 = ["olpc.fth", "zimage.xo4", "zalt.xo4"]    # an image for the XO-4 alone (mk-xo4-sdimage.sh)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("target")
    ap.add_argument("--expect", help="BOOTFILES.sha256 written by mk-sdimage.sh")
    ap.add_argument("--signature", help="expected MBR disk signature, e.g. 0x4f4c5043 (card) or 0x4f4c5342 (stick)")
    ap.add_argument("--xo4", action="store_true", help="an image for the XO-4 alone: no XO-1 kernels expected")
    a = ap.parse_args()
    bad = []

    def fail(msg):
        bad.append(msg)
        print("FAIL", msg)

    with open(a.target, "rb") as f:
        def rd(off, n):
            f.seek(off)
            return f.read(n)

        mbr = rd(0, 512)
        if mbr[510:512] != b"\x55\xaa":
            fail("no MBR boot signature")
            return finish(bad)
        sig = struct.unpack("<I", mbr[440:444])[0]
        print(f"MBR disk signature {sig:#010x}")
        if a.signature and sig != int(a.signature, 16):
            fail(f"disk signature {sig:#010x}, expected {a.signature}")
        p1 = mbr[446:462]
        boot, ptype = p1[0], p1[4]
        start = struct.unpack("<I", p1[8:12])[0]
        print(f"partition 1: type {ptype:#04x}, bootable {boot == 0x80}, starts at sector {start}")
        if ptype != 0x0C:
            fail(f"partition 1 type {ptype:#04x}, expected 0x0c (FAT32 LBA): not an XOBOOT layout")
            return finish(bad)
        if boot != 0x80:
            fail("partition 1 not marked bootable")

        base = start * 512
        bs = rd(base, 512)
        if len(bs) < 512:
            fail(f"cannot read 512 bytes at sector {start}: not an XOBOOT layout")
            return finish(bad)
        if bs[510:512] != b"\x55\xaa":
            fail("partition 1 has no FAT boot sector (missing 0x55AA signature): not an XOBOOT layout")
            return finish(bad)
        bps = struct.unpack("<H", bs[11:13])[0]
        spc = bs[13]
        res = struct.unpack("<H", bs[14:16])[0]
        nfats = bs[16]
        rootents = struct.unpack("<H", bs[17:19])[0]
        fsz16 = struct.unpack("<H", bs[22:24])[0]
        tot = struct.unpack("<H", bs[19:21])[0] or struct.unpack("<I", bs[32:36])[0]
        fsz = fsz16 or struct.unpack("<I", bs[36:40])[0]
        if not (bps and spc and res and nfats and fsz):
            fail(f"partition 1 boot sector is not a FAT BPB (bytes/sector={bps}, sectors/cluster={spc}, "
                 f"reserved={res}, FATs={nfats}, FAT length={fsz}): not an XOBOOT layout")
            return finish(bad)
        rootsecs = (rootents * 32 + bps - 1) // bps
        clusters = (tot - res - nfats * fsz - rootsecs) // spc
        kind = "FAT12" if clusters < 4085 else "FAT16" if clusters < 65525 else "FAT32"
        print(f"filesystem: {kind} ({clusters} clusters of {spc * bps} bytes), label {bs[71:82] if kind == 'FAT32' else bs[43:54]}")
        ofw_clusters = (tot - rootsecs) // spc        # Open Firmware's bpb>device arithmetic
        ofw_kind = "FAT12" if ofw_clusters < 4085 else "FAT16" if ofw_clusters < 65525 else "FAT32"
        if ofw_kind != kind:
            fail(f"Open Firmware would count {ofw_clusters} clusters and parse this {kind} volume as {ofw_kind}")
        if kind != "FAT32" or fsz16 != 0:
            fail(f"filesystem is {kind}, but partition type says FAT32")
            return finish(bad)

        fat_off = base + res * bps
        data_off = base + (res + nfats * fsz) * bps
        csize = spc * bps

        def chain(c):
            while 2 <= c < 0x0FFFFFF8:
                yield c
                c = struct.unpack("<I", rd(fat_off + 4 * c, 4))[0] & 0x0FFFFFFF

        def read_dir(c):
            raw = b"".join(rd(data_off + (x - 2) * csize, csize) for x in chain(c))
            for i in range(0, len(raw), 32):
                e = raw[i:i + 32]
                if e[0] == 0:
                    break
                yield e

        def name83(e):
            n, x = e[0:8].decode("ascii", "replace").rstrip(), e[8:11].decode("ascii", "replace").rstrip()
            return (n + ("." + x if x else "")).lower()

        def first_cluster(e):
            return struct.unpack("<H", e[26:28])[0] | struct.unpack("<H", e[20:22])[0] << 16

        rootc = struct.unpack("<I", bs[44:48])[0]
        bootdir = next((e for e in read_dir(rootc) if e[0] != 0xE5 and e[11] & 0x10 and name83(e) == "boot"), None)
        if bootdir is None:
            fail("no \\boot directory")
            return finish(bad)
        entries, lfn = {}, 0
        for e in read_dir(first_cluster(bootdir)):
            if e[0] == 0xE5:
                continue
            if e[11] == 0x0F:
                lfn += 1
                continue
            if e[11] & 0x18:
                continue
            entries[name83(e)] = e
        print("\\boot:", ", ".join(f"{n} ({struct.unpack('<I', e[28:32])[0]} B)" for n, e in sorted(entries.items())))
        if lfn:
            fail(f"\\boot has {lfn} long-file-name entries (XO-1 firmware can't read them)")
        for n in WANT_XO4 if a.xo4 else WANT:
            if n not in entries:
                fail(f"\\boot\\{n} missing")

        expect = {}
        if a.expect:
            for line in open(a.expect):
                h, n = line.split()
                expect[n.lstrip("*")] = h
        for n, h in expect.items():
            e = entries.get(n)
            if e is None:
                continue
            size = struct.unpack("<I", e[28:32])[0]
            data = b"".join(rd(data_off + (x - 2) * csize, csize) for x in chain(first_cluster(e)))[:size]
            got = hashlib.sha256(data).hexdigest()
            if got == h:
                print(f"ok   {n} sha256 matches")
            else:
                fail(f"{n} sha256 {got[:16]}... != expected {h[:16]}...")

        # XO-4 kernels: Open Firmware copies only the range the zImage header declares (ofw
        # cpu/arm/linux.fth, init-zimage?); the appended device tree must be inside it.
        for n, e in sorted(entries.items()):
            if not n.endswith(".xo4"):
                continue
            size = struct.unpack("<I", e[28:32])[0]
            head = b"".join(rd(data_off + (x - 2) * csize, csize) for x in list(chain(first_cluster(e)))[:1])[:0x30]
            if len(head) < 0x30 or struct.unpack_from("<I", head, 0x24)[0] != 0x016F2818:
                fail(f"{n}: not an ARM zImage")
                continue
            zstart, zend = struct.unpack_from("<II", head, 0x28)
            if zend - zstart == size:
                print(f"ok   {n} zImage header covers the whole file (device tree loaded)")
            else:
                fail(f"{n}: zImage header covers {zend - zstart} of {size} bytes: the firmware drops the "
                     f"appended device tree (scripts/zimage-dtb-fix.py)")
    return finish(bad)


def finish(bad):
    print("PASS" if not bad else f"FAIL ({len(bad)} problem(s))")
    return 0 if not bad else 1


if __name__ == "__main__":
    sys.exit(main())
