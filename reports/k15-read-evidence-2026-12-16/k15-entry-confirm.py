#!/usr/bin/env python3
"""k15-entry-confirm.py — confirm the K15 Journal entry as stored: uid, title,
mime_type, file_path, and that dedup left exactly one K15 entry. Run in the
Sugar session D-Bus env as olpc."""
from sugar3.datastore import datastore

ds = datastore.get_datastore()
objs = ds.get_objects()
k15 = []
for o in objs:
    title = o.metadata.get("title", "")
    if "k15" in str(title).lower():
        k15.append(o)

print("total journal objects:", len(objs))
print("K15-matching objects:", len(k15))
for o in k15:
    print("---")
    print("  uid       :", o.uid)
    print("  title     :", repr(o.metadata.get("title")))
    print("  mime_type :", repr(o.metadata.get("mime_type")))
    print("  file_path :", o.file_path)
    import os
    fp = o.file_path
    if fp and os.path.exists(fp):
        with open(fp, "rb") as fh:
            head = fh.read(8)
        print("  file size :", os.path.getsize(fp), "| head:", head)
    else:
        print("  file_path does NOT exist on disk")