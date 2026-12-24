#!/usr/bin/env python3
"""tb-clipowner.py — serve a file's contents as the X CLIPBOARD owner.

Runs a GTK main loop that answers SelectionRequests for the text selection,
so any focused activity can paste the file's contents with Ctrl+V; quits
after SECONDS (default 90).

Context: cron-1030 run, 2026-12-14 (workshop/reports/cron1030-turtleblocks-chat-
2026-12-14.md) — TurtleBlocks paste test. TB's `_paste_cb` ->
`clipboard.wait_for_text()` path was source-verified, so the harness served
a plain-text .tb sample (JSON block stack) as the clipboard to prove the
HARNESS side worked before blaming TB. It did: the clipboard owner stayed
alive and logged, focus was forced onto the TB window, Ctrl+V was delivered
— and TB's own paste path was still broken (Finding F2: display-less
Gtk.Clipboard() ctor -> Gdk/Gtk-CRITICAL chain -> silent no-op).

Usage (on the card):
    DISPLAY=:0 python3 tb-clipowner.py /tmp/sample.tb 120   # then Ctrl+V in TB
    # keep it running while you focus the target window and inject the key

Stdlib + PyGObject only (both on the card); copy over with an SSH pipe
(no scp on the card's dropbear). NOTE: Gtk.Clipboard.get() here takes a real
DISPLAY — that is exactly what TB's paste path does NOT do (F2).
"""
import sys
import gi
gi.require_version('Gtk', '3.0')
from gi.repository import Gtk, Gdk, GLib

path = sys.argv[1]
secs = int(sys.argv[2]) if len(sys.argv) > 2 else 90
text = open(path).read()
Gtk.init([])
cb = Gtk.Clipboard.get(Gdk.SELECTION_CLIPBOARD)
cb.set_text(text, -1)
cb.store()
print('clipboard set from', path, len(text), 'bytes', flush=True)
GLib.timeout_add(secs * 1000, Gtk.main_quit)
Gtk.main()
print('clipboard owner exiting', flush=True)