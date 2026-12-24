# D56 — v0.1 activity launch times, VM (baseline for the zygote A/B)

- **Row:** `workshop/TASKS.md` D56 (WP-19 / K16): launch time of the nine v0.1 activities
  on a D40-seeded boot of the v02chat rootfs; each launched from the Home ring by
  XTEST (pointer parked between launches, A-116); timed click→first window (D35
  watcher) and click→toolbar reachable in AT-SPI; closed with the stop button;
  2 rounds; note any second click. "This is the baseline the zygote is measured
  against." A-120. **VM numbers.**
- **Dates:** run 2026-12-18 ~21:00 PST → 2026-12-19 ~00:45 PST (two cron sessions;
  all evidence timestamps UTC 2026-12-19).
- **Status:** DONE — with one scope question for the architect (§4, Q-D56-1): the
  shipped v0.1 ring carries **seven** activities, not nine. Read and Terminal ship
  `favorite:false` via an upstream data file; they are launchable through the
  product's own List view (probe-confirmed, §4.4) but not from the ring as shipped.
- **VM LABEL.** TCG i440fx, pentium2, 256 MB, Xvfb+socat (:17, geode accel on),
  touchpad/Wi-Fi/audio/suspend NOT represented. Nothing here predicts card timings
  directly; these are the software-side baseline D57 compares against.
- Harness committed at `workshop/reports/d56-evidence/harness/`; key evidence excerpts in
  `workshop/reports/d56-evidence/`; full rounds on smarty under `~/d56-results/`.

## Headline numbers (VM, 7 activities × 2 rounds = 14 clean cycles)

| metric | min | median | mean | max |
|---|---|---|---|---|
| Δ1 click→first activity window (s) | 4.03 | 5.07 | 5.00 | 5.97 |
| Δ2 click→toolbar in AT-SPI (s) | 4.83 | 6.24 | 6.77 | 9.18 |

Per-round means: Δ1 4.90 / 5.11 s; Δ2 6.63 / 6.91 s. Round-to-round spread per
activity ≤ 0.60 s (Δ1) and ≤ 1.20 s (Δ2). **Zero second clicks, zero dialogs,
all 14 closes via the name-matched Stop button** (top of the close ladder;
alt-F4/pkill never needed). Read/Terminal: recorded FAIL-NOICON rows — not on the
ring in the shipped state (§4).

## 1. What the row asks

A per-activity click→window and click→toolbar table for the v0.1 activity set on
the v02chat rootfs, two rounds, same method D57 will repeat on v02zy — so the
harness, seed, and measurement points must be reusable and the numbers VM-labelled.

## 2. Harness

One driver (`workshop/reports/d56-evidence/harness/d56-run.sh`, ~800 lines, bash) drives the
existing `vxo.sh` VM stack; no new emulator machinery:

- **Boot**: `-snapshot` fresh copy of the sha-matched v02chat rootfs
  (`234ec37f…536c8e2d`, identical to `xo1-v02chat/images/rootfs.ext4` and to the
  D40 source), D40 seed injected by `vxo.sh` itself.
- **Watcher inject**: `~/d35-inject/d35-inject.sh` appends the D35 window watcher
  to rcS; `vxo.sh` gates injection on an `$RUN/injected` marker and re-copies the
  rootfs only when the source sha changes, so the watcher persists across rounds
  (verified each round: "D35 watcher running", WATCH-BEGIN line present).
- **Readiness gates** (added after measure round 1 failed on them — §5 bugs 12/13):
  `home_gate` (jarabe.main in the process tree) then **`ring_gate`** — an extents
  canary (any node 50–120 px on both axes below y=100) proving the ring actually
  rendered, before any cycle runs.
- **Launch**: calibrated XTEST click on the tile centre (`d56-press.py`, guest-side
  python-xlib); pointer parked at (150,150) between launches (A-116).
- **Timing**: Δ1 from the D35 watcher's WNEW line matched on `bundle=<id>` (the
  watcher's bundle/name/aid fields verified intact on sugar 0.122 — §8); Δ2 polls
  AT-SPI for a frame whose toolbar node matches the activity name. Guest-clock
  epochs only on both sides (D41 lesson — no host/guest skew).
- **Close**: ladder — name-matched Stop button first, then position fallback,
  alt-F4, pkill; each rung logged with its method.
- **Validation**: `validate_table` checks every calibrated coordinate against a
  live extents node (≤30 px) before the round starts; post-round drift check warns
  if a tile moved.

