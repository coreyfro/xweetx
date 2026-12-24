# Startup breakdown — XO-1 classic vs modern (Instruction 9, Part 1)

Date: 2026-12-07 ~14:55 UTC. Lane: apps (Hermes). Owner: Corey McGuire. Architect: Claude.
Hardware: OLPC XO-1 (AMD Geode LX, i586, no SSE), host 192.168.3.152, bootid
`86b9f89e-0ce3-4945-aecb-3790812f86a9` (verified unchanged before/after).

## Setup & method
- Lock: `xo-lock` held by **apps** for the measurement window (taken 14:48, TTL 45 min).
- Trees: **modern** = attempt-9 BEETX tree (Buildroot 2026.02.3, 151.3M; GTK 3 / Python 3.14);
  **classic** = systems-reloaded tree (salut cc21f269, tool b725f77d; GTK 2 / Python 2.7, 146.9M).
- No Sugar session ran during measurement (a classic session had ended naturally 14:35–14:42;
  verified process-free + lock-free before starting; Xorg :0 idle).
- Instrument: `workshop/reports/baseline-raw/hello-window-breakdown.py` (sha256 `c4c4fdad…`, identical
  copy in both trees' /tmp). Marks are ms from **process start** (anchor: /proc/self/stat field
  22 ÷ CLK_TCK, cross-checked vs /proc/uptime): `entry` (first script line), `imports`
  (after `gi` + `Gtk` import), `window` (after `Gtk.Window()`), `show_all`, `draw` (first
  expose), then RSS 1 s after first draw, `gl_maps` (GL mappings, expect 0), env echo.
- Protocol: 3 runs per config, warm (page cache hot). The first cold run after cache eviction
  measured draw=6570 (+580 ms vs warm median) — noted, excluded from medians.
- Invocation: `XO_SUGAR_TREE=<tree> /usr/sbin/xo-sugar-chroot run env DISPLAY=:0 GDK_GL=disable
  python3|python2 /tmp/hello-window-breakdown.py` (classic per the earlier 5×5 protocol: no
  GDK_GL). The XO host has no `timeout` binary — the script self-terminates.
- `strace`: absent from BOTH trees → `strace -c -f` skipped per instruction item 1.

## Results (median of 3 runs; bands min–max)
| config | entry | imports | window | show_all | draw | RSS kB |
|---|---|---|---|---|---|---|
| modern baseline | 470 | 4910 | 5880 | 5950 | **5990** (5990–6050) | 34096–34188 |
| modern GTK_THEME=Raleigh | 470 | 4920 | 5890 | 5960 | **6010** (6000–6010) | 34124–34420 |
| modern GDK_BACKEND=x11 | 470 | 4870 | 5840 | 5910 | **5950** (5940–6030) | 34032–34352 |
| modern after fc-cache -f | 480 | 4950 | 5930 | 5990 | **6040** (6000–6060) | 34084–34152 |
| classic baseline | 320 | 1080 | 1100 | 1280 | **1290** (1280–1300) | 22676–22904 |

Stage deltas, modern medians: entry 470 → imports **+4440 (74% of draw)** → window +970 (16%)
→ show_all +70 → draw +40. Classic: entry 320 → imports **+760 (59%)** → window +20 →
show_all +180 → draw +10. Modern/classic draw ratio: **4.6×** (consistent with the attempt-9
era 5940/1270 = 4.7×).

## importtime — top 10 cumulative (modern, `gi` + `Gtk` path)
```
import time:   2234540 |    2314590 | gi.repository.Gtk
import time:     14900 |    2064722 | gi
import time:     32579 |    1826274 |   gi._gi
import time:     10217 |    1774162 |     asyncio
import time:     36809 |    1564462 |       asyncio.base_events
import time:      6243 |    1052274 |         concurrent.futures
import time:     20770 |    1037333 |           concurrent.futures._base
import time:     89601 |    1016564 |             logging
import time:     26332 |     750818 |               traceback
import time:    284159 |     577683 |                 _colorize
```
Reading: (a) the Gtk-3.0 typelib load + libgtk mapping is ~2.23 s self time; (b) under
`gi._gi`, a stdlib subtree **asyncio → asyncio.base_events → concurrent.futures →
concurrent.futures._base → logging → traceback → _colorize** costs ~1.77 s cumulative
(`_colorize` = CPython 3.14's colored-traceback C module, 284 ms self). Together these two
blocks ≈ 4.0 s of the ~4.9 s import phase. Why `gi._gi` pulls in asyncio on Python 3.14 is
a PyGObject/CPython interaction question — upstream, not fixable cleanly in-tree.

## The three counts (modern tree)
- `.pyc` files under `usr/lib/python3.14`: **586** (bytecompilation present; buildroot
  compileall infra + python3-xapian patch 0002/0003).
- fontconfig cache: **10 entries** present in `var/cache/fontconfig` (not empty).
- themes: **Default, Emacs, Raleigh** (3); `GTK_THEME` unset; no `etc/gtk-3.0/settings.ini`.
- Extra observation: `usr/share/icons` contains **hicolor only** — 0 `index.theme` files,
  0 `icon-theme.cache` (no real icon themes installed; see rec. 3).

## Fix experiments (one at a time, 3 runs each; variance band ±100 ms)
1. `GTK_THEME=Raleigh` → draw 6010 (baseline 5990): **+20 ms — null.** Theme parsing is not
   the cost.
2. `GDK_BACKEND=x11` → draw 5950: **−40 ms — null.** Backend probing is not the cost.
3. `fc-cache -f` in-tree (rc=0) → draw 6040: **+50 ms — null.** Cache was already built;
   rebuilding changes nothing. Do **not** add fc-cache to post-build.sh (no measured benefit).

## Conclusions & recommendations (for the architect)
1. The startup cost is the **Python import chain**, not theme/backend/fontconfig: 74% of
   modern draw is imports; the two hot blocks are the Gtk typelib load (~2.2 s) and the
   asyncio→logging→traceback→_colorize stdlib subtree (~1.8 s).
2. **Upstream question worth filing**: `gi._gi` importing asyncio on Python 3.14. If it is
   optional/gated in PyGObject, that is ~1.5–1.8 s recoverable. No in-tree hack recommended.
3. Icons: the tree ships **hicolor only** (0 `index.theme`, 0 `icon-theme.cache`) — nothing
   to cache; a `gtk-update-icon-cache` post-build line is moot until real icon themes are
   installed. Icon-artwork scope is the architect's call (sugar3-artwork).
4. Cold-start note: first run after cache eviction costs ~+580 ms (draw 6570 vs 5990 warm).
   Relevant for "time to first Sugar window after boot", not for steady-state comparisons.
5. Classic remains 4.6× faster to first draw — expected (GTK2/PyGTK vs GTK3/PyGObject+3.14
   typelibs); the modern track's value is the Sugar 0.122 feature set, not raw launch speed.

## Provenance notes
- Measurements taken with no Sugar session active; a classic-tree session had been running
  earlier (14:21–~14:40, restarted 14:34) and ended naturally before Part 1. Coordination
  context in workshop/reports/HERMES-STATUS-apps.md.
- Classic tree = systems' reload (Instruction 8 step 2); its numbers are measured against that
  state.
- Raw lines (all runs) are reproducible via the script above; medians quoted, bands given.