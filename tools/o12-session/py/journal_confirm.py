#!/usr/bin/env python3
"""journal_confirm.py — confirm Journal entries matching a needle as stored:
uid, title, mime_type, file (via get_filename), file presence; and how many
match (dedup check).

A-93 REWRITE: the sugar3.datastore Python API on this image (0.122 /
Python 3.14 buildroot) has no get_datastore()/get_objects() — the old
sugar3-wrapper code died with AttributeError. This uses the raw
org.laptop.sugar.DataStore D-Bus interface instead, the same proven
pattern as tools/conformance/datastore_conformance.py:
find(a{sv} query, a[s] props) -> (entries, count); get_filename(uid) ->
readable copy path (file_path is NOT an exposed property on this build).

Output format is UNCHANGED — steps 01/04 parse '^total journal objects'
and the per-entry 'title'/'mime_type'/'file_path' lines.

Run as the session user with the session bus.
usage: journal_confirm.py NEEDLE
"""
import os
import sys

import dbus

SERVICE = "org.laptop.sugar.DataStore"
PATH = "/org/laptop/sugar/DataStore"
IFACE = "org.laptop.sugar.DataStore"

needle = (sys.argv[1] if len(sys.argv) > 1 else "o12").lower()

bus = dbus.SessionBus()
ds = dbus.Interface(bus.get_object(SERVICE, PATH), IFACE)

props = dbus.Array(["uid", "title", "mime_type"], signature="s")
entries, total = ds.find(dbus.Dictionary({}, signature="sv"), props)

print("total journal objects:", int(total))
matches = [e for e in entries if needle in str(e.get("title", "")).lower()]
print("matching (%s): %d" % (needle, len(matches)))
for e in matches:
    uid = str(e["uid"])
    got = ds.get_properties(uid)
    title = str(got.get("title", ""))
    mime = str(got.get("mime_type", ""))
    print("---")
    print("  uid       :", uid)
    print("  title     :", repr(title))
    print("  mime_type :", repr(mime))
    try:
        fp = str(ds.get_filename(uid))
    except dbus.DBusException as err:
        fp = ""
        print("  get_filename failed:", err.get_dbus_name())
    print("  file_path :", fp or "(none)")
    if fp and os.path.exists(fp):
        with open(fp, "rb") as fh:
            head = fh.read(8)
        print("  file size :", os.path.getsize(fp), "| head:", head)
    else:
        print("  file_path does NOT exist on disk")