Bounds: `SSH_WAIT=180 JARABE_WAIT=150 HOME_GATE=160 RING_GATE=240 HOME_SETTLE=10
WNEW1=240 WNEW2=180 PROBE_MAX=150 CLOSE1=6 CLOSE2=40`.

## 3. What calibration found

### 3.1 The ring tiles have no ATK names — ever
`favoritesview.py` builds tiles as raw GTK buttons with custom draw handlers;
they expose **zero accessibles** (no name, no description, no action). Every
name-based lookup returns nothing — this was the stall that killed the previous
calibrate run ("waiting for 'Calculate Activity' icon node"). Geometry is the only
handle.

### 3.2 Ring geometry (calibrated, `d56-20261219T075633Z-calibrate`)
Seven tiles in a heptagon (radius ≈ 185 px, tiles 71×71) around the owner mark:

| activity | x | y | frame name |
|---|---|---|---|
| Calculate | 605 | 265 | Calculate Activity |
| Chat | 766 | 342 | Chat Activity |
| Maze | 806 | 516 | Maze Activity |
| Memorize | 694 | 656 | Memorize Activity |
| Paint | 516 | 656 | Paint Activity |
| TurtleBlocks | 404 | 516 | TurtleBlocks Activity |
| Write | 444 | 342 | Write Activity |

Two non-tile nodes at ring centre: (600,450) 108×108 = **the owner mark** (not a
launch target) and (599,523) 39×39 = a widget. Both correctly mapped NONE.
**Read and Terminal have no tiles** — §4.

### 3.3 Stop button
Activity frames carry a name-matched Stop button at (1093,0,53,53) — centre
(1119,26), same screen position as the home toolbar's List-view radio (different
frame states; no conflict observed). All 14 closes hit the name match.

### 3.4 The phantom frame — RESOLVED
Each boot grows a persistent `<unnamed>` 1×1 frame at (-200,-200) whose second
copy survives every close attempt (alt-F4, stop, pkill). It is a **duplicate
`<unnamed>` main.pyc frame line**, not a distinct window. Fix: `sort -u` at all
four frame-diff sites (frbase, both calibrate polls, the pre-candidate check) —
collapsing identical lines kills the contamination while genuinely new named
frames still diff through (the app field differs). The first fix pass patched
three of four sites; the missed fourth (the SKIP-triggering pre-candidate check)
reproduced the identical failure — §5 bug 14.

## 4. Seven, not nine: root cause and the launch paths that do exist

### 4.1 The ring is the favorites view
`favoritesview.py` draws exactly the bundles where
`bundleregistry.is_bundle_favorite() && show_launcher`. Seven tiles = seven
favorites.

### 4.2 Why Read and Terminal are not favorites
First boot scans installed bundles and writes
`~/.sugar/default/favorite_activities`; `_load_hidden_activities` reads the file
named by `$SUGAR_ACTIVITIES_HIDDEN` — set by `/usr/bin/sugar` to
`/usr/share/sugar/data/activities.hidden`, an **upstream sugar3-0.122 data file**
(identical in the v02zy tree; no repo patch touches it) listing, among others,
`org.laptop.Terminal` and `org.laptop.sugar.ReadActivity`. Those two get
`favorite:false`; the ring shows seven. Live profile evidence (diag VM):

```
Calculate/Chat/Maze/Memorize/Paint/TurtleBlocks/Write  favorite: true
Read (id 124)          favorite: false
Terminal (id 47)       favorite: false
```

The pristine image ships **no** `.sugar/default` at all — the profile (and the
hidden-list-driven favorites state) is created at runtime. This is stock v0.1
behaviour, not something our patches introduced.

### 4.3 Consequences
1. The row's "nine … from the Home ring" is **not realisable on the shipped
   artifact** — no amount of harness work puts eight more tiles there.
2. `docs/HANDTEST-v0.1.md` step 6 (O14): "one click … write down the nine times"
   hits the same wall on the card — the owner cannot click Read/Terminal on the
   v0.1 ring. K16 (frozen, folded into O14) assumed nine.
3. D57's A/B stays valid regardless: same seven tiles, same method, both roots.

### 4.4 Launch paths that DO exist in the shipped product (source-verified, probe-confirmed)
- **List view** (toolbar radio at (1119,26), Ctrl+2): `activitieslist.py`'s
  `ListModel._add_activity` applies **no hidden/favorites filter** — all eight
  non-Journal activities are listed. Probe `probe-listview-20261219T083455Z`:
  107 AT-SPI nodes after the click; tree contains `table cell 'Read Language,
  Documents, Media'` and `table cell 'Terminal Utilities, System'`; screenshot
  shows all nine rows with versions matching D55's audit (47/86/32/59/72/124/47/
  220/101), Read+Terminal the only outline stars.
