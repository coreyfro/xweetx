#!/usr/bin/env python3
"""sdbench-compare.py — D70 / A-155 §2: one markdown table over N sdbench result dirs.

Reads sdbench result dirs (each holds results.txt key=value + env.txt key=value),
matches the SAME physical card across hosts by its CID (first 24 hex chars = the
first 12 CID bytes: MID/OID/PID/PSN — stable across kernels; the tail bytes and
the decoded date differ between the XO's 2.6.25 kernel and modern ones, per A-155),
and prints one markdown table with one row per card and the hosts side by side.

Columns per host (per the D70 row):
  seqR 1M/64k/4k MB/s | seqW MB/s | randR 4k IOPS (p50/p99/max ms) |
  randR 64k IOPS | randW 4k sync IOPS (p99/max ms) | files stat/s + read/s |
  CPU us per rand-4k read (proc basis, minus the hot_read_4k proc floor)
A final flags column lists any latency max over 1 s (any metric).

D80 addition: a "class (SSR)" column per card, decoded from the sysfs `ssr`
field recorded in env.txt (card_ssr) when a run captured it — the stock XO's
2.6 kernel does not expose it, so those rows show "—". Fields and bit ranges
per the D80 row / A-179; the decode is verified against known cards in
workshop/reports/d80-a2-card-prep-2026-12-21.md §1.

Usage:
  sdbench-compare.py                     # default: workshop/reports/sdbench-*/* result dirs
  sdbench-compare.py DIR [DIR ...]       # each DIR is a result dir or a parent
                                         #   whose subdirs are result dirs
No cards, no sudo, no writes: reads only, prints to stdout.
"""

import os
import re
import sys
from collections import OrderedDict

LAT_KEYS_RE = re.compile(r"_lat_max_ms$")


def parse_kv(path):
    d = {}
    try:
        with open(path) as f:
            for line in f:
                line = line.strip()
                if not line or "=" not in line:
                    continue
                k, v = line.split("=", 1)
                d[k.strip()] = v.strip()
    except OSError:
        pass
    return d


def find_result_dirs(paths):
    """Yield (dirpath, results, env) for every result dir under the given paths."""
    out = []
    seen = set()

    def add(d):
        rp = os.path.join(d, "results.txt")
        if os.path.isfile(rp) and d not in seen:
            seen.add(d)
            out.append((d, parse_kv(rp), parse_kv(os.path.join(d, "env.txt"))))

    if not paths:
        paths = []
        for parent in sorted(
            d for d in os.listdir("workshop/reports") if d.startswith("sdbench-")
            and os.path.isdir(os.path.join("workshop/reports", d))
        ):
            parent = os.path.join("workshop/reports", parent)
            for sub in sorted(os.listdir(parent)):
                add(os.path.join(parent, sub))
        return out

    for p in paths:
        if os.path.isfile(os.path.join(p, "results.txt")):
            add(p)
        elif os.path.isdir(p):
            for sub in sorted(os.listdir(p)):
                add(os.path.join(p, sub))
    return out


def host_of(dirname, env):
    uname = env.get("uname", "")
    parts = uname.split()
    if len(parts) >= 2 and parts[0] == "Linux":
        return parts[1].split(".")[0]
    m = re.match(r"sdbench-(.+?)-(?:XO-)?[^-]+-\d{8}T\d{6}Z$", dirname)
    return m.group(1) if m else dirname


def card_key(env, dirname):
    """Match key: first 12 CID bytes when present; else manfid/oemid/name fallback."""
    cid = env.get("card_cid", "")
    if len(cid) >= 24:
        return cid[:24].lower()
    fid = env.get("card_manfid", "?")
    oid = env.get("card_oemid", "?")
    name = env.get("card_name", "") or dirname
    return "fb:%s-%s-%s" % (fid, oid, name)


def card_label(env, dirname):
    cid = env.get("card_cid", "")
    cid12 = cid[:24] if cid else "?"
    name = env.get("card_name", "")
    m = re.search(r"-(XO-)?([A-Za-z0-9]+(?:[A-Z][a-z]+)*)-\d{8}T", dirname)
    tag = m.group(2) if m else dirname
    label = tag if not name else "%s (%s)" % (tag, name)
    return label, cid12


