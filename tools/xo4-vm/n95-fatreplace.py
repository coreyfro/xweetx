#!/usr/bin/env python3
"""n95-fatreplace.py -- replace one file inside a FAT32 partition image.

N95 needs the virtual XO-4's boot partition to carry the new kernel without
mtools (not installed on smarty) and without root (no mount). This tool does
the FAT32 surgery directly on a partition image:

  n95-fatreplace.py <boot.img> <NAME.EXT> <newfile>

It finds the 8.3 directory entry for NAME.EXT, then either overwrites the
existing cluster chain in place (new file fits) or allocates a fresh free run
from the FAT, rewrites the directory entry, and frees the old chain. Both FAT
copies are updated. After writing it re-reads the file through the new chain
and compares byte for byte with the source; exit 0 only on an exact match.

Only ever run this on a scratch copy of a boot partition (N88's d84.img and
the shipped images stay as they are).
"""
import struct
import sys

EOF_MARK = 0x0FFFFFF8


def main():
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    img_path, name, new_path = sys.argv[1], sys.argv[2].upper(), sys.argv[3]

    d = bytearray(open(img_path, "rb").read())
    bps = struct.unpack("<H", bytes(d[11:13]))[0]
    spc = d[13]
    rsvd = struct.unpack("<H", bytes(d[14:16]))[0]
    nfats = d[16]
    fatsize = struct.unpack("<I", bytes(d[36:40]))[0]
    rootclus = struct.unpack("<I", bytes(d[44:48]))[0]
    datastart = (rsvd + nfats * fatsize) * bps
    clus_size = spc * bps
    total_cl = (len(d) - datastart) // clus_size
    print(f"bps={bps} spc={spc} rsvd={rsvd} nfats={nfats} fatsize={fatsize} "
          f"root={rootclus} datastart={datastart} clusters={total_cl}")

    def fat_off():
        return rsvd * bps

    def fat_get(c):
        return struct.unpack("<I", bytes(d[fat_off() + c * 4: fat_off() + c * 4 + 4]))[0] & 0x0FFFFFFF

    def fat_set(c, v):
        struct.pack_into("<I", d, fat_off() + c * 4, v & 0x0FFFFFFF)

    def clus_off(c):
        return datastart + (c - 2) * clus_size

    def chain(first):
        out, c = [], first
        while 2 <= c < 0x0FFFFFF8 and len(out) < total_cl + 2:
            out.append(c)
            c = fat_get(c)
        return out

    def find_entry(dir_clus, target):
        """Return (offset, name, first, size) of the 8.3 entry, or None."""
        off = clus_off(dir_clus)
        for i in range(0, clus_size, 32):
            e = bytes(d[off + i: off + i + 32])
            if e[0] == 0:
                return None
            if e[0] in (0x41, 0x05) or e[11] == 0x0F or e[11] == 0x08:
                continue  # LFN / deleted-marker / volume label
            # 8.3 storage is NAME(8) + EXT(3), space padded; the dot exists
            # only in the reconstructed form ("ZIMAGE  XO4" -> "ZIMAGE.XO4")
            nm = e[0:8].decode("cp437", "replace").strip()
            ext = e[8:11].decode("cp437", "replace").strip()
            if ext:
                nm += "." + ext
            if nm == target:
                hi = struct.unpack("<H", e[20:22])[0]
                lo = struct.unpack("<H", e[26:28])[0]
                sz = struct.unpack("<I", e[28:32])[0]
                return off + i, nm, ((hi & 0xFFFF) << 16) | lo, sz
        return None

    # Root -> find the BOOT directory, then the file inside it.
    ent = find_entry(rootclus, "BOOT")
    if ent is None:
        sys.exit("no BOOT directory in root")
    boot_dir_clus = ent[2]
    ent = find_entry(boot_dir_clus, name)
    if ent is None:
        sys.exit(f"no {name} in BOOT")
    ent_off, _, first, old_size = ent
    new_size = len(open(new_path, "rb").read())
    print(f"{name}: old size={old_size} first={first} -> new size={new_size}")

    old_chain = chain(first)
    need = (new_size + clus_size - 1) // clus_size
    have = len(old_chain)

    if need <= have:
        # Overwrite in place; free any clusters the old file no longer needs.
        new_first = old_chain[0]
        for c in old_chain[need:]:
            fat_set(c, 0)
    else:
        # Allocate a fresh contiguous free run, then free the old chain.
        run, runlen = None, 0
        c = 2
        while c < 2 + total_cl:
            if fat_get(c) == 0:
                if runlen == 0:
                    run = c
                runlen += 1
                if runlen >= need:
                    break
            else:
                run, runlen = None, 0
            c += 1
        if run is None or runlen < need:
            sys.exit("no free run big enough")
        new_first = run
        for k in range(need):
            fat_set(run + k, run + k + 1 if k < need - 1 else EOF_MARK)
        for c in old_chain:
            fat_set(c, 0)

    # Write the new file's data through the (new) chain.
    data = open(new_path, "rb").read()
    pos = 0
    for k in range(need):
        chunk = data[pos:pos + clus_size]
        d[clus_off(new_first + k): clus_off(new_first + k) + clus_size] = \
            chunk + b"\x00" * (clus_size - len(chunk))
        pos += clus_size

    # Rewrite the directory entry: first cluster + size. Keep name/attr/times.
    e = ent_off
    struct.pack_into("<H", d, e + 20, (new_first >> 16) & 0xFFFF)
    struct.pack_into("<H", d, e + 26, new_first & 0xFFFF)
    struct.pack_into("<I", d, e + 28, new_size)

    # Second FAT copy (nfats >= 2): mirror the first.
    if nfats >= 2:
        fat2 = (rsvd + fatsize) * bps
        for c in range(2, 2 + total_cl):
            struct.pack_into("<I", d, fat2 + c * 4,
                             struct.unpack("<I", bytes(d[fat_off() + c * 4: fat_off() + c * 4 + 4]))[0])

    open(img_path, "wb").write(bytes(d))

    # Verify: re-read through the new chain and compare byte for byte.
    d2 = open(img_path, "rb").read()
    def fat_get2(c):
        return struct.unpack("<I", d2[fat_off() + c * 4: fat_off() + c * 4 + 4])[0] & 0x0FFFFFFF
    out, c = b"", new_first
    while 2 <= c < 0x0FFFFFF8:
        out += d2[clus_off(c): clus_off(c) + clus_size]
        c = fat_get2(c)
        if len(out) >= new_size:
            break
    ok = out[:new_size] == data
    print(f"verify: {'MATCH' if ok else 'MISMATCH'} ({len(out[:new_size])} bytes read back)")
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()