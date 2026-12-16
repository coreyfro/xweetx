#!/usr/bin/env python3
"""dedup-k15.py — remove the two unverified 'k15-read-test-pdf' entries left by
the failed ~00:19-00:50 PST attempt; keep the verified 'K15 test PDF' entry.

Deletes ONLY entries whose title is exactly 'k15-read-test-pdf'. Verifies before
and after. Run as the session user (olpc) in jarabe's D-Bus environment.
"""
import dbus
import dbus.mainloop.glib

dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
from sugar3.datastore import datastore

DUP_TITLE = "k15-read-test-pdf"
KEEP_TITLE = "K15 test PDF"


def scan():
    objs, count = datastore.find({})
    dups, keep = [], []
    for obj in objs:
        title = str(obj.metadata.get("title"))
        if title == DUP_TITLE:
            dups.append(obj)
        elif title == KEEP_TITLE:
            keep.append(obj)
    return count, dups, keep


count, dups, keep = scan()
print("BEFORE: total=%d dups=%d keep=%d" % (count, len(dups), len(keep)))
for o in dups:
    print("  DELETE uid=%s title=%r" % (o.object_id, str(o.metadata.get("title"))))
for o in keep:
    print("  KEEP   uid=%s title=%r" % (o.object_id, str(o.metadata.get("title"))))

if len(dups) != 2 or len(keep) != 1:
    print("ABORT: expected exactly 2 dups + 1 keep, got %d/%d" % (len(dups), len(keep)))
    raise SystemExit(1)

for o in dups:
    datastore.delete(o.object_id)
    print("deleted", o.object_id)

count, dups, keep = scan()
print("AFTER: total=%d dups=%d keep=%d" % (count, len(dups), len(keep)))
for o in keep:
    print("  remaining keep: uid=%s title=%r mime=%r"
          % (o.object_id, str(o.metadata.get("title")),
             str(o.metadata.get("mime_type"))))
if dups or len(keep) != 1:
    print("VERIFY-FAIL")
    raise SystemExit(1)
print("DEDUP-OK")