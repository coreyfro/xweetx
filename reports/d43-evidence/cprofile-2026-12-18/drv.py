#!/usr/bin/env python3
"""D43 part 2b v3: drive the carquinyol index rebuild to completion under
cProfile, then exit NORMALLY.

Why not the service + signals (v2): the service relaunched under cProfile ran
and self-triggered the rebuild, but no dump appeared after SIGINT/SIGTERM
(host tests show normal-return/SystemExit/KI all dump, so the guest failure
mode stayed unidentified — not worth another boot cycle to chase). A driver
that quits its own loop and returns exits via the proven path.

Completion detection: poll ds._index_updating (symbol seen in the shipped
pyc) + the index dir; hard cap 540 s. Every poll prints, so drv.log shows the
rebuild's shape even if detection misfires.
"""
import os
import time

from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib

from carquinyol.datastore import DataStore

# mirror /usr/bin/datastore-service's setup order: the GLib main loop must be
# the default DBus main loop BEFORE DataStore() exports objects on the bus
# (v3.0 crashed with "D-Bus connections must be attached to a main loop").
DBusGMainLoop(set_as_default=True)

DS_DIR = os.path.expanduser("~/.sugar/default/datastore")
CAP_S = 540
t0 = time.time()


def el():
    return "%.0f" % (time.time() - t0)


# Move stale state aside IN PYTHON (the shell-based mv wrapper proved
# unreliable — v3.1 ran against the natural rebuild's finished state and
# "completed" at +2 s). rename, never rm.
_stamp = str(int(time.time()))
for _name in ("index", "index_updated", "ds_clean"):
    _p = os.path.join(DS_DIR, _name)
    try:
        if os.path.exists(_p):
            os.rename(_p, "%s.pre-%s" % (_p, _stamp))
            print("drv: moved %s aside" % _name, flush=True)
    except OSError as _e:
        print("drv: move %s FAILED: %s" % (_name, _e), flush=True)

print("drv: constructing DataStore() ...", flush=True)
ds = DataStore()
print("drv: constructed at +%ss; _index_updating=%r"
      % (el(), getattr(ds, "_index_updating", "<attr-missing>")), flush=True)

loop = GLib.MainLoop()


def tick():
    idx = os.path.isdir(os.path.join(DS_DIR, "index"))
    up = getattr(ds, "_index_updating", "<attr-missing>")
    iu = os.path.exists(os.path.join(DS_DIR, "index_updated"))
    dc = os.path.exists(os.path.join(DS_DIR, "ds_clean"))
    print("drv: +%ss poll index=%s updating=%r index_updated=%s ds_clean=%s"
          % (el(), idx, up, iu, dc), flush=True)
    # strict: the flag must have flipped DURING this run (stale flags moved
    # aside above); iu/dc alone are not completion signals (v3.1 lesson)
    if up is False and idx:
        print("drv: COMPLETE at +%ss" % el(), flush=True)
        loop.quit()
        return False
    if time.time() - t0 > CAP_S:
        print("drv: CAP reached at +%ss" % el(), flush=True)
        loop.quit()
        return False
    return True


GLib.timeout_add(2000, tick)
loop.run()
print("drv: loop exited at +%ss; exiting normally (cProfile writes the dump)"
      % el(), flush=True)
# Normal interpreter exit here -> cProfile's dump_stats runs.
