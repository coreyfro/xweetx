# K13 — Fixed fb decode verified; fb-based verdicts re-judged

Run: cron-2100 (2026-12-14 ~21:00–21:20 PST). Task board row K13 (P1, CARD, 30 min), per architect note
A-61 in workshop/HERMES-NEXT.md. Card .152, bootid 4d5dc54e unchanged all run (uptime ~19.7 h at end);
lock `apps` "cron 2100 K13 fb-decode verify" taken 21:08, released 21:14; identity per rule 8 OK
(i586 + /usr/sbin/xo-kernel + 192.168.3.152 on interface). Direct Pi→.152 ssh still refused; every
card command went through the smarty hop. No NAND write, no card write, no owner step touched.

## 1. The primary capture — fixed decode works on a full frame

`dd if=/dev/fb0 bs=4320000 count=1` via the smarty hop → 4,320,000 bytes → `tools/fb2png.py`
(32 bpp default) → clean 1200x900 decode, no truncation warning.

- Evidence: workshop/reports/evidence/k13-primary-fullframe-searchview.png (sha256[16] 0bdf10d6661a51ce),
  crop rows 780–900: k13-primary-bottomband-rows780-900.png (6d8596ddd01365bd).
- Visual: crisp, correctly colored Sugar search view — frame toolbar, search entry with query
  "memorize" (pre-existing from earlier runs, found as-is), two "Memorize Activity" journal rows.
  No stripes, no banding, anywhere. Bottom band: clean uniform background through row 899
  (the list view is simply empty there — clean, not garbage).
- Quantitative: 327 distinct RGB colors frame-wide; row 899 strict A-B-A-B alternation count 0
  (the old stripe signature would be ~600); toolbar row solid #282828 — the old "2828/0028"
  stripe pair is now one correctly-decoded charcoal.
