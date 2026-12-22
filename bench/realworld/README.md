# Real-world benchmark — prep (A-185 / D83)

Everything the owner's O21 run needs, plus the K29 cross-check method.
Protocol: `docs/BENCH-REALWORLD.md`. Report (after O21): D84.

## §1 — `test.pdf` (the Read workload)

`test.pdf` — 12 pages, **17 KB** (spec: < 300 KB), plain **PDF 1.4**:
uncompressed object bodies, classic xref table, **no object streams, no
cross-reference streams, no transparency, no embedded fonts** (base-14
Helvetica only) — everything a 2008 Evince/poppler renders identically to a
modern one. Each page: big `Page N of 12` heading, a caption line, one simple
stroke-only vector drawing (axes, rectangles, circle, triangle, star, zigzag,
grid, concentric circles, diamond, bar chart, spiral, house), and a body
paragraph. Page 10 (bar chart) is the jump target for row 12 — its heading is
deliberately unmissable on video.

Verified: `pdfinfo` reports 12 pages / PDF 1.4; pages 1, 10, 12 rendered with
poppler and visually checked (heading + caption + drawing + body, nothing
clipped or overlapping).

Regenerate (stdlib only, no deps):

    python3 bench/realworld/make-test-pdf.py [out.pdf]

Copy it to the USB stick the owner formats for rows 11-12. If the stick is
reformatted, regenerate/copy again — the file is tiny and deterministic.

## §2 — `tools/bench-realworld.py` (the medians tool)

Reads the owner's phone-note shape — `stock r1: 1=…, 2=… / ours r1: …` —
tolerant of spacing, case, `round N` spellings, missing rows, missing whole
rounds, and stray mentions of rounds in comments (empty rounds are pruned, so
a note can never invent data). `none`/`n/a`/`-` count as "could not do it":
excluded from medians, reported in the flags column. Output: per-row medians
(stock, ours, ratio = ours/stock, < 1 means ours faster) plus a `!spread`
flag on any cell whose round-to-round spread exceeds 20 % of its median.

    python3 tools/bench-realworld.py notes.txt   # or pipe on stdin
    python3 tools/bench-realworld.py --selftest  # built-in fake-note cases

Selftest covers: well-formed notes (medians = middle-round values), `none` +
missing round + missing row, wide spreads (> 20 % flagged), and table
rendering on all three. All pass (2026-12-21).

## §3 — K29 method: how the harness detects each row's end point on our side

On .93 booted from the Ultra 32 A1 with our image (identity gate first: our
image + the known Wi-Fi address; never .118, never the stock side), the
harness runs over the two channels the bench already gives it — the serial
console and SSH (dropbear, up early in our image) — and times each row from a
marker it writes itself: it emits a timestamped serial marker immediately
before triggering the action, then waits for the row's end condition, which is
per-row: **row 1** ends at the first serial line our session script prints
after X starts, confirmed by `pidof jarabe` over SSH; **rows 2, 4-8** (launch
+ close) end when the activity's process appears (poll `pidof <activity>` at
100 ms) and, for the close, when it disappears again — for the very first
launch of a boot (row 2) before SSH is reliably up, the in-guest session hook
writes the same mark to the serial console and the harness falls back to the
serial timestamp alone (that hook — a few lines in the session script marking
activity start/stop/focus to the serial console — does NOT exist in the image
yet; K29 adds it before the first timed round, and until then rows that need
it fall back to process polling or the video); **rows 3, 10** (typing/resume) end on the session
hook's activity-idle mark or, failing that, on the owner's video (these two
are the weakest harness rows and are reported as such); **row 9** (Journal
open) ends when the Journal's process is up and its window is the focused one
per the session hook's focus mark; **rows 11-12** (stick, Read, jump to p10)
are owner-triggered — the owner inserts the stick and presses the keys while
the harness watches: the mount event on serial starts row 11, the Read
process appearing ends it, and row 12 ends when Read's process exits after the
jump (the jump itself is only verifiable on video, so row 12's harness number
is the close time, not the jump time); **row 13** (three activities + Frame
switch) ends when the third activity's process is up and the session hook has
seen two frame switches; **row 14** ends when the harness's own `free` over
SSH returns (it captures the numbers itself — free + cached — so row 14 needs
no video reading); **row 15** ends at the last serial line before power-off
with SSH gone. Every harness number is a cross-check only: the owner's phone
video remains the source of truth per A-185, and D84 compares them row by row.
The stock side is never touched by any of this — original-OS runs are
owner-only, full stop.