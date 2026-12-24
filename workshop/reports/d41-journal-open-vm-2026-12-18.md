# D41 — Journal open time on D40-seeded boots (VM) — the F5 cold-open premise dissolves

Run: cron-0300, 2026-12-18 ~03:00 → ~03:35 PST. Task: A-111 / Instruction 44 —
"D36's M1, redone: Journal open time with the 200 seeded entries, on a D40
seeded boot, F5 with the 0.1 s window poller running before the press. Three
runs: F5 to first Journal window, to the list painted (200 rows reachable in
AT-SPI). VM-labelled."

**Headline: on a seeded (completed-profile) boot there is no F5-path Journal
open to measure — the shell opens the Journal itself at session start.**
`jarabe/main.py` registers `GLib.idle_add(setup_journal_cb)` →
`journalactivity.start()` inside `_complete_desktop_startup()`. With the 200
seeded entries, the DataStore service activates and a full index rebuild runs
at **uptime 16.0–17.0 s** (4/4 boots, right after the Home burst), and **all
200 rows are reachable in AT-SPI before any F5** (3/3 runs). F5's actual job
on this build is to **map the already-loaded window**: press→map =
**0.38–0.51 s** (D35 window watcher, 3/3 runs). The "cold Journal open" D36
could not capture does not exist at F5 time on these boots — its cost is paid
at session start. All numbers **VM**.

## 1. Setup

- Base: `~/vxo-d40/rootfs.img` on smarty — the D40 intro-seeded,
  D35-instrumented copy (source image untouched; `qemu -snapshot` per boot →
  identical cold state every run, no index persistence).
- Journal seed: `d41-seed.py` (= the D36 seeder, image path parameterised):
  200 carquinyol layout-v6 entries, uid/gid 1000, **no index / ds_clean /
  index_updated** → first use pays a full rebuild; every 10th title carries
  `zebraquixotic` (20 known-answer). Verified post-seed: 200 entry dirs,
  20 zebra titles, complete 8-key metadata sets (`seed.log`).
- Measurement chain per run: boot → ssh (~11.3 s) → jarabe wait → 20 s
  settle → stage tools (umask-755 + size-verified, D40 lessons) → capture
  `session.env` → seed read-back (`nick='Hermes'`, `group-label='2nd Grade'`
  every boot) → **pre-F5 AT-SPI baseline walk** → arm winpoll (0.1 s) →
  **F5** (xo-xtest; guest epochs via python3 — busybox `date` has no `%N`) →
  rows-walk loop until 200 → collect (D35 watcher logs, screenshots,
  datastore.log) → stop.
- One extra **pre-check boot** for the visible-vs-hidden question: PRE-F5
  screenshot, press, POST-F5 screenshot (§2.3).

## 2. Results (all VM)

### 2.1 Per-run table

| Run | DS rebuild trigger (uptime) | Pre-F5 rows (walk end, uptime) | F5 PRE (uptime) | Journal window WNEW (uptime) | Δ press→map | Post-press walk-a0 |
|---|---|---|---|---|---|---|
| 1 | 1797592447.90 → **16.63 s** | **200** @ 47.8 s | 50.13 | **50.59** | **+0.46 s** (epoch +0.491) | 200 |
| 2 | 1797592539.29 → **16.00 s** | **200** @ 48.4 s | 50.75 | **51.23** | **+0.48 s** (+0.508) | 200 |
| 3 | 1797592633.28 → **17.00 s** | **200** @ 48.1 s | 50.51 | **50.87** | **+0.36 s** (+0.382) | 200 |
| pre-check | ~17 s (consistent) | not walked | — | — | PRE shot = **Home view** @ ~53 s; POST (+6 s) = **Journal open** | — |

