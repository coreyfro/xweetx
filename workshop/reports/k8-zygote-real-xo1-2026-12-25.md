# K8 — Does the zygote open activities faster on a real XO-1?

**Row:** K8 (P1, CARD, dep N28) · **Run:** cron-2300 2026-12-24 23:00 → 2026-12-25 00:36 PST · **Card:** 192.168.3.152 (XO-1, our v0.1 card, `i586`, kernel 6.18.70-olpcmodern) · **Boot under test:** `96e1c09e-149f-4ead-ba33-8f1ac1b3a79c` (rebooted clean before measurement) · **Lock:** `xo-lock take systems` ttl 240, released after teardown.

## Architect's review (A-265): works, and faster; HOW MUCH faster isn't measured yet

- **Stands:** 40 of 40 launches used the zygote, none failed, and every activity's median is lower with it. The preload costs 2.7 s of CPU, once.
- **The size of the saving doesn't stand.** The harness looks for the window only every ~2.5 s (`sleep 2` plus starting a
  Python). All 81 times fall in clumps 2.5 s apart (12.3-13.6, 14.8-15.8, 17.4-18.5), and all four "savings" (2.48-2.63 s)
  are one step. The 2.7 s of work skipped makes a saving of that order likely, but not measured. K42 re-times it with
  `tools/xlaunchtime.py`, which waits for the window event itself.
- **The memory comparison had the zygote running in both arms** (the "plain" rows show its PSS, 9.6-10.0 MB). It shows that a
  forked activity costs no more than a plain one beside a zygote, not that the zygote costs nothing. K42 adds the missing arm.
- **"The imports dominate the launch" is wrong.** They are 2.7 s of about 15 s. What the other ~12 s are is the bigger question: D100.
- **Journal save isn't blocked.** Sugar has no save dialog: an activity saves when it is stopped. K42 tests that.

## Verdict as first written — KEEP-RULE: PASS

The zygote is **2.35 s/launch (14.9 %) faster on the pooled median**, faster on **every one of the four activities** (14.1 %–16.9 %, all ≥ 10 %), and with **2 activities open it uses less memory and less swap than the plain run** — no swap growth beyond the plain run. 81/81 launches ok, 40/40 `with` runs carrying the `zygote hit` line, zero failures.

| | without (plain) | with (zygote) | saving |
|---|---|---|---|
| **pooled median (n=40 each)** | **15.72 s** | **13.38 s** | **−2.35 s (−14.9 %)** |
| pooled range | 14.87–18.49 (spread 3.62) | 12.26–15.81 (spread 3.55) | |

Per activity (median, exec → first window; first-after-boot excluded):

| activity | without | with | saving |
|---|---|---|---|
| Calculate | 15.18 s [14.98–15.57] | 12.62 s [12.39–13.05] | −2.56 s (16.9 %) |
| Write | 17.82 s [15.26–18.49] | 15.25 s [12.75–15.81] | −2.57 s (14.5 %) |
| Paint | 15.68 s [14.87–15.73] | 13.05 s [12.26–13.63] | −2.63 s (16.8 %) |
| TurtleBlocks | 17.52 s [17.39–17.55] | 15.04 s [14.93–15.33] | −2.48 s (14.1 %) |

**First launch after a boot (kept separate, as the row requires):** Calculate, plain arm, **15.58 s** — consistent with the pooled plain median (15.72 s), i.e. no special cold-boot penalty beyond the normal spread on this card.

**Instrument:** K12's direct-exec shape (exec → first window, needle = bundle id), launches interleaved `without / with / with / without`, 5 each per activity. No view clicks (D58 F2: unsafe on this rootfs lineage). Every `with` run's launch log carries `zygote hit, child pid …` — **40/40, zero misses**.

## Preload cost (the board's "also time the preload itself", = A-263)

Zygote one-time preload, start → LISTENING (socket up). Wall includes the ~0.2 s starter overhead; CPU is the zygote's own utime+stime (`/proc/PID/stat` fields 14+15):

| mode | wall | CPU | note |
|---|---|---|---|
| warm | 2.93 s | 2.70 s | page cache warm (post-matrix) |
| warm | 2.93 s | 2.67 s | page cache warm (2nd) |
| cold | 3.36 s | 2.79 s | after `sync` + `drop_caches` |

