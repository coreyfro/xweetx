#!/usr/bin/env python3
"""journal_add.py — create a Journal entry pointing at a local file.

Copy of workshop/reports/k15-read-evidence-2026-12-16/k15-journal-add.py (proven on
the card), needle/title retitled for the O12 session. Per A-79: no
copy-to-journal tool ships; the entry is created with sugar3.datastore in the
Sugar session's D-Bus environment. Run as the SESSION USER (olpc):

  su olpc -c 'set -a; . /root/o12-ev/session.env; set +a; \
      python3 /root/o12-tools/journal_add.py /tmp/o12-test.pdf "O12 Read re-test"'

usage: journal_add.py FILE_PATH [TITLE] [MIME]   (default mime application/pdf)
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
    print("usage: journal_add.py FILE_PATH [TITLE] [MIME]")
    sys.exit(1)

path = sys.argv[1]
title = sys.argv[2] if len(sys.argv) > 2 else "O12 test document"
mime = sys.argv[3] if len(sys.argv) > 3 else "application/pdf"

o = datastore.create()
o.metadata["title"] = title
o.metadata["mime_type"] = mime
o.file_path = path
datastore.write(o)
print("WRITTEN object_id=%s title=%r mime=%s file=%s"
      % (o.object_id, o.metadata["title"], o.metadata["mime_type"], o.file_path))
o.destroy()  # clean API teardown; does not touch the entry
