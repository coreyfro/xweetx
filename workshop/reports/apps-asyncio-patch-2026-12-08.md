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
`-X importtime` capture + one hello-window run (`workshop/reports/baseline-raw/hello-window-breakdown.py`,
`DISPLAY=:0 GDK_GL=disable`, run in the tree via `xo-sugar-chroot run`). Runner:
`workshop/reports/evidence/attempt14-ab/ab-run.sh`; raw captures in the same directory.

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
  first_draw 5920-6000, median 5940 (`workshop/reports/apps-hello-window-xo1-2026-12-07.md`). The before side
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

## Attempt 15 (item 3 — superseded, never measured)

Pending: home view, M2b numbers, hello window with the same A/B, View Help absent from an activity
palette, View Source opens (one screenshot). Build: `FRESH=1 DEDICATED=1 tools/build.sh modern`
with the architect's gtksourceview3 + libxklavier recipes and the 13-typelib probe.
**Not measured:** attempt 15 was never booted to a shell (crashed pre-home); the tree moved on to
attempts 16-20. The measurements below (attempt 20) supersede this section.

## Attempt 20 (Instruction 29 item 3, 2026-12-09) — home view, M2b, hello window A/B

Tree: attempt 20, FRESH build (rc=0; check-elf PASS, 498 ELFs, 0 SSE / 0 3DNow!; import probe OK incl.
the 17-schema assert), tar sha256 `363ef002174284ad0e9cdf03dede09032c207b1cf357f04bd5a7a4790d848315`,
loaded with `XO_SUGAR_TREE=modern xo-sugar-chroot load --fresh` (target gschemas.compiled sha256
`48d56edc...` byte-identical on .152; 25 org.sugarlabs.* + metacity schemas present).

### First-run test (Instruction 23 item 3) — PASSED

Start on the fresh tree: no crash (attempt 19 died ~14 s in; jarabe.main + metacity stayed up, zero new
int3 traps). The first-run intro came up; driven with a ctypes XTEST injector (no xdotool on the card):
colour click changed the icon (magenta/crimson -> green/yellow), grade "Adult" selected, Done pressed.
Profile created: owner.key/owner.key.pub generated; keyfile (patch 0003's backend, no dconf in tree)
holds `nick='OLPC user'`, `color='#008009,#F8E800'`, `group-label='Adult'`, `metacity compositor='none'`.
Home view reached (frame + empty viewport + the chosen-colour avatar; empty ring expected - no activities
in the tree). Stop -> start: **home view straight up, no intro** - profile and settings persisted.
shell.log: warnings only (activity-journal icon absent from theme; Gst/espeak plugin not installed;
Telepathy NotImplemented 'jabber' on CM 'gabble'). Evidence: `workshop/reports/evidence/attempt20/home-after-intro.png`,
`home-restart.png` (xwd captures, 1200x900).

### M2b home-view memory A/B (2+ min idle, home view, single-shot per side)

| metric | A after (as built) | B before (+sitecustomize) | delta |
|---|---|---|---|
| jarabe.main RSS | 59268 kB (57.9 MB) | 60368 kB (59.0 MB) | +1100 kB |
| datastore-service RSS | 24808 kB (24.2 MB) | 26192 kB (25.6 MB) | +1384 kB |
| metacity RSS | 16968 kB | 17140 kB | +172 kB |
| Xorg RSS | 10648 kB | 10632 kB | -16 kB |
| telepathy-salut RSS | 9484 kB | 9484 kB | 0 |
| mission-control-5 RSS | 5936 kB | 5924 kB | -12 kB |
| MemAvailable | 115452 kB (112.7 MB) | 113992 kB (111.3 MB) | -1460 kB |
| zram swap used | 10288 kB (10.0 MB) | 12336 kB (12.0 MB) | +2048 kB |
| loadavg (at capture) | 0.15/0.28/0.23 | 0.07/0.19/0.22 | - |

M2a parity: mission-control-5, telepathy-salut and two avahi-daemon processes all running at idle.
B = `sitecustomize.py` (`import asyncio`) present = pre-patch eager-import profile; A = tree as built
(patched, asyncio imported only when used). Preloading asyncio costs ~1.1-1.4 MB RSS in the python
processes; the patched tree keeps the idle shell leaner.

### Hello window A/B (6 blocks B,A,B,A,B,A; `-X importtime` capture + one run each)

| block | side | asyncio mentions | entry ms | imports ms | window ms | show_all ms | draw ms | rss_kb |
|---|---|---|---|---|---|---|---|---|
| 1 | B | 31 | 2350 | 5000 | 5950 | 6020 | 6080 | 34360 |
| 2 | A | 0 | 480 | 3570 | 4490 | 4560 | 4600 | 31184 |
| 3 | B | 31 | 2340 | 5000 | 5940 | 6010 | 6070 | 34364 |
| 4 | A | 0 | 480 | 3600 | 4530 | 4600 | 4640 | 31124 |
| 5 | B | 31 | 2350 | 5030 | 5970 | 6050 | 6100 | 34372 |
| 6 | A | 0 | 490 | 3560 | 4490 | 4560 | 4600 | 31092 |

Means: B entry 2347 / imports 5010 / draw 6083 ms / rss 34365 kB; A entry 483 / imports 3577 /
draw 4613 ms / rss 31133 kB. Deltas (B-A): entry +1863 ms, imports +1433 ms, **time to first window
(draw) +1470 ms (~24% slower unpatched profile)**, rss +3232 kB. asyncio mentions 31 (B) vs 0 (A) -
the same signature as attempt 14. All runs `gl_maps=0 GDK_GL=disable` (software rendering, as required).

### Not done

- View Help absent from an activity palette / View Source opens (one screenshot): **blocked** - the
  modern tree contains no activities yet (empty ring is expected; BASELINE.md "ours is empty").
- M2a protocol proper (10-min idle, xo-bench.sh, stock comparison): not in Instruction 29's scope;
  the 2-min-idle M2b numbers above are Instruction 17 item 4's "first M2b numbers".

Method notes: hello window = `workshop/reports/baseline-raw/hello-window-breakdown.py` via
`XO_SUGAR_TREE=modern xo-sugar-chroot run env DISPLAY=:0 GDK_GL=disable HOME=/root python3 ...`
(Sugar stopped; X-only, matching attempt 14's conditions). sitecustomize toggled per block
(`usr/lib/python3.14/site-packages/sitecustomize.py`, mode 644); tree verified as built afterwards
(`import sitecustomize` -> ModuleNotFoundError). Importtime logs: .152:/tmp/it-1..6.log.