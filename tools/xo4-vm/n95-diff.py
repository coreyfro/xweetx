#!/usr/bin/env python3
"""n95-diff.py -- the N95 dmesg gate: no new line vs the N88 kernel.

Usage: python3 n95-diff.py BASE_DMESG TEST_DMESG

Both files are `dmesg` dumps from the two VM rounds (n95base = N88 kernel,
n95test = N95 kernel with 0013+0014). Timestamps are stripped before the
comparison (they jitter with scheduling); what remains is the message text.
Reported: lines the test run has that the base run does not (the gate), lines
the base run has that the test run does not, and the identical-line count.
Exit 0 either way -- judging the new lines is the reader's job; the gate in
the N95 report quotes this output verbatim.
"""
import re
import sys
from collections import Counter


def load(path):
    c = Counter()
    with open(path, errors="replace") as f:
        for line in f:
            line = line.rstrip("\n")
            # dmesg lines look like "[   12.345678] message"; some lines
            # (continuations, dump text) have no prefix -- keep them as-is
            line = re.sub(r"^\[\s*\d+\.\d+\]\s?", "", line)
            if line.strip():
                c[line] += 1
    return c


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    base = load(sys.argv[1])
    test = load(sys.argv[2])

    new = test - base      # lines only in (or more frequent in) the test run
    gone = base - test     # lines only in (or more frequent in) the base run

    print(f"base lines: {sum(base.values())} ({len(base)} distinct)")
    print(f"test lines: {sum(test.values())} ({len(test)} distinct)")
    print(f"identical:  {sum((base & test).values())}")
    print()
    if not new:
        print("GATE PASS: the test run has NO line the base run lacks.")
    else:
        print(f"GATE REVIEW: {sum(new.values())} line(s) in the test run the")
        print("base run does not have (judged in the report):")
        for line, n in sorted(new.items()):
            print(f"  x{n}  {line}")
    print()
    if not gone:
        print("no line lost vs the base run")
    else:
        print(f"{sum(gone.values())} line(s) in the base run the test run lacks:")
        for line, n in sorted(gone.items()):
            print(f"  x{n}  {line}")


if __name__ == "__main__":
    main()