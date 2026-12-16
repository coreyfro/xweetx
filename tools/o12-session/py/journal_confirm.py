#!/usr/bin/env python3
"""journal_confirm.py — confirm Journal entries matching a needle as stored:
uid, title, mime_type, file_path, file presence; and how many match (dedup
check). Copy of reports/k15-read-evidence-2026-12-16/k15-entry-confirm.py
(proven), needle generalised. Run as the session user with the session bus.

usage: journal_confirm.py NEEDLE
"""
import os
import sys

from sugar3.datastore import datastore

needle = (sys.argv[1] if len(sys.argv) > 1 else "o12").lower()

ds = datastore.get_datastore()
objs = ds.get_objects()
matches = []
for o in objs:
    title = str(o.metadata.get("title", ""))
    if needle in title.lower():
        matches.append(o)

print("total journal objects:", len(objs))
print("matching (%s): %d" % (needle, len(matches)))
for o in matches:
    print("---")
    print("  uid       :", o.uid)
    print("  title     :", repr(o.metadata.get("title")))
    print("  mime_type :", repr(o.metadata.get("mime_type")))
    print("  file_path :", o.file_path)
    fp = o.file_path
    if fp and os.path.exists(fp):
        with open(fp, "rb") as fh:
            head = fh.read(8)
        print("  file size :", os.path.getsize(fp), "| head:", head)
    else:
        print("  file_path does NOT exist on disk")
