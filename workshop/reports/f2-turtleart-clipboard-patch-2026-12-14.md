# F2: TurtleBlocks GTK3 clipboard patch — written + verified (desk lane, A-58 Q1)

**Run:** cron-1200, 2026-12-14 ~12:00-12:20 PST (~20:00-20:20 UTC). Desk lane, Pi only.
**Directive:** architect note A-58 (2026-12-14 ~19:55 UTC), answering Q1 (F2): "fix it in our tree".

## What was done

Wrote the approved patch and its owner-sent upstream draft:

| File | Role |
|---|---|
| `package/sugar-activity-turtleart/0001-Use-the-GTK3-clipboard-API-for-copy-and-paste.patch` | BUILD COPY. Buildroot applies it automatically in the package patch phase (only patch in the dir). Rides the next XO-1 v02chat and XO-4 xo4v02 builds. |
| `patches/upstream-drafts/0004-Use-the-GTK3-clipboard-API-for-copy-and-paste.patch` | UPSTREAM DRAFT (D8 convention: owner sends, never the agent; no Signed-off-by from us). Numbering continues the global draft series (0001 ad-hoc is in `rejected/`, numbers not reused). |

Both carry the same diff — exactly the A-58 scope, two ctor lines plus the GTK3 length argument:

```diff
--- a/TurtleArtActivity.py            (paste path, _paste_cb)
-        clipboard = Gtk.Clipboard()
+        clipboard = Gtk.Clipboard.get(Gdk.SELECTION_CLIPBOARD)
--- a/TurtleArt/tawindow.py           (copy-on-save path)
-                        clipboard = Gtk.Clipboard()
+                        clipboard = Gtk.Clipboard.get(Gdk.SELECTION_CLIPBOARD)
                         text = data_to_string(data)
-                        clipboard.set_text(text)
+                        clipboard.set_text(text, -1)
```

## A-58 claims, checked against the v220 pin before writing

Pristine checkout: `git clone --depth 1 --branch v220 https://github.com/sugarlabs/turtleart-activity.git`
→ tag v220 = commit `3ac6cec` (2019-09-28), the pin in `sugar-activity-turtleart.mk`.

- `TurtleArtActivity.py:1579` = `clipboard = Gtk.Clipboard()` in `_paste_cb` ✓ (A-58 said 1579)
- `TurtleArt/tawindow.py:2016` = `clipboard = Gtk.Clipboard()`, `:2018` = `clipboard.set_text(text)` ✓
- Both files already import Gdk (`TurtleArtActivity.py:36`, `tawindow.py:34`) ✓
- Reference pattern `TurtleArt/turtleblocks.py:969` = `Gtk.Clipboard.get(Gdk.SELECTION_CLIPBOARD)` ✓
- Repo-wide grep: exactly 3 `Clipboard` sites in activity code; the third (turtleblocks.py:969) is already correct. `pysamples/copy_from_heap.py:16` also uses the old API but is a developer sample, not shipped by `OLPC_ACTIVITY_INSTALL_TARGET_CMDS` — left untouched (A-58 named two sites).

## Verification (A-58 requirements)

Against the pristine v220 checkout, using the BUILD COPY (header included):

1. `patch -p1 --dry-run` → clean; real apply → rc=0, no fuzz/reject (`patching file` ×2).
2. `python3 -m py_compile TurtleArtActivity.py TurtleArt/tawindow.py` → exit 0, CLEAN.
   (5 SyntaxWarnings printed — `is not ''` / `is 'flow'` style at tawindow.py:3958, 5010, 5020 —
   pre-existing upstream code, lines my patch does not touch; warnings only, not errors.)
3. Post-apply: both fixed lines present at 1579 / 2016; `Gtk.Clipboard()` ctor count in activity
   code = **0**.

No `.hash` change needed: the hash covers the v220 source tarball; patches do not alter sources.

## Upstream-history finding (changes the "send upstream" calculus — owner's call)

Upstream **already fixed this bug**: `97536ef "Fix clipboard issue"` (2020-01-22) touches exactly
the same two files. Our pin v220 (2019-09-28) predates it. The A-58 patch is equivalent to
97536ef minus one redundant `if text is not None:` guard around `set_text` in tawindow.py
(`data_to_string` never returns None there, so the guard is dead weight; A-58's minimal scope kept).
Consequence: sending the 0004 draft upstream is likely moot — noted in the draft header and in
"For the owner"; the owner decides whether to send anything at all. The build copy stands regardless.

## Timing rule honored (A-58 items Q1.2 + addendum)

Nothing was built and nothing on smarty changed. The patch folds into the NEXT builds:
after the owner writes the `43701aae…` card (so the image under test is never replaced mid-test):
`turtleart-dirclean` + `network-manager-dirclean` + incremental v02chat build; same for xo4v02.

Checks queued for the new images (A-58 + addendum):
- TB row gets its change mechanism: paste sample `.tb` (127 B card-01.tb), stop, saved entry
  differs from the 134 B baseline. Until then the row stays `[!]` naming F2.
- `/usr/bin/nmcli` and `/usr/bin/nmtui` present, ARMv7/i586 ELF per check-elf;
  `nmcli dev wifi list` runs on the card; `nmtui` draws in Sugar's Terminal
  (TERM=xterm-256color → terminfo entry must be in the image); report rootfs size change.
- Q3 bounded check (Chat `Gtk.Entry` + "Off-line / Share, or invite someone." alert anywhere in
  the AT-SPI tree, incl. off-screen extents; report off-screen or missing; stop — architect
  diagnoses) rides the next card run already open for something else.
- Q2 one-shot (toolbar click at framebuffer-crop coordinates, only when on the card anyway;
  hit = extents wart to note, miss = F1 closed as known wart; no debug thread).

## Card state this run (read-only probe via smarty hop, 12:02 PST)

boot_id `4d5dc54e-0e31-4733-9d84-cfacd849035c` — unchanged since cron-1030; uptime 10:32;
`xo-lock show` = free. Owner has NOT yet written `43701aae…`; card lane stays owner-blocked.

## Evidence

- v220 checkout + master comparison: `~/.hermes/cache/scratch/tb-v220/{src,master-src}` (scratch, 24 h fate)
- Diff generation workspace: `~/.hermes/cache/scratch/tb-v220/pw/`
- Commands above are reproducible verbatim from the pristine tag.