- sysfs still reports 16 bpp / stride 2400 (the console's stale mode, exactly as A-61 documents);
  X's live format (depth 24, XRGB8888, stride 4800) is what the frame holds and what decodes it.

**K13 item 1: PASS.** One full 4,320,000-byte capture, crisp to row 899, with the new tools
(fbcap.sh's byte count + fb2png.py's decode; the capture itself ran through the smarty hop because
fbcap.sh's direct ssh only works from a machine with .152 access — noted, not a tool defect).

## 2. Archived raws re-decoded — A-61's reading confirmed

Both archived raws (the complete set — `git log --all --diff-filter=A -- '*.raw'` shows only these
two ever entered the repo; smarty's artifacts/cam/ is empty):

- workshop/reports/evidence/cron1030-tb-after-ctrlv.raw (2,160,000 B) → 1200x450 decode, warning
  "dump holds 450 rows" as expected (old captures read only the top half-frame).
- workshop/reports/evidence/cron1030-tb-after-loadexample-click2.raw (2,160,000 B) → same.
- Re-decodes are **byte-identical** (sha256[16] 95e4678c6e040ece both) → archived as one file:
  workshop/reports/evidence/k13-redecode-cron1030-tb-raws.png.
- Visual on the re-decode: crisp TurtleBlocks — both toolbars fully legible (turtle emblem, cut,
  view/hide, blocks, 3D slab, rabbit, shell, …, stop glyph; second toolbar: pen colors, 123, sync,
  cube, plug, notebook, gear, monitor, trash), yellow block palette (forward/left/back/right/clean,
  angle arc radius, set xy, set heading, xcor/ycor/heading reporters, go/stop circles), AND the
  **sample chooser strip open across the lower third** — miniature program thumbnails with captions
  ("The turtle goes forward 100 steps", a French caption, a red-star diagram). Confirms A-61: the
  Load-example click WORKED; F1 was the misdecode; F1 is void, Q2 closed with it.
- Corroboration: the two raws being pixel-identical fits F2 (paste path silent no-op — the
  display-less Gtk.Clipboard ctor): the Ctrl-V attempt changed nothing on screen between the two
  captures, chooser stayed open.

**K13 item 2: PASS** — every archived raw re-decoded; the archive contains no other fb raws.

## 3. F3 re-judged — Chat body blank BY DESIGN; the entry field renders

cron-1030's F3 said "body renders as uniform blank pale-blue field — no conversation panel, no
contact list, no message-entry field". Its fb evidence (cron1030-chat-body-blank-1/2.png) was
decoded with the broken 16-bpp path and its raws were never archived, so the fb half could not be
re-decoded from the archive. Settled directly instead: relaunched Chat on the card under this
run's lock (su olpc + sugar-launch org.laptop.Chat, jarabe's DBUS address; window 0xc00004 mapped,
pid 6585, AID 30833cc7…, ~1 min render wait), captured the full frame at 32 bpp, then stopped it
(xfocus c00004 + CTRL-q via XTEST; process gone, window gone, focus back to the Journal frame).

- Evidence: k13-chat-fullframe.png (3a1166a44236dc2a), k13-chat-body-rows69-819.png
  (d45bf55c3dee985c), k13-chat-entryband-placeholder.png (a633f6a1d7d4b897).
- **Body (rows 69–819): genuinely a uniform blank field** — no conversation panel, no contact
  list, no alert dialog. cron1030's "blank body" fb reading HOLDS; it was not a decode artifact.
  Its "pixel-identical across 2 min → not lazy rendering" reasoning also stands.
- **Entry band (rows 780–900): the entry field RENDERS** — smiley (emoji) button left, wide rounded
  entry box center showing placeholder text **"You must be connected to a friend before starting to
  chat."**, circular check-mark send button right. Crisp, no stripes. This visually confirms K1's
  AT-SPI finding (entry @(150,819 900x75), insensitive-as-designed) — cron1030 missed the field
  because its captures were half-frame/misdecoded.
- **Off-line alert**: still absent AS A DIALOG/ALERT (K1/Q3's "alert MISSING" holds) — but the
  informational content lives in the entry's placeholder text, which the user does see. The
  placeholder is drawn, yet K1's AT-SPI walk found zero label nodes for it (entry insensitive;
  its text not exposed as an ATK label) — a minor AT-SPI exposure wart worth knowing, not chasing.
- **F3's question (a) vs (b) — answered by evidence**: (a) expected no-account/no-friends state.
  The placeholder text states exactly that condition; frame+toolbar render; input surfaces exist.
  Reading (b) (rendering regression) has no support left. Final disposition of F3 is the
  architect's call (rule 12); Q3 is answered more completely than when it was routed.
- Stop-save: new Chat entry d79e4f22-4794-4423-9497-6519d6206727 (created 05:08 UTC launch, data
  written 05:13 UTC stop), 18 B — the documented empty-conversation baseline shape, same as
  cron-1030's b060e740 and the K1-era bbf3ae85. Datastore now carries 4 Chat entries; nothing
  pre-existing modified.

## 4. Dec-13 "mush" re-judged — verdict void as evidence; re-shoot comes free with K3

The Dec-13 reading "5x crops of tb-row1-cells.png inconclusive — dithered 16bpp mush"
(workshop/reports/c3-card-roundtrips-2026-12-13.md:85) was produced by the broken decoder. The crop and its
raw were scratch-only and are lost (not in git, not on smarty). Re-judgment: the "inconclusive"
verdict on TB toolbar icon identification is VOID as evidence — §2 shows the same toolbar decodes
crisply and is fully legible with the fixed tools. A fresh TB toolbar capture happens naturally
inside K3 (sample-chooser run); no dedicated re-shoot needed.

## 5. Terminal on-screen re-judged — `[!]` stands; the retry channel is now proven

cron-0730's Terminal rows were `[!]` inconclusive ×2 ("no evidence the keys reached the shell …
not separable without on-screen evidence"). Checked: NO framebuffer evidence was ever archived for
those runs (workshop/reports/evidence/ cron0730-* = maze/paint/write only), so there is nothing to re-decode
and the verdict cannot change retroactively — it stays `[!]` as found. What DOES change: the
on-screen verification channel those runs lacked now exists and is proven on this card (§1–§3).
The queued Terminal retry (on the NEW card, K10 era) can carry real on-screen evidence: launch →
capture → decode → read the shell. Recorded so the retry recipe uses it.

## 6. Card state at end of run

- Lock released (xo-lock: free). bootid 4d5dc54e unchanged; uptime 71010 s (~19.7 h). No card write.
- Chat exited cleanly (PROC gone, window gone, focus back to Journal frame 0x6000aa). No leftover
  processes or servers. Scratch on card: /tmp/k13-ctrlq.py added (harmless, vanishes on reboot);
  pre-existing /tmp tools (xfocus.py, xo-xtest.py, xactwins.py) reused as-is.
- Screen left as found (Sugar search view, query "memorize"); the Journal frame is the visible app.
- Raw captures (4.3 MB each) left in ~/.hermes/cache/scratch (fb-k13-primary.raw, fb-k13-chat.raw);
  the decoded PNGs above are the durable record.

## Row verdict

**K13 DONE** — all three items: fixed decode verified on a full frame (crisp to row 899), both
archived raws re-decoded (chooser OPEN confirmed; byte-identical pair consistent with F2), and the
three fb-based verdicts re-judged: F3 → body blank by design + entry renders with the
must-be-connected placeholder (alert-as-dialog absent); Dec-13 mush → void, re-shoot folds into K3;
Terminal → `[!]` stands, retry channel proven. No open questions raised by this run; F3's final
disposition is the architect's (Q3 now fully evidenced).