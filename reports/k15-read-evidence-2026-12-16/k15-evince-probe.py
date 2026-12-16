#!/usr/bin/env python3
"""k15-evince-probe.py — can Evince on this card load a PDF at all?

Saved-output version of the prior attempt's lost probes (k15-evince.py /
k15-guess.py). Tests: content-type guessing (mime magic present?) and direct
EvinceDocument loads of (a) the datastore-stored file (NO extension) and
(b) the same PDF with a .pdf extension.
"""
import glob
import os

import gi

print("== environment inventory ==")
print("mime dirs:", os.path.isdir("/usr/share/mime"),
      "| magic file:", os.path.exists("/usr/share/mime/magic"),
      "| mime.cache:", os.path.exists("/usr/share/mime/mime.cache"))
for pat in ("/usr/lib/libpoppler*", "/usr/lib/libevince*",
            "/usr/lib/girepository-1.0/Evince*", "/usr/lib/evince*"):
    hits = glob.glob(pat)
    print("%-40s -> %s" % (pat, hits[:6] if hits else "NONE"))

matches = sorted(glob.glob("/home/olpc/.sugar/default/data/8fbd4331-*"))
print("datastore file candidates:", matches)
src = matches[0] if matches else None

gi.require_version("Gio", "2.0")
from gi.repository import Gio  # noqa: E402

if src:
    print("guess(datastore file, no ext):", Gio.content_type_guess(src, None))
print("guess(/tmp/k15-test.pdf):", Gio.content_type_guess("/tmp/k15-test.pdf", None))

gi.require_version("EvinceDocument", "3.0")
from gi.repository import EvinceDocument  # noqa: E402

print("EvinceDocument import OK; attrs:",
      [a for a in dir(EvinceDocument) if not a.startswith("_")][:14])

targets = []
if src:
    targets.append(("datastore-noext", src))
targets.append(("tmp-with-ext", "/tmp/k15-test.pdf"))

for label, path in targets:
    uri = "file://" + path
    for method in ("factory_get_document",):
        try:
            fn = getattr(EvinceDocument.Document, method)
            doc = fn(uri)
            print("%-16s -> LOADED %s mime=%s pages=%s"
                  % (label, type(doc).__name__, doc.get_mime_type(),
                     doc.get_n_pages()))
        except Exception as e:  # noqa: BLE001
            print("%-16s -> %s FAILED: %s: %s"
                  % (label, method, type(e).__name__, e))