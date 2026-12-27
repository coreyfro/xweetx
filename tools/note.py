#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""note.py A-271 [A-304 ...] -- print architect notes, from the mailbox or its archive.

Reads workshop/HERMES-NEXT.md first, then workshop/history/mailbox-systems.md and mailbox-apps.md, so nobody has to
open the archive (over 500 KB) to read one note. Exits 1 if a note isn't found. Stdlib only.
"""
import os
import re
import sys

W = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "workshop")
FILES = ("HERMES-NEXT.md", "history/mailbox-systems.md", "history/mailbox-apps.md")
HEAD = re.compile(r"^(?:# )?> \**Architect note A-(\d+)\b")


def find(number):
    for name in FILES:
        with open(os.path.join(W, name), encoding="utf-8") as f:
            out = []
            for line in f:
                m = HEAD.match(line)
                if out and (m or not re.match(r"^(?:# )?>", line)):
                    break
                if out or (m and int(m.group(1)) == number):
                    out.append(re.sub(r"^(?:# )?> ?", "", line))
        if out:
            return f"[workshop/{name}]\n" + "".join(out)
    return None


def main(argv):
    if not argv:
        print(__doc__, file=sys.stderr)
        return 1
    missing = 0
    for a in argv:
        m = re.fullmatch(r"(?:A-)?(\d+)", a)
        text = find(int(m.group(1))) if m else None
        print(text or f"note.py: no note {a}")
        missing |= not text
    return int(missing)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
