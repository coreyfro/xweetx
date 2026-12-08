# asyncio patch A/B — attempt 14 on .152 (Instruction 20 item 1)

Date: 2026-12-08 ~22:35-22:45 UTC. Card: .152 (new BEETX card, 6.18.66-olpcmodern). Tree: attempt 14
(the first build with `patches/global/python-gobject/0001-import-asyncio-only-when-it-is-used.patch`),
loaded as `modern` (load kept /home/olpc). Lock `apps` held for the session; bootid
`11798621-4ae9-4637-b175-ff9bb4646ef0` identical before and after. X: fbdev (10-fbdev.conf, S40xorg
restart; /tmp/Xorg.0.0.log: `Loading fbdev_drv.so`, zero (EE)).

## Method (Instruction 19's same-tree A/B)

The patched gi never imports asyncio; `get_event_loop()` returns a DummyEventLoop unless asyncio is
already in `sys.modules`. So attempt 14 gives both sides:

- **before** = the tree + `usr/lib/python3.14/site-packages/sitecustomize.py` containing just
  `import asyncio` (every Python process then imports asyncio first, as unpatched PyGObject did);
- **after** = the same tree without that file.

Verified first: the tree has no sitecustomize of its own (`python3 -c 'import sitecustomize'` ->
ModuleNotFoundError; also absent from rootfs.tar). Proof of the switch, every block:
`python3 -X importtime -c 'import gi; gi.require_version("Gtk","3.0"); from gi.repository import Gtk'`
-> asyncio mentions **31 (before) / 0 (after)**. Sides alternated B,A,B,A,B,A; each block = one
`-X importtime` capture + one hello-window run (`reports/baseline-raw/hello-window-breakdown.py`,
`DISPLAY=:0 GDK_GL=disable`, run in the tree via `xo-sugar-chroot run`). Runner:
`reports/evidence/attempt14-ab/ab-run.sh`; raw captures in the same directory.

## Results (attempt 14, .152)

| block | side | asyncio | importtime lines | entry ms | imports ms | window ms | show_all ms | **draw ms** | rss KB |
|---|---|---|---|---|---|---|---|---|---|
| 1 | before | 31 | 161 | 2330 | 4930 | 6720 | 11410 | **11470** (cold-cache outlier) | 34324 |
| 2 | after  | 0  | 88  | 470  | 3480 | 4440 | 4510 | **4530**  | 31272 |
| 3 | before | 31 | 161 | 2330 | 4870 | 5830 | 5900 | **5940**  | 34280 |
| 4 | after  | 0  | 88  | 480  | 3490 | 4460 | 4530 | **4550**  | 31140 |
| 5 | before | 31 | 161 | 2350 | 4920 | 5890 | 5960 | **6000**  | 34092 |
| 6 | after  | 0  | 88  | 480  | 3480 | 4480 | 4550 | **4570**  | 31328 |

- **first draw: before median 5940 ms, after median 4550 ms -> the patch saves ~1.39 s (-23%)** on
  hello-window time to first window. (Block 1's 11470 ms was the first run on the freshly loaded
  tree — cold USB page cache; the median is unaffected.)
- **RSS: 34280 -> 31272 KB median (-3.0 MB, -8.8%)** — matches the architect's module-count drop
  (192 -> 128 on x86-64).
- **Cross-check against 2026-12-07**: attempt 12 (unpatched, no sitecustomize) measured
  first_draw 5920-6000, median 5940 (`reports/apps-hello-window-xo1-2026-12-07.md`). The before side
  reproduces it exactly (median 5940) — the sitecustomize switch faithfully stands in for unpatched
  PyGObject on this hardware, as Instruction 19 predicted.

## Where the time goes (importtime captures)

- before: `sitecustomize` cumulative **1.98 s** — all of it `asyncio` (1.90 s), dominated by
  `asyncio.base_events` 1.69 s -> `concurrent.futures` 1.06 s -> `logging` 1.02 s -> `traceback`
  0.72 s -> `_colorize` 0.56 s. This lands in interpreter startup: the hello-window `entry` mark is
  2330 ms (before) vs 480 ms (after) — the ~1.85 s entry delta is the asyncio-at-startup cost.
- after: `gi.repository.Gtk` cumulative 2.39 s vs before 2.29 s — the Gtk import itself is
  unchanged (within noise); asyncio is simply not there.
- Instruction 18 item 2 ("if anything in Sugar imports asyncio itself, name it"): in the patched
  tree, `import gi; from gi.repository import Gtk` and `import sugar3` both show **zero** asyncio.
  The full shell-chain audit needs a bootable shell — attempt 14's cannot start (Soup/GtkSource/Xkl
  missing, Instruction 20) — so it is deferred to item 3 on attempt 15, where the running shell's
  own `-X importtime` will be checked.

## Instruction 18 item 1 checks on attempt 14 (as available)

- check-elf strict: PASS, 489 ELFs, 0 SSE / 0 half-float / 0 3DNow! (build log tail, quoted in
  HERMES-STATUS history).
- import probe (the old, short one): OK (build log).
- `etc/X11/xorg.conf.d/10-fbdev.conf` in the tree: present (217 bytes, built 21:44 UTC).
- Patch applied: the build directory check (`grep ensure_asyncio .../pygi-async.c`) is no longer
  possible — my premature FRESH launch wiped `output/xo1-modern` (see HERMES-STATUS; the rootfs.tar
  artifact was saved first and is safe, sha256 `6e5e67d4…1ba69`, verified against SHA256SUMS). The
  behavioral check replaces it: zero asyncio in the Gtk/sugar3 import chains (above), and the
  before/after switch behaves exactly as the patch predicts.
- Artifact: smarty `~/Build/Apps/artifacts/attempt14/rootfs.tar`, sha256
  `6e5e67d487a476416a6708dea244563c9c457a4471299af0476e55ec2f01ba69` (verified twice).

## Attempt 15 (item 3 — to be filled in)

Pending: home view, M2b numbers, hello window with the same A/B, View Help absent from an activity
palette, View Source opens (one screenshot). Build: `FRESH=1 DEDICATED=1 tools/build.sh modern`
with the architect's gtksourceview3 + libxklavier recipes and the 13-typelib probe.