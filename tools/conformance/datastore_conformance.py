#!/usr/bin/env python
# SPDX-License-Identifier: GPL-2.0-or-later
"""
WP-12 conformance suite: org.laptop.sugar.DataStore (the Journal service).

Checks the interface in docs/ACTIVITY-INTERFACE.md section 1 against whatever datastore
is on the session bus. Runs unchanged on Python 2 (Sugar 0.96 on the XOs: dbus-python +
static gobject) and Python 3 (Sugar 0.12x reference: dbus-python + gi).

    python datastore_conformance.py [--profile-dir ~/.sugar/default]

--profile-dir also checks the on-disk layout (version 6). Exit status 0 = all required
checks passed. Optional 0.12x-only members are reported as "superset".
"""
from __future__ import print_function

import argparse
import os
import sys
import tempfile
import time

import dbus
import dbus.mainloop.glib

try:                                   # Python 3 / Sugar 0.12x
    from gi.repository import GLib as _loop
except ImportError:                    # Python 2 / Sugar 0.96 (static bindings)
    import gobject as _loop

SERVICE = "org.laptop.sugar.DataStore"
PATH = "/org/laptop/sugar/DataStore"
IFACE = "org.laptop.sugar.DataStore"
MARK = "xo-conformance-%d" % os.getpid()

results = []                           # (status, name, detail)


def record(status, name, detail=""):
    results.append((status, name, detail))
    print("%-8s %s%s" % (status, name, (": " + detail) if detail else ""))


def check(name, cond, detail=""):
    record("PASS" if cond else "FAIL", name, "" if cond else detail)
    return cond


class Signals(object):
    """Collect DataStore signals; pump the main loop until one arrives."""

    def __init__(self, bus):
        self.seen = []
        for sig in ("Created", "Updated", "Deleted"):
            bus.add_signal_receiver(self._handler(sig), signal_name=sig,
                                    dbus_interface=IFACE, path=PATH)

    def _handler(self, sig):
        def h(*args):
            self.seen.append((sig, [str(a) for a in args]))
        return h

    def wait(self, sig, uid, timeout=10.0):
        ctx = _loop.MainContext.default() if hasattr(_loop, "MainContext") else _loop.main_context_default()
        end = time.time() + timeout
        while time.time() < end:
            while ctx.pending():
                ctx.iteration(False)
            if (sig, [uid]) in self.seen:
                return True
            time.sleep(0.05)
        return False