- Window identity (D35 watcher, guest clock): `WNEW … name='Journal'
  bundle=org.laptop.JournalActivity cls='main.pycMain.pyc'` — the map event
  lands at/inside the key-injection window (run 2/3 WNEW epochs precede the
  POST-PRESS marker; run 1 is +0.07 s after it). Honest bound: **press→map
  ≤ 0.51 s, mean ≈ 0.46 s, sub-second 3/3**.
- Rows-walk details: every walk `journal_frames=1 nodes=2271
  truncated=0` (budget 9000 never hit — complete walks). Pre-walks 16.0–16.3 s
  (first walk, cold AT-SPI); post-press walks 8.3–8.5 s.
- **"List painted (200 rows reachable in AT-SPI)"**: already true BEFORE the
  press — bounded between the rebuild trigger (16.0–17.0 s) and the first
  completed walk's end (~48 s). The post-press walks confirm 200/200 again;
  the screen shows the painted list (§2.3).

### 2.2 Cold-rebuild fallback observed (corrects D36 §2)

During the startup rebuild the service logged (run 1, run 3 same pattern):

```
… Trigger index rebuild
… Index updating, returning all entries   ×8
… Index updating, returning an empty list ×1
… Index updating, returning all entries   ×2
```

The find()-during-rebuild path D36 hypothesised (§2, "never surfaced") **does
surface on a genuinely cold first open** — D36 never saw it because its index
was already built by the time of its runs. The Journal view loaded all 200
entries through the fallback anyway; no stall observed.

### 2.3 Screen proof (pre-check boot)

- **PRE-F5** (uptime ~53 s, after the 200 rows were already in AT-SPI):
  **Home view** — frame toolbar + activity-icon ring, no list (vision-verified).
  The Journal window exists in AT-SPI but is **not mapped/visible**.
