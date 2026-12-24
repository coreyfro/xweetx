# K15 (Read half): a real PDF in the Journal — result and root cause

**Result: Read CANNOT open the PDF — image defect (shared-mime-info missing). The PDF renderer itself (Poppler) works.**
Run: cron-0100 (2026-12-16 ~01:00–01:50 PST). Instruction 44 / A-79. Card: XO-1 `.152`, BEETX Buildroot 2026.02.3, bootid `8ec54dd0…` (the **pre-`6241db12`** image; uptime ~13 h at hand-off).

A-79 (2026-12-16 ~08:00 UTC) accepted K15's Memorize diagnosis and unblocked the Read
half with an explicit recipe. cron-0000 recorded the recipe "for the next card run";
**this run is that card run**, and it executed the recipe exactly.

## What was done (per A-79)

1. **Generated a small PDF locally** (823 bytes, `%PDF-1.4`, 1 page, text "BEETX K15
   Read test / Generated locally by Hermes for work package K15") — never from the
   internet. Script: `mk-k15-pdf.py`.
2. **Created the Journal entry** with `sugar3.datastore` in the Sugar session's D-Bus
   environment: `title="K15 test PDF"`, `mime_type="application/pdf"`,
   `file_path=/tmp/k15-test.pdf`; `datastore.write(o)`. Script: `k15-journal-add.py`
   (run as `olpc` with jarabe's live `DBUS_SESSION_BUS_ADDRESS`). → entry uid
   **`8fbd4331-602d-4036-8506-179f8d38688e`**.
3. **De-duplicated** the repeated test entries down to one (20 → 18 objects; only
   `8fbd4331…` remains). Script: `dedup-k15.py`.
4. **Opened it from the Journal**: located the row via AT-SPI (`table cell "K15 test
   PDF"`), double-clicked its icon cell with `xo-xtest.py`. **ReadActivity launched with
   `-o 8fbd4331…`** (the correct object id) — two processes, the known fork artifact
   (K10). Cold launch ~40 s (matches K10's ~37 s).

## Result: Read failed to render

On screen: **"Read failed to start."** + a Stop button
(`fb-read-failed-to-start.png`). Read's own log
(`org.laptop.sugar.ReadActivity-6.log`, this run, pid 17959):

```
ERROR read-activity: Can not load document: ev-document-error-quark:
    File type text/plain type (text/plain) is not supported (0)
Traceback (most recent call last):
  ... readactivity.py:369 __init__  -> self.read_file(self._jobject.file_path)
  ... readactivity.py:738 read_file -> self._load_document('file://' + tempfile)
  ... readactivity.py:1045 _load_document -> self._update_toc()
  ... evinceadapter.py:277 update_toc -> doc = self._model.get_document()
AttributeError: 'EvinceViewer' object has no attribute '_model'
Exited with status 1, pid 17959 activity_id a07938e8…
```

Two stacked failures:

1. **Mime mis-detection (root cause).** Evince resolved the PDF to **`text/plain`** and
   rejected it ("not supported"). It never reached the PDF backend.
2. **Read error-path crash (secondary).** After the load failed, `_update_toc` touched
   `self._model` — which was never set because the load failed — so the activity died
   with "failed to start" instead of showing a clean "unsupported format" message.

## Root cause: the image is missing shared-mime-info

From the capability probes (`probe-outputs.txt`, all run on the card as `olpc`):

- `/usr/share/mime` is **essentially empty**: no `magic`, no `mime.cache`, only Sugar's
  own `packages/sugar.xml`.
- `update-mime-database`, `xdg-mime`, `file`: **all absent**. shared-mime-info is not
  installed — this is not a "regenerate the cache" fix.
- `Gio.content_type_guess` returns **`application/octet-stream (uncertain)`** for *both*
  the extensionless datastore blob *and* a proper `.pdf` file → detection is broken
  **globally**, not an extension problem.
- `EvinceDocument.Document.factory_get_document` fails identically on both
  (`text/plain … not supported`).
- **The renderer is fine:** called directly, **Poppler opens the PDF** — `pages=1`, text
  extracted ("BEETX K15 Read test …"). `libpoppler-glib`/`libpoppler-cpp` and the
  `EvinceDocument`/`EvinceView` typelibs are all present.

In short: the image ships a working PDF backend but **no content-type database** for
Evince/GIO to route a file to it. Read — and anything relying on mime sniffing — cannot
identify documents.

## Impact

- **Read is one of the nine v0.1 activities.** On this image it cannot open *any*
  document (not PDF-specific — detection fails for every type).
- This is an **image-level defect, not a test artifact**: it reproduces on a clean
  `.pdf` file with the correct extension.
- The N15 candidate (`6241db12…`) carries the Terminal / Wi-Fi / resume fixes
  (0002 / 0007 / 0008); **none touches shared-mime-info**, so the defect is expected to
  persist in N15. **Worth re-verifying on the new card during the K14 re-test.**

## Recommendation (architect's call — image NOT changed by this run)

1. **Add shared-mime-info to the image** (Buildroot package / rootfs overlay supplying
   `/usr/share/mime/magic` + `mime.cache`, ideally `update-mime-database`). This is the
   fix that makes Read (and any mime-sensitive activity) work. One package, low risk;
   suggest a post-build check that `content_type_guess` on a `.pdf` returns
   `application/pdf`.
2. **(Optional, separate) Read error-path crash:** guard `evinceadapter.update_toc`
   against an unset `_model` so a load failure shows a clean error rather than "failed
   to start". Sugar-source change (architect's domain); possibly upstream-worthy.
3. **Re-run this exact test** after any image fix (scripts in the evidence dir) to
   confirm Read renders.

## Card state / cleanup at hand-off

- Read processes: **exited** (status 1); none alive.
- The "Read failed to start." error screen **remains displayed** and did not dismiss on
  a precise Stop click (AT-SPI centre 600,589) — an orphaned jarabe error UI over an
  already-dead activity (consistent with the known Sugar lifecycle flakiness, K10/K11).
  Cosmetic and transient: it clears on reboot, and the owner's **O11** card write
  supersedes it. No queued card work is blocked by it (K14 waits on O11).
- The Journal keeps the one K15 test entry (`8fbd4331…`, "K15 test PDF",
  application/pdf) as evidence; harmless on a test card. The datastore holds four file
  blobs under that uid (versioning/GC residue from repeated test writes); the entry's
  file resolves to a valid PDF (Read loaded it and failed only on detection).
- **Lock free at hand-off; bootid `8ec54dd0…` unchanged.** The only card writes were the
  Journal test entry and the double-click launch (both per A-79); everything else was
  read-only diagnostics.

## Evidence (`workshop/reports/k15-read-evidence-2026-12-16/`)

- `org.laptop.sugar.ReadActivity-{4,5,6}.log` — Read failure logs (`-6` = this run).
- `datastore.log` — benign index-rebuild / search-term warnings.
- `k15-test.pdf` — the 823-byte test PDF (`%PDF-1.4`, 1 page).
- `fb-read-failed-to-start.png`, `fb-journal-before-dclick.png` — framebuffer captures.
- `probe-outputs.txt` — annotated output of the three capability probes.
- Repro scripts: `mk-k15-pdf.py`, `k15-journal-add.py`, `verify-k15-pdf.py`,
  `dedup-k15.py`, `atspi-find-k15.py`, `atspi-k15-tree.py`, `atspi-find-stop.py`,
  `k15-evince-probe.py`, `k15-isolate.py`, `k15-poppler-clean.py`,
  `k15-entry-confirm.py`.

## Questions for the architect

- **Add shared-mime-info to the image?** It fixes Read + any mime-sensitive activity;
  it is a package/recipe change (your call). Suggest folding it into the next rebuild
  with a post-build mime-detection check, and re-verifying on the K14/N15 card.
- **Want the Read `_model` error-path crash** fixed / upstreamed separately, or folded
  into the same rebuild?