**The preload is ~2.7 s of CPU and is CPU-bound**: dropping the page cache adds only +0.43 s wall (2.93 → 3.36) while CPU stays ~2.7–2.8 s — the cost is Python import/bytecode-compile, not flash I/O. This lines up almost exactly with the measured saving: the zygote reuses ~2.7 s of preloaded work per launch, and the matrix measured ~2.35 s/launch saved (the difference is fork + handoff overhead). **This is what startup would pay once, per boot**, against ~2.35 s back on every launch after it.

## Memory (MemAvailable + zram, idle and 1/2 activities open, both ways)

`memory.csv` (kB). `zyg-1/2`, `norm-1/2` are the first memory pass, which **stopped each activity before snapshotting** — so they are idle-after-launch states, kept for the record but *not* the open-activity evidence. The `open*` rows (the `memopen` pass) are the ones with activities **actually left open**:

| label | MemAvailable | SwapFree | zram orig/compr | pswpout | zygote PSS |
|---|---|---|---|---|---|
| pre-idle (zygote down) | 152,180 | 114,060 | 688k/182k | — | — |
| idle, zygote up | 147,268 | 114,060 | 688k/182k | — | 11,074 |
| **open1-hit** | 129,296 | 114,060 | 688k/182k | 167 | 8,675 |
| **open2-hit** | **112,716** | **110,248** | **4,588k/885k** | 1,179 | 7,420 |
| **open1-plain** | 132,824 | 110,252 | 4,583k/883k | 1,179 | 10,018 |
| **open2-plain** | **111,728** | **109,416** | **5,439k/1,266k** | 1,388 | 9,632 |

- **Zygote resident cost at idle:** MemAvailable 152,180 → 147,268 = **~4.9 MB** when the zygote starts; its PSS is **~10.8 MiB** (11,074 kB), mostly shared/reclaimable file pages (which is why MemAvailable only drops ~4.9 MB). D57's VM measured +8.4 MB at Home — same order.
- **Keep-rule (2 activities open):** the hit arm is **better or equal on every metric** vs the plain run — MemAvailable +988 kB, SwapFree +832 kB, zram orig −852 kB, pswpout −209 pages. **No swap growth beyond the plain run; the zygote's preloaded shared pages lower the marginal cost of the second activity.**
- *Ordering caveat (honest):* the hit arm ran first (right after the 81-launch matrix), the plain arm second on a settled system, so the *within-arm* open1→open2 swap deltas are confounded by that order. The criterion is the open2-vs-open2 state comparison above, which favours the zygote arm.

## Functional legs

- **Stop from the Frame — PASS (genuine).** Calculate launched (plain); the Frame Stop node found via AT-SPI is a real 69×69 button at (1056,0); a **double-click on its centre (1090,34)** closed the window cleanly (win 0, no fallback). First attempt clicked the node's top-left corner (1056,0 = screen edge) and missed — the centre click is what works (A-93's double-click pattern holds).
- **Journal save in Write — BLOCKED (2 attempts, Rule 7).** Write launched on the zygote hit path; a marker was typed; **Ctrl+S was delivered with verified keycodes** (Control_L=37, s=39 via XTEST), but **the Sugar save dialog never opened** — an AT-SPI dump after Ctrl+S shows no Save/Cancel/Name/Title/entry node (only a Frame toolbar "Text" button), and **no journal entry was created** (0 matching of 103). The combo reaches X but Write does not react — a focus/binding limitation on this rootfs lineage, consistent with K10 (activities ignored the Frame stop button) and D58 F2 (view clicks unsafe). Not chased further per Rule 7.
- **Journal resume in Write — mechanism VERIFIED, true cycle not possible.** `journal_open.py` (A-95 path) on an existing entry: `ShowObject` → Return-activation → **Write window opened (COUNT 1)** through the mounted zygote client. However the card's 27 "Write" journal entries are **file-less placeholders** (title "Write Activity", empty mime, no file on disk), so a true *save-then-resume-of-a-real-document* cycle cannot be exercised while the save dialog is blocked. The resume *mechanism* (journal → activity launch via the zygote) is proven.

