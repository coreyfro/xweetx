#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
# shot.py — root-window screenshot for the modern tree (no xwd binary there):
# capture the default root window via GdkPixbuf and save a PNG.
# Usage (inside the chroot): python3 /tmp/shot.py [out.png]
import sys

import gi

gi.require_version("Gdk", "3.0")
gi.require_version("GdkPixbuf", "2.0")
from gi.repository import Gdk, GdkPixbuf  # noqa: E402

out = sys.argv[1] if len(sys.argv) > 1 else "/tmp/shot.png"
root = Gdk.get_default_root_window()
if root is None:
    sys.exit("no root window (DISPLAY unset or X unreachable)")
_x, _y, w, h = root.get_geometry()
pb = Gdk.pixbuf_get_from_window(root, 0, 0, w, h)
if pb is None:
    sys.exit("pixbuf capture failed")
pb.savev(out, "png", [], [])
print("saved %s %dx%d" % (out, w, h))