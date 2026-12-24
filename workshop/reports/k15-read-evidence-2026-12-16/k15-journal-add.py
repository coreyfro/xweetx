#!/usr/bin/env python3
"""k15-journal-add.py — create a Journal entry pointing at a local file.

K15-Read, per architect note A-79 (2026-12-16): no copy-to-journal tool ships;
create the entry with sugar3.datastore in the Sugar session's D-Bus environment.
Run as the SESSION USER (olpc) with jarabe's DBUS_SESSION_BUS_ADDRESS:

  su olpc -c 'DISPLAY=:0 DBUS_SESSION_BUS_ADDRESS=<addr> \
      python3 /tmp/k15-journal-add.py /tmp/k15-test.pdf "K15 test PDF"'

Usage: k15-journal-add.py FILE_PATH [TITLE]
"""
import sys

import dbus
import dbus.mainloop.glib

# sugar3.datastore registers signal receivers; dbus-python needs a main loop
# attached for that (the standalone script has no running Sugar loop). Same
# pattern as tools/conformance/datastore_conformance.py:93.
dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)

from sugar3.datastore import datastore

if len(sys.argv) < 2:
    print("usage: k15-journal-add.py FILE_PATH [TITLE]")
    sys.exit(1)

path = sys.argv[1]
title = sys.argv[2] if len(sys.argv) > 2 else "K15 test document"

o = datastore.create()
o.metadata["title"] = title
o.metadata["mime_type"] = "application/pdf"
o.file_path = path
datastore.write(o)
print("WRITTEN object_id=%s title=%r mime=application/pdf file=%s"
      % (o.object_id, o.metadata["title"], o.file_path))
o.destroy()  # clean API teardown (avoids the __del__ warning); does not touch the entry