## Comparison to the VM (D57)

| | median without | median with | saving | resident |
|---|---|---|---|---|
| D57 (qemu XO-1, 14 launches each way) | 5.07 s | 4.46 s | −0.61 s (−12.0 %) | +8.4 MB at Home |
| **K8 (real XO-1, 40 launches each way)** | **15.72 s** | **13.38 s** | **−2.35 s (−14.9 %)** | ~4.9 MB at idle (PSS 10.8 MiB) |

The real XO-1 launches are ~3× slower than the VM (15.7 s vs 5.1 s — slower CPU + flash), and the zygote saves **proportionally more** there (−14.9 % vs −12.0 %; −2.35 s vs −0.61 s absolute). This confirms A-261's expectation that on a real XO the Python imports dominate the launch and the zygote removes most of them.

## Setup, gates, and "nothing written to the card"

- `zygote.py` + D26 `sugar-activity3` client copied from `tools/wp13-zygote/` to **/tmp (tmpfs)**, sha256 verified both ends; zygote started as the session user (`olpc`); D26 client `mount --bind` over `/usr/bin/sugar-activity3` gates the arm (with = hit path, without = stock normal launch); `umount` at teardown (a reboot also undoes it).
- **Gates before any measurement:** zygote log showed `PRELOAD-COMPLETE modules=171` and the fd audit showed `no X11 connections, no dbus connections` (socket_fds=0) — fail-closed audit passed (A-49 hazard).
- **What was / was not written to the card:** the zygote mechanism writes **nothing persistent** — script, client, log, socket all in tmpfs, bind mount removed at teardown, card left with the stock `/usr/bin/sugar-activity3` and no zygote (verified). The only on-card writes are (a) the activities' own data roots under `~/.sugar/default/<bundle>/` — which Sugar creates on *any* normal activity launch (same as the K12/K36/K38 card runs) — and (b) the harness evidence under `/root/k8-out-20261224/` (CSV/logs), per the board's "K12's instrument" reference. No OS/image change, no new card, no zygote persistence.

## Harness bugs found and fixed en route (for the record)

1. **root's umask is 077** — staged files inherited mode 600 and `mkdir -p` gave 700, so the session user (`olpc`) could not read the zygote script or traverse the tool dir → false "no window"/permission-denied. Fixed: runtime tools self-stage into `/tmp/k8-tools` (dir 755, files 644) with a `win_count`-as-olpc gate in `pre`.
2. **`/root` is 700** — `olpc` cannot traverse it at all; tools must live in `/tmp` for the session user. (Persistent copies kept in `/root/k8-tools` for the record only.)
3. **`activity.info` is `key = value`, not XML** — first parse assumed XML attributes and found no bundle; switched to d67's proven `sed` parse (`$bundle/activity/activity.info`).
4. **`mem_snap` read `pswpin:`/`pswpout:` with a colon** — `/proc/vmstat` uses a space, so those fields came back empty; fixed (`/^pswpin /`).
5. **first memory pass stopped each activity before snapshotting** — the "N activities open" rows had nothing open; added a `memopen` pass with a keep-open launch so the open-activity evidence is real.
6. **Stop-button click aimed at the node's top-left corner** missed (screen edge); the centre click works.

## Evidence

`workshop/reports/k8-evidence/`: `launches.csv` (85 rows: 81 matrix + 4 first-memory-pass), `memory.csv` (10 scenarios), `preload.csv` (3 runs), `run.log` (full phase timeline). Harness: `tools/wp13-zygote/` (product code, untouched) + the K8 runner/functional scripts run from tmpfs on the card.

## For the architect

- **N19 (cythonize jarabe) waits on these numbers** (TASKS line 100). The relevant take: the zygote already removes ~2.7 s of per-launch import/compile CPU on real hardware; N19's compiled-Sugar question is orthogonal (it speeds up Sugar's own code, not the GI/stdlib imports the zygote preloads), so the two are additive, not competing.
- The save-dialog block is a **harness/input-delivery limitation on this rootfs lineage**, not a product fault — it does not affect the zygote verdict (launch + memory + stop are all genuine).