- **POST-F5** (+6 s): **Journal window open** — "Search in Journal" toolbar,
  Anything/Anytime filter chips, rows `D36 entry 199`→`185` +
  `zebraquixotic report 190`, relative timestamps, scrollbar (vision-verified;
  run 1's post-collection shot is the same picture).

So the user-visible sequence on a seeded boot is: Home (Journal preloaded
invisible) → F5 → Journal list appears in ≲0.5 s (window map of loaded data).

## 3. Mechanism (source + evidence)

1. `jarabe/main.py`: `_complete_desktop_startup()` queues
   `GLib.idle_add(setup_journal_cb)`; `setup_journal_cb` logs
   `STARTUP: setup_journal_cb` and calls `journalactivity.start()` →
   `get_journal()` — the singleton `JournalActivity(JournalWindow)`
   (`jarabe/journal/journalwindow.py`: a `sugar3.graphics.window.Window`
   subclass, `set_title('Journal')`). **The shell starts the Journal at every
   normal desktop start — F5 is not the opener.**
2. D40 comparison (same copy lineage, EMPTY datastore): its measured tree
   already contains `1|frame|Journal|0,0,570,124` (66-line tree) — the window
   is created at session start regardless of content; with 200 entries it
   loads and reports full 1200×900 geometry + 200 rows.
3. Timing fit: the DS trigger at 16.0–17.0 s lands right after the Home burst
   (D40: first jarabe window 14.5 s, Home burst 16.8 s) — the idle callback
   fires once the main loop frees up.
4. **Why D36 saw "zero DS calls at session start"**: those boots paid the
   first-boot intro wizard; the startup Journal load did not complete until
   the intro was walked (run-1: the probe activated DS at 313 s; rows appeared
   in the tree only after the walk + index build — its "before-open" dump
   already carried 180 rows). The deferred-load finding was an artefact of the
   intro-blocked boot state, not of the build's normal behaviour.

## 4. Corrections + implications (for the architect)

- **D36 finding #2 correction**: "Journal data arrives at open (F5), not at
  session start" — wrong on completed-profile boots. The Journal loads at
  session start (~16–17 s uptime); F5 maps. D36 §5's expectation ("the cold
  Journal open is the F5 event") held only while the intro gated startup.
- **Card implication (WP-19 / O14)**: after the one-time first-boot intro,
  every card boot auto-starts the Journal. With a large or stale Journal the
  DS activation + rebuild cost lands **in the boot chain** (right after Home).
  At 200 entries it is benign here (trigger→confirm immediate; the
  "returning all entries" fallback kept the view loadable throughout; D36
  measured rebuild ≤ ~10 s at this scale). At 2000+ entries this becomes a
  boot-chain cost — the cProfile target D36 §6.1 flagged, now with a concrete
  reason.
- **D36's M1 question, answered inverted**: there is no F5-path open latency
  to optimise on this build; if anything is worth optimising, it is the
  startup Journal preload when the datastore is stale/large. Whether to make
  that preload configurable/deferred is a design call (rule 12) — reported,
  nothing changed.

## 5. Harness ledger

1. **winpoll (0.1 s census) could not identify the Journal window**: every
   NEW line anonymous (`cls='' name=''`, ~145/run of churn) and `BASE n=1`
   (root-children census anomaly under metacity reparenting + the display
   bridge). Resolution: the D35 watcher — already running from the inject —
   logged the window with name/bundle at guest-clock resolution; sub-second
   timing achieved anyway. winpoll retained as churn evidence.
2. **BusyBox guest `date +%s.%N` prints integer only** (trailing dot, empty
   fraction — visible in D36's run-4 log) — press epochs moved to guest
   `python3 time.time()` (`d41-press-guest.sh`).
3. Pre-check `ds-pre.txt` first line caught an ssh Warning banner (cosmetic;
   uptime taken from the clean second read).
4. No new staging/AT-SPI failures: D40's umask/set-a/size-verification fixes
   held first try (staged sizes verified; both rows-walk routes worked).
5. Cleanup: all VMs stopped by the driver (re-verified: no qemu/socat of mine
   on smarty; the lone Xvfb :19 800×600 predates this run and does not match
   the vxo 1200×900 signature — left alone).

## 6. Evidence (smarty, all VM)

- `~/d41-results/seed-20261218T111344Z/` — seed script output + verification.
- `~/d41-results/run{1,2,3}-20261218T1113{46}Z…/` (full names:
  `run1-20261218T111346Z`, `run2-20261218T111518Z`,
  `run3-20261218T111651Z`) — driver.log, press.log, pre-rows.txt,
  rows-loop.log, winpoll.log, ds-state.txt (datastore.log), guest-d35-windows.log
  (the Journal WNEW lines), guest-d35-times.log, seed-readback.txt,
  staged-sizes.txt, screen-post.png, console.log.
- `~/d41-results/pre-check-20261218T112135Z/` — screen-PRE-f5.png (Home),
  screen-POST-f5.png (Journal open), ds-pre/post.txt, press.log.
- Harness: in-repo `workshop/reports/d41-evidence/harness/` (d41-run.sh, d41-seed.py,
  d41-rows.py, d41-press-guest.sh, d41-pre.sh) + smarty `~/d41/` (sha256
  verified identical both ends at push); driver log `~/d41/d41-driver.log`.
- Seeded copy kept at `~/vxo-d40/rootfs.img` for reuse (D42 can boot it).

## 7. VM vs card + compliance

- All numbers VM (QEMU i586 TCG on smarty, Xvfb + socat bridge, D35 test
  kernel). Card lane untouched (A-96); luthic untouched; source image and
  `~/vxo` untouched.
- Harness only: no built image, recipe, or Sugar source modified. Writes
  confined to `~/d41*`, `~/d41-results`, `~/vxo-d40` (throwaway lineage) +
  this repo's report/board/status/harness copies.
- Rule 7: the surprise (rows before F5) was diagnosed layer by layer —
  datastore.log epochs → D40 tree comparison → jarabe source → screenshot
  pair — each step adding evidence; no problem retried.