- **Favorites star** in List view per row → `set_bundle_favorite` → re-adds to
  the ring (a persistent profile change reachable through the product UI — no
  system-file editing needed).
- **Search entry** (`homebox.py` key handler: Return with a single match →
  `run_activity`) — source path exists; not separately probed (List view suffices).

### 4.5 Measurement-scope decision (taken in-harness, reversible)
Measure the **shipped state**: seven activities from the ring as the primary
baseline; Read/Terminal recorded as FAIL-NOICON evidence rows; **no system-file
edits** (keeps D40's "nothing in the image is modified" boundary). If the
architect wants nine-from-ring numbers instead, drop the two entries from
`activities.hidden` (or seed `favorite:true`) in a follow-up round — the harness
supports it unchanged. **Q-D56-1** (§8).

## 5. Harness bug log (all fixed; kept because D57 reuses this harness)

1. ssh `-n` zero-byte staging (previous session) — fixed.
2. bash 3.2 single-`local` crash — fixed by splitting locals …
3. exact-key frame matching → normalized substring globs — fixed.
4. late ATK name → 45 s named-frame wait — added.
5. hidden phantom nodes → `--showing` — added.
6. driver-death qemu leak → EXIT trap — added.
7. calibrate stall (no ATK names) → geometry calibration — §3.1/§3.2.
8. phantom frame → `sort -u` dedup — §3.4.
9. icon-table field order: writer emitted `cx cy frame act` rows under an
   `act cx cy frame` header; all three readers expected act-first → **zero rows
   ever matched** → every calibrated cycle fell through to `pick_icon` → 9×
   FAIL-NOICON in round 1b. Fixed at the writer; readers untouched. Lesson: the
   header is a contract — test readers against real file bytes.
10. `home_gate`'s ≥25-node threshold passes on the bare toolkit (~30 nodes) while
    jarabe is still importing → round 1b ran every cycle before the ring existed
    (empty frames-base, all rows drifted, 9× FAIL-NOICON). Fixed with `ring_gate`
    (extents canary). Boot-to-ring varied 36–70 s across boots; a node-count gate
    is not a readiness signal.
11. **`wait_wnew` zero-wait**: `local bid=$1 woff=$2 tmo=$3 t_end=$((SECONDS + tmo))`
    — bash expands every RHS of a combined `local` **before binding any of them**,
    so `tmo` expanded as 0, `t_end == SECONDS`, and the wait loop ran **zero
    times** ("no window within 240s" logged 2 s after the press while the window
    opened 9.3 s later; every cycle LAUNCH-FAILed). Reproduced on smarty's bash
    5.3.15 (combined form → t_end=0; split form → t_end=240). Same family as
    bug 2 — combined locals bite through arithmetic too, not just under `set -u`.
    Fixed by splitting; audited the other four `SECONDS +` sites (globals/literals —
    safe). The Calculate window that did open blocked every subsequent tile click
    (cascade), which is why round 1a showed seven consecutive failures.
12. Phantom-fix incompleteness: three of four diff sites patched; the fourth
    (pre-candidate check) reproduced the identical calibrate failure. When a fix
    targets a pattern, grep for **every** instance.
13. Probe script skipped `capture_session_env` → `/tmp/d35-ev` empty → every
    `run_as` silently failed (`d36-as-olpc.sh` sources session.env for DISPLAY) →
    ring gate burned its timeout, the List-view click was a no-op. Fixed + rerun
    (probe v2, `probe-listview-20261219T083455Z`). Standalone copies of a harness
    must replicate the driver's full staging sequence.

## 6. Calibration map

§3.2's table is the map; `workshop/reports/d56-evidence/calib-map.tsv` carries the raw
file (7 tiles + 2 NONE rows). `validate_table` re-verified all seven coordinates
against live extents at the start of both measure rounds ("every row has a node
within 30px" ×2).

## 7. Launch-time results

`workshop/reports/d56-evidence/summary-r1.tsv` / `summary-r2.tsv` (raw); Δ in seconds:

| activity | Δ1 r1 | Δ1 r2 | Δ2 r1 | Δ2 r2 | second click | dialog | close |
|---|---|---|---|---|---|---|---|
| Calculate | 5.37 | 5.97 | 7.27 | 7.37 | 0 | 0 | stopbtn-name |
| Chat | 4.42 | 4.38 | 6.03 | 6.02 | 0 | 0 | stopbtn-name |
| Maze | 4.03 | 4.30 | 4.83 | 6.03 | 0 | 0 | stopbtn-name |
| Memorize | 4.84 | 5.23 | 6.08 | 6.27 | 0 | 0 | stopbtn-name |
| Paint | 5.02 | 5.20 | 6.12 | 6.22 | 0 | 0 | stopbtn-name |
| TurtleBlocks | 4.92 | 5.12 | 8.92 | 9.18 | 0 | 0 | stopbtn-name |
| Write | 5.69 | 5.57 | 7.17 | 7.25 | 0 | 0 | stopbtn-name |
| Read | noicon | noicon | — | — | — | — | not on ring (§4) |
| Terminal | noicon | noicon | — | — | — | — | not on ring (§4) |

Rounds: `d56-20261219T081906Z-r1`, `d56-20261219T082338Z-r2` (fresh `-snapshot`
boot each; watcher inject persisted; ring gate passed on both).

Notes:
- Δ1 is solid: the watcher logged `bundle=<correct id>` + `name='<X> Activity'` +
  a unique `aid=` for every window (evidence excerpt committed); both sides use
  guest-clock epochs.
- Δ2 is an **upper bound** at poll granularity (~5 s poll cadence + AT-SPI walk
  time); TurtleBlocks' 8.9–9.2 s may be walk cost, not launch cost.
- No cold-cache penalty visible at this granularity (r1 Calculate 5.37 vs r2
  5.97 — noise); both rounds ran with a warm host page cache, per the row's
  standing note.
- **Against K16's concern** (card launches feeling like 10–25 s): the v0.1
  software stack launches in **4–6 s** in the VM. If the card shows 10–25 s, the
  excess is hardware/IO-side (SD reads, CPU), not Sugar — that split is what
  O14/K18 on the card and D57's zygote A/B will quantify. VM numbers do not
  predict card numbers; they are the baseline D57 measures against.

## 8. Findings for the architect / D57

- **Q-D56-1 (scope call, blocks nothing but matters for O14):** the v0.1 ring
  ships seven activities; Read + Terminal are `favorite:false` via upstream
  `activities.hidden` (§4). O14's hand test says "nine … one click" — the owner
  physically cannot click two of them on the ring. Options: **(a)** amend the
  hand-test step to use the List view for those two (no image change; probe proves
  the path); **(b)** recipe change to unhide/seed-favorite them (image change →
  rule 12, rebuild); **(c)** accept seven-from-ring and document. Harness supports
  all three unchanged.
- **D57 readiness:** `xo1-v02zy/images/rootfs.ext4` present on smarty (symlink →
  `rootfs.ext2`, sha `0b6fef79…`, ≠ v02chat's), `sdimage-v02zy-d3b9ebb7`
  preserved. Same harness + same seed + same seven-tile method applies; expect
  the zygote's resident-memory difference to show up in D58-style PSS runs too.
- **Watcher note for reuse:** D35 watcher's `bundle=`/`name=`/`aid=` fields are
  intact on sugar 0.122; the `pid=` field carries binary garbage (raw property
  read) — cosmetic, unused for matching.
- **Zombie frames:** each launch+close cycle leaves one persistent `<unnamed>`
  main.pyc zombie (1×1 @ -200,-200). Harmless here (unnamed → never matches an
  activity name; `sort -u` collapses duplicates) but tree size grows across long
  rounds — relevant for any multi-hour harness.

## 9. Evidence

Repo (committed): `workshop/reports/d56-evidence/harness/` (d56-run.sh, d56-press.py,
d56-atspi.py, probe-listview.sh), `summary-r1.tsv`, `summary-r2.tsv`,
`calib-map.tsv`, `icon-table.tsv`, `watcher-r1-activity-lines.txt`,
`listview-tree.txt`, `listview.png`, `home-ring.png`.

Smarty (full rounds, retained): `~/d56-results/` — good rounds
`d56-20261219T081906Z-r1`, `d56-20261219T082338Z-r2`,
`d56-20261219T075633Z-calibrate`, `d56-20261219T080319Z-inject`,
`probe-listview-20261219T083455Z`; harness-bug rounds kept as provenance
(`…074853Z-calibrate` phantom-recurrence, `…080505Z-r1` gates+table,
`…081054Z-r1` zero-wait, `probe-listview-20261219T083002Z` missing session-env).

Pi scratch (~/.hermes/cache/scratch/d56/, auto-pruned): working copies, diag
tools, earlier-session diagnostics (`diag-phantom.log` — the phantom characterisation).