def num(env_res, key, fmt="%s"):
    v = env_res.get(key)
    if v is None:
        return "—"
    try:
        if fmt in ("%d", "%.0f"):
            return fmt % float(v)
        if fmt == "%.1f":
            return "%.1f" % float(v)
        if fmt == "%.2f":
            return "%.2f" % float(v)
    except ValueError:
        return "—"
    return v


def host_cells(res, env):
    """The 7 per-host columns for one result dir."""
    g = lambda k, f="%s": num(res, k, f)
    seqr = "%s / %s / %s" % (g("seq_read_1M_MBps", "%.1f"),
                             g("seq_read_64k_MBps", "%.1f"),
                             g("seq_read_4k_MBps", "%.1f"))
    seqw = g("seq_write_MBps", "%.1f")
    rr4k = "%s (%s/%s/%s)" % (g("rand_read_4k_iops", "%.0f"),
                              g("rand_read_4k_lat_p50_ms", "%.2f"),
                              g("rand_read_4k_lat_p99_ms", "%.2f"),
                              g("rand_read_4k_lat_max_ms", "%.1f"))
    rr64k = g("rand_read_64k_iops", "%.0f")
    rw4k = "%s (%s/%s)" % (g("rand_write_4k_sync_iops", "%.0f"),
                           g("rand_write_4k_sync_lat_p99_ms", "%.2f"),
                           g("rand_write_4k_sync_lat_max_ms", "%.1f"))
    files = "%s / %s" % (g("files_stat_cold_iops", "%.0f"),
                         g("files_read_cold_iops", "%.0f"))
    # CPU us per rand-4k read (proc basis) minus the hot-read proc floor
    try:
        cpu = (float(res["rand_read_4k_proc_cpu_us_per_io"])
               - float(res.get("hot_read_4k_proc_cpu_us_per_io", "0") or 0))
        cpu_s = "%.0f" % cpu
    except (KeyError, ValueError):
        cpu_s = "—"
    return [seqr, seqw, rr4k, rr64k, rw4k, files, cpu_s]


def flags_of(res):
    bad = []
    for k, v in sorted(res.items()):
        if LAT_KEYS_RE.search(k):
            try:
                if float(v) > 1000.0:
                    bad.append("%s=%ss" % (k[:-len("_lat_max_ms")], v))
            except ValueError:
                pass
    return bad


# --------------------------------------------------------------- D80: class
# The sysfs `ssr` attribute prints the card's 512-bit SD Status as 16
# big-endian u32 words (drivers/mmc/core/sd.c MMC_DEV_ATTR(ssr)) = the 64
# wire bytes of the ACMD13 response. Read the hex string as one integer H:
# spec bit N (SD Physical Layer numbering, the ranges below) is H's bit N.
# Anchor: A-179's "APP_PERF_CLASS from byte 21 low nibble" = H's bits
# 339..336 = the low nibble of top-byte 21; verified against known card
# labels (Extreme PRO = U3 V30 A1) in workshop/reports/d80-a2-card-prep-2026-12-21.md §1.
SSR_UHS_GRADE = (399, 396)      # 0 = none, 1 = U1, 2 = U3
SSR_VIDEO_CLASS = (391, 384)    # 0 = none, else the class number (C10 -> 10, V30 -> 30)
SSR_APP_PERF = (339, 336)       # 0 = A0/unrated, 1 = A1, 2 = A2
SSR_PERF_ENH = (335, 328)       # raw performance-enhancement flags (see report §1)


def ssr_field(hexstr, hi, lo):
    h = int(hexstr, 16)
    return (h >> lo) & ((1 << (hi - lo + 1)) - 1)