def wait_for_service(bus, timeout=30.0):
    end = time.time() + timeout
    while time.time() < end:
        if bus.name_has_owner(SERVICE):
            return True
        try:                           # D-Bus activation, as the shell does
            bus.start_service_by_name(SERVICE)
        except dbus.DBusException:
            pass
        time.sleep(0.5)
    return False


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--profile-dir", help="Sugar profile dir, to check the on-disk layout")
    args = ap.parse_args()

    dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
    bus = dbus.SessionBus()
    if not check("service present on the session bus", wait_for_service(bus),
                 "%s never appeared" % SERVICE):
        return 1
    ds = dbus.Interface(bus.get_object(SERVICE, PATH), IFACE)
    sig = Signals(bus)

    # -- create without a file ------------------------------------------------
    props = {"title": MARK + " entry", "activity": "org.olpc.Conformance",
             "mime_type": "text/plain", "keep": "0"}
    uid = str(ds.create(dbus.Dictionary(props, signature="sv"), "", False))
    check("create(a{sv}, '', False) returns a 36-character uid", len(uid) == 36, repr(uid))
    check("Created signal carries the uid", sig.wait("Created", uid))

    got = ds.get_properties(uid)
    check("get_properties returns what was stored",
          str(got.get("title")) == props["title"] and str(got.get("activity")) == props["activity"],
          repr(dict(got)))

    # -- create with a file, get_filename returns a copy ------------------------
    fd, src = tempfile.mkstemp(prefix="xo-conf-")
    os.write(fd, b"journal payload\n")
    os.close(fd)
    uid2 = str(ds.create(dbus.Dictionary(dict(props, title=MARK + " file"), signature="sv"), src, False))
    sig.wait("Created", uid2)
    check("create with transfer_ownership=False leaves the source file", os.path.exists(src))
    copy = str(ds.get_filename(uid2))
    ok = bool(copy) and os.path.exists(copy) and open(copy, "rb").read() == b"journal payload\n"
    check("get_filename returns a readable copy with the same content", ok, repr(copy))
    for p in (src, copy):
        if p and os.path.exists(p):
            os.unlink(p)

    # -- update -------------------------------------------------------------
    ds.update(uid, dbus.Dictionary(dict(props, title=MARK + " renamed"), signature="sv"), "", False)
    check("Updated signal carries the uid", sig.wait("Updated", uid))
    check("update is visible through get_properties",
          str(ds.get_properties(uid).get("title")) == MARK + " renamed")

    # -- find / find_ids / unique values ------------------------------------
    entries, count = ds.find(dbus.Dictionary({"activity": "org.olpc.Conformance"}, signature="sv"),
                             dbus.Array(["uid", "title"], signature="s"))
    uids = set(str(e.get("uid")) for e in entries)
    check("find by property returns both entries", uid in uids and uid2 in uids and int(count) >= 2,
          "count=%s uids=%s" % (count, sorted(uids)))
    entries, count = ds.find(dbus.Dictionary({"query": MARK}, signature="sv"),
                             dbus.Array(["uid"], signature="s"))
    check("find with a full-text query (Xapian) finds the entries",
          uid in set(str(e.get("uid")) for e in entries), "count=%s" % count)
    try:
        ids = [str(i) for i in ds.find_ids(dbus.Dictionary({"activity": "org.olpc.Conformance"}, signature="sv"))]
        record("PASS" if uid in ids else "FAIL", "find_ids [0.12x superset]")
    except dbus.DBusException as e:
        record("SUPERSET", "find_ids not implemented (fine for 0.94/0.96)", e.get_dbus_name())
    values = [str(v) for v in ds.get_uniquevaluesfor("activity", dbus.Dictionary({}, signature="sv"))]
    check("get_uniquevaluesfor('activity') lists the activity", "org.olpc.Conformance" in values, repr(values))
    try:
        mounts = ds.mounts()
        check("mounts() answers (legacy)", isinstance(mounts, (list, dbus.Array)))
    except dbus.DBusException as e:
        record("SUPERSET", "mounts() not implemented", e.get_dbus_name())

    # -- on-disk layout v6 ---------------------------------------------------
    if args.profile_dir:
        root = os.path.join(os.path.expanduser(args.profile_dir), "datastore")
        try:
            ver = open(os.path.join(root, "version")).read().strip()
        except IOError:
            ver = None
        check("layout version file says 6", ver == "6", repr(ver))
        entry = os.path.join(root, uid[:2], uid)
        check("entry stored at datastore/<uid[:2]>/<uid>/", os.path.isdir(entry), entry)
        check("entry has metadata/ (one file per property)",
              os.path.isfile(os.path.join(entry, "metadata", "title")))
        check("file entry has a data file", os.path.isfile(os.path.join(root, uid2[:2], uid2, "data")))

    # -- delete --------------------------------------------------------------
    for u in (uid, uid2):
        ds.delete(u)
    check("Deleted signal carries the uid", sig.wait("Deleted", uid))
    try:
        ds.get_properties(uid)
        check("get_properties on a deleted entry raises an error", False, "no error raised")
    except dbus.DBusException:
        check("get_properties on a deleted entry raises an error", True)

    failed = [r for r in results if r[0] == "FAIL"]
    print("\n%d checks: %d passed, %d failed, %d superset notes" % (
        len(results), sum(r[0] == "PASS" for r in results), len(failed),
        sum(r[0] == "SUPERSET" for r in results)))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
