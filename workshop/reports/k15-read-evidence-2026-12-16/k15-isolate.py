#!/usr/bin/env python3
"""k15-isolate.py — isolate the K15 failure: is it mime DETECTION or the
Evince/poppler BACKEND? Plus inventory /usr/share/mime and check whether
update-mime-database exists (fix path: generate cache vs install package).
"""
import glob
import os
import shutil
import subprocess

print("== /usr/share/mime inventory ==")
root = "/usr/share/mime"
if os.path.isdir(root):
    for dirpath, dirnames, filenames in os.walk(root):
        depth = dirpath[len(root):].count(os.sep)
        if depth <= 1:
            print("  %s/  (%d files: %s)"
                  % (dirpath, len(filenames), ", ".join(sorted(filenames)[:8])))
else:
    print("  MISSING", root)

print("== tools ==")
for tool in ("update-mime-database", "xdg-mime", "file"):
    print("  %-22s -> %s" % (tool, shutil.which(tool) or "NOT FOUND"))
print("  shared-mime-info pkg dir:",
      glob.glob("/usr/share/mime-info*") or glob.glob("/usr/share/pkgconfig/*mime*") or "none")

print("== direct Poppler backend test (bypasses Evince detection) ==")
try:
    import gi
    ok = False
    for ver in ("0", "2.0", "GLib"):
        try:
            gi.require_version("Poppler", ver)
            ok = True
            break
        except Exception:
            continue
    if not ok:
        # try the GLib binding namespace directly
        from gi.repository import Poppler  # type: ignore
    else:
        from gi.repository import Poppler  # type: ignore
    doc = Poppler.Document.new_from_file("file:///tmp/k15-test.pdf", None)
    if doc is None:
        print("  Poppler.Document.new_from_file -> None (backend refused)")
    else:
        print("  Poppler LOADED: pages=%d title=%r is_pdf=%s"
              % (doc.get_n_pages(), doc.get_title(), doc.is_pdf_document()))
except Exception as e:  # noqa: BLE001
    print("  Poppler test FAILED: %s: %s" % (type(e).__name__, e))

print("== what does the 'file' command say (if present) ==")
try:
    out = subprocess.run(["file", "/tmp/k15-test.pdf"], capture_output=True,
                         text=True, timeout=10)
    print("  ", (out.stdout or out.stderr).strip())
except Exception as e:  # noqa: BLE001
    print("   file cmd failed:", e)