def decode_card_class(env):
    """'U3 V30 A1 PE=00'-style cell; '' when no card_ssr was recorded."""
    ssr = env.get("card_ssr", "")
    if len(ssr) < 128:
        return ""
    try:
        grade = ssr_field(ssr, *SSR_UHS_GRADE)
        vclass = ssr_field(ssr, *SSR_VIDEO_CLASS)
        app = ssr_field(ssr, *SSR_APP_PERF)
        pe = ssr_field(ssr, *SSR_PERF_ENH)
    except ValueError:
        return ""
    # UHS grade field encoding: the SD spec's exact table was not available
    # offline; on the six measured cards the field read 0 on the two unrated,
    # 1 on the three U1 cards and 3 on the only U3 card (Extreme PRO), so 2
    # and 3 are both shown as U3-class. Confirm against the spec when at hand
    # (report §1).
    uhs = {0: "—", 1: "U1", 2: "U3", 3: "U3"}.get(grade, "U?%d" % grade)
    if vclass == 0:
        vc = "—"
    elif vclass <= 10:
        # C-class marking. (A field value of 6 could be C6 or V6; both mean
        # a 6 MB/s minimum, so the label choice does not change the reading.)
        vc = "C%d" % vclass
    else:
        vc = "V%d" % vclass
    appc = {0: "A0", 1: "A1", 2: "A2"}.get(app, "A?%d" % app)
    return "%s %s %s PE=%02x" % (uhs, vc, appc, pe)


def main(argv):
    runs = find_result_dirs(argv[1:])
    if not runs:
        print("no sdbench result dirs found", file=sys.stderr)
        return 1

    # group by card match key; remember host order (first appearance)
    hosts = []
    cards = OrderedDict()  # key -> {label, cid12, hosts: {host: (cells, res, env, dir)}}
    for d, res, env in runs:
        host = host_of(os.path.basename(d), env)
        if host not in hosts:
            hosts.append(host)
        key = card_key(env, os.path.basename(d))
        label, cid12 = card_label(env, os.path.basename(d))
        c = cards.setdefault(key, {"labels": {}, "cid12": cid12, "cls": "",
                                   "hosts": {}})
        c["labels"][host] = label
        if not c["cls"]:
            c["cls"] = decode_card_class(env)
        c["hosts"][host] = (host_cells(res, env), res, env, d)
    hosts.sort()

    header = ["card", "CID(12B)", "class (SSR)"]
    for h in hosts:
        header += ["%s seqR 1M/64k/4k" % h, "%s seqW" % h,
                   "%s rR4k IOPS (p50/p99/max)" % h, "%s rR64k IOPS" % h,
                   "%s rW4k IOPS (p99/max)" % h, "%s files stat/read /s" % h,
                   "%s CPU us/rR4k" % h]
    header.append("flags >1s")

    rows = []
    for key in sorted(cards, key=lambda k: list(cards[k]["labels"].values())[0]):
        c = cards[key]
        # prefer a label that carries the card_name (some kernels report none)
        label = next((v for v in sorted(c["labels"].values()) if "(" in v),
                     sorted(c["labels"].values())[0])
        row = [label, "`%s…`" % c["cid12"][:12] if c["cid12"] != "?" else "—",
               c["cls"] or "—"]
        allflags = []
        incomplete = []
        for h in hosts:
            if h in c["hosts"]:
                cells, res, env, d = c["hosts"][h]
                row += cells
                allflags += ["%s: %s" % (h, f) for f in flags_of(res)]
                if res.get("complete") != "yes":
                    incomplete.append(h)
            else:
                row += ["—"] * 7
        if incomplete:
            allflags.append("incomplete run: " + ",".join(incomplete))
        row.append("; ".join(allflags) if allflags else "—")
        rows.append(row)

    widths = [max(len(header[i]), max((len(r[i]) for r in rows), default=0))
              for i in range(len(header))]

    def fmt(cells):
        return "| " + " | ".join(c.ljust(widths[i]) for i, c in enumerate(cells)) + " |"

    print(fmt(header))
    print("|" + "|".join("-" * (w + 2) for w in widths) + "|")
    for r in rows:
        print(fmt(r))
    print()
    print("matched by first 12 CID bytes (A-155 §2); hosts side by side; "
          "%d result dirs, %d cards, %d hosts. class (SSR) decoded from "
          "card_ssr where a run captured it (D80; stock-XO kernels expose no "
          "ssr, so those-only cards show —)." % (len(runs), len(cards),
                                                  len(hosts)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))