#!/usr/bin/env python3
"""k15-poppler-clean.py — unambiguous proof the PDF backend works: open the
test PDF directly via Poppler and print page count + title (no Evince, no mime
detection). If this succeeds while Evince fails, the blocker is purely mime
type detection (missing shared-mime-info), not the renderer.
"""
import gi

gi.require_version("Poppler", "0.18")
from gi.repository import Poppler  # noqa: E402

doc = Poppler.Document.new_from_file("file:///tmp/k15-test.pdf", None)
if doc is None:
    print("RESULT: Poppler returned None (backend refused the file)")
else:
    print("RESULT: Poppler OPENED the PDF -> pages=%d title=%r"
          % (doc.get_n_pages(), doc.get_title()))
    # first page text snippet, to prove content is real
    try:
        page = doc.get_page(0)
        text = page.get_text() or ""
        print("  page0 text[:80] = %r" % text[:80])
    except Exception as e:  # noqa: BLE001
        print("  (text extract n/a: %s)" % e)