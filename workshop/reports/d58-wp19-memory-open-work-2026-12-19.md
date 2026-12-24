# D58 — WP-19 memory with work open (VM)

- **Row:** `workshop/TASKS.md` D58 (A-120): on a D40-seeded VM boot, open Write, then
  Read with a PDF, then Terminal, one after another without closing; record
  MemAvailable, swap/zram use and PSS for jarabe and each activity after each.
  Against the SPEC's 150 MB idle figure and 256 MB total: at which activity does
  swap start? A-144 §4 order: DESK D58 first. **VM numbers.**
- **Date:** run 2026-12-19 ~20:52 PST → (fill), evidence timestamps UTC.
- **Status:** (fill — DONE / findings)
- **VM LABEL.** TCG i440fx (`-M pc`), pentium2, 256 MB, Xvfb+socat (:17).
  Touchpad/Wi-Fi/audio/suspend NOT represented. Timings here are not card
  timings; memory behaviour is close to the card's (same rootfs, same 256 MB
  budget, same zram config) but the card answer stays K8/K12-class measurements.

## 0. Rootfs deviation (disclosed up front — rule 12 territory, method is mine)

The D56/D57/D44 baseline rootfs — `xo1-v02chat/images/rootfs.ext4` @ `234ec37f…8e2d`,
the sha `~/vxo-d40/source.txt` and every prior VM measurement carries — **is gone**.
The 2026-12-19 ~15:33 PST k18 build (N32) overwrote the unsuffixed v02chat output
dir; `images/rootfs.ext4` there is now an 11-byte stub, and the current plain
`sdimage-v02chat/` input matches the k18 rootfs (`aec5cb03…`), i.e. it is no longer
a plain v02chat. RELEASE §1 always said the unsuffixed dir is overwritten by the
next build — this is that, landing on the one baseline three VM measurements used.

D58 therefore measures on the **preserved v0.1-candidate input rootfs**:
`output/sdimage-v02chat-199f048b/input/xo1-rootfs.ext4` (sha-gated in
`context.txt`) — the production artifact O16 will write, sha-named per A-142 and
never overwritten. Consequences, stated plainly:

- S0 (Home idle) is **re-measured in this run**, so the swap-onset answer and the
  stage-to-stage deltas are internally consistent regardless of the rootfs change.
- Comparison against D44/D57 idle figures (91.8 / 100.2 MiB Σ PSS) is now
  rootfs-drifted context, not a like-for-like delta. Any cross-run conclusion in
  §4 is labelled as such.
- Kernel side is unchanged: the D35/D56/D57 test kernel (`qemu-d35-src` bzImage,
  sha in `context.txt`) — the same kernel the baseline ran on.

## 1. Method

One boot, four capture points, nothing closed in between:

| stage | state | launch path |
|---|---|---|
| S0 `home` | session up, settled, no activity open | — |
| S1 `write` | + Write open | **Direct launch** (run 2+): k8-mem's D26-proven shape — bundle cwd, SUGAR_* env, the bundle's own exec line + `-b` + generated dot-free `-a`, sourced session env, detached in-guest; window = win_count on the bundle id |
| S2 `read` | + Read open with a PDF | K15/A-79 recipe (`tools/d58-guest-read-pdf.sh`): `make_pdf.py` (local, never internet) → Gio mime pre-check **fail-closed** → `journal_add.py` via sugar3.datastore in the session env → A-93 dedup confirm (delta == 1) → `journal_open.py` ShowObject(uid) primary, Journal row-click fallback → ReadActivity log must be clean |
| S3 `terminal` | + Terminal open (all three stay open) | Direct launch, as S1 |

(Run 1 used the name-driven view-click path — `ensure_list_view.py` +
`k16_launch_one.py` — and proved it unsafe on this rootfs; see F2. The stage
table above is the run-4 method, the measurement run.)

Capture set per stage (the d57 set, so the numbers are comparable in form):
`d44-mem.py` PSS table (PSS/RSS/PrivDirty/VmSwap per process + `#TOTALS`),
`/proc/meminfo`, `free`, `/proc/swaps` + zram sysfs (`orig_data_size`,
`compr_data_size`, `mem_used_total`, `num_pages`), `/proc/vmstat` pswpin/pswpout,
loadavg, `ps auxww`, host-side window tree, screenshot, epochs.

Settle gate before S0 (d57 method verbatim): ≥55 s since SSH-up, load1 < 0.5 on
two consecutive samples ≥10 s apart, datastore "Index updating" line count stable
≥15 s; cap 420 s, then capture anyway with a warning. After each launch: 30 s
settle (TCG), then capture. Launches get two attempts each; **first-attempt
failures are counted as a result, not harness noise (A-144 §2)** — every attempt
has its own log (`listview-<stage>-a<N>.log`, `k16-<stage>-a<N>.csv`).

Provenance: `context.txt` carries the sha256 of the rootfs source, kernel,
vxo.sh (29816518… — the same vxo.sh D65 pinned), d44-mem.py (sha-verified both
ends at staging) and every o12 tool. Tools transferred Pi→smarty as a tar; all
17 files sha-verified identical both ends before launch.

**Runs.** Four boots were needed; runs 1–3 each exposed one harness defect
(§5 F2–F4), all fixed in-repo (37cdc01 → 58a4ff4 → bcb06bc → d1024b7):

| run | EV dir (smarty `~/d58-results/`) | launch path | outcome |
|---|---|---|---|
| 1 | `d58-20261220T045250Z` | view-click (ensure_list_view + k16) | Write NOTFOUND ×2; Read opened via ShowObject (its log-clean FAIL was a harness count bug); stray clicks closed Read and double-launched Terminal; partial data |
| 2 | `d58-20261220T051300Z` | direct launch v1 | Write TIMEOUT ×2 — olpc could not create the launch log (root-owned dir); killed after diagnosis |
| 3 | `d58-20261220T052954Z` | direct launch v2 | Write crashed in `Activity.__init__` — launch line missing the session env (no DISPLAY/DBUS); killed after diagnosis |
| 4 | `d58-20261220T054317Z` | direct launch v3 (env sourced) | **CLEAN: FAIL=0** — Write window 5 s, Read leg 6/6 PASS, Terminal window 5 s, all three open at S3; the measurement run |

## 2. Results (run 4 — VM)

One boot; Write, Read (with PDF) and Terminal opened one after another and all
stayed open; full capture after each stage. `summary.txt` verbatim:

| stage | Σ PSS (kB) | MemTotal−MemAvailable (kB) | SwapUsed (kB) | pswpout (pages, cum) |
|---|---|---|---|---|
| home (S0, idle) | 98 523 | 63 348 | 0 | 0 |
| write (S1) | 128 724 | 87 916 | 0 | 0 |
| read (S2) | 162 959 | 112 280 | 0 | 0 |
| terminal (S3) | 181 456 | **128 364** | **560** | **140** |

Key processes (PSS kB, from `pss-*.txt`; pids stable across stages):

| process | S0 | S1 | S2 | S3 |
|---|---|---|---|---|
| jarabe.main (pid 191) | 50 195 | 42 220 | 39 638 | 38 267 |
| Write / AbiWordActivity (pid 1203) | — | 41 555 | 38 335 | 36 721 |
| Read / ReadActivity (pid 1326) | — | — | 42 188 | 40 599 |
| Terminal (pid 1406) | — | — | — | 25 419 |
| datastore-service (pid 318) | 15 555 | 14 577 | 13 960 | 13 545 |

Stage deltas (Σ PSS): Write open **+29.5 MiB**, Read open **+33.4 MiB**,
Terminal open **+18.1 MiB**. Kernel-used (MemTotal−MemAvailable) deltas:
+24.0 / +23.8 / +15.7 MiB.

Launch evidence (`launch-timings.csv`): Write window up in **5 s** (attempt 1,
pid 1203), Terminal in **5 s** (attempt 1, pid 1406). Read leg
(`read-pdf.log`): **ok=6 fail=0** — mime pre-check `application/pdf`, journal
entry uid `aa6740da-1aa8-4779-992d-c7acf4b338e8`, dedup exactly one NEW,
ShowObject opened Read, Read's log clean, single window alive after settle.

Window tree at S3 (`windows-terminal.txt`): all three activity windows present
at 1200x900 — `"Write Activity"`, `"D58 Read re-test"`, `"Terminal Activity"`
— alongside the Frame and a Journal window. (The harness's own census line
read `WriteActivity: 0` — a needle artifact: Write's window properties carry
the bundle id `org.laptop.AbiWordActivity`, which contains no "WriteActivity"
substring; fixed in the harness after the run; the window tree is
authoritative.) `shelllog-tracebacks=0`; driver exit `FAIL=0`.

**Swap detail at S3.** `/proc/swaps`: zram0 Used 560 kB of 124 532 kB.
`/proc/vmstat`: pswpout 140 pages cumulative — the first nonzero of any run.
This kernel exposes the new-style `/sys/block/zram0/mm_stat` (raw line
`577536 171483 1126400 0 1126400 0 0 4 4`): orig_data_size 577 536 B ≈ 564 kB
— cross-checks the 560 kB SwapUsed — with compr_data_size 171 483 B (~167 kB
physical for ~564 kB original: lz4 ≈ 3.4:1 on this data). The legacy
per-device sysfs files read n/a (F5).

Two observations worth recording (mechanism not established by this run):

- **jarabe.main's PSS falls 50.2 → 38.3 MiB as activities open** (RSS roughly
  flat ~66 MiB). Same pattern in runs 1 and 3 — consistent across boots; page-
  sharing redistribution is the likely family, unproven.
- **Open activities' PSS drift down slightly while idle** (Write 41.6 → 36.7,
  Read 42.2 → 40.6 MiB between their first capture and S3) — again consistent
  with the earlier runs' shapes. Stage captures are point-in-time under TCG.

## 3. The headline question

**Swap starts at the THIRD activity** — when Terminal opens on top of Write +
Read (stage S3). And it starts *trivially*: 560 kB swapped (0.45% of zram),
140 pages out cumulative, kernel-used peaking at 125.4 MiB of the ~243 MiB
usable. Idle sits at **61.9 MiB used (MemTotal−MemAvailable) — well under half
the SPEC's 150 MB idle budget** (poor-performance trigger; M2b). Nothing in
this sequence came close to thrashing; zram behaved exactly as the SPEC's
design intends — present, ready, barely touched.

Caveats, stated plainly: VM (TCG, pentium2, 256 MB) on the 199f048b rootfs —
timings and absolute memory behavior are NOT card-representative (A-88); the
card K8 run (runbook exists) remains the authoritative memory measurement. And
this is the FIRST multi-activity-open memory measurement in this lineage
(D44/D57 measured idle states), so "swap starts with the third activity" adds
information rather than contradicting them.

## 4. Comparison with the prior idle anchors (rootfs-drifted — see §0)

Context only — NOT like-for-like (different rootfs; D57's image family also
runs a zygote that 199f048b does not — zero zygote processes in run 4's `ps`):

| anchor | image | idle Σ PSS | idle used (MemTot−MemAvail) | swap |
|---|---|---|---|---|
| D44 | v02zy-era baseline | 91.8 MiB | — | untouched |
| D57 | v02zy (zygote family) | 100.2 MiB | 72.5 MiB | untouched |
| **D58 S0 (this run)** | **199f048b (v0.1 candidate input)** | **96.2 MiB** | **61.9 MiB** | untouched at idle |

The three idle figures cluster within ~8 MiB across two rootfs generations and
two session flavors — the idle budget picture is stable even though the exact
numbers are not comparable. What D58 adds that the anchors cannot: the
working-set side. Three activities open push kernel-used to 125.4 MiB and
first-touch zram (560 kB) — still far inside both the 150 MB idle budget and
the 256 MB total, on the VM. The card remains the authority (A-88).

For WP-19 specifically: the per-activity marginal costs measured here
(Write +29.5 MiB Σ PSS, Read +33.4 MiB, Terminal +18.1 MiB) are the numbers a
"how many activities fit" discussion should start from — with the VM caveat
attached, and with the note that jarabe's own PSS *fell* ~12 MiB across the
sequence (unexplained; §2), so the naive sum overstates the true marginal cost
by roughly that much.

## 5. Findings / incidents / notes

### F1 — the VM baseline rootfs is gone (process finding)

`xo1-v02chat/images/rootfs.ext4` @ `234ec37f…` — the source sha recorded in
`~/vxo-d40/source.txt` and carried by the D44/D56/D57 measurements — no longer
exists: the 2026-12-19 ~15:33 PST k18 build (N32) overwrote the unsuffixed
v02chat output dir (RELEASE §1 always said the next build overwrites it). The
path now holds an 11-byte stub, and the current plain `sdimage-v02chat/` input
matches the k18 rootfs (`aec5cb03…`) — it is no longer a plain v02chat either.
**Lesson for future VM work: pin measurement sources to sha-named preserved
inputs (the A-142 convention), never to working output dirs.** D58 uses
`sdimage-v02chat-199f048b/input/xo1-rootfs.ext4` (the v0.1 candidate input) —
preserved, sha-gated in `context.txt`, and the artifact O16 will actually write.

### F2 — the name-driven view-click launch path is unreliable on this rootfs (run 1)

`ensure_list_view.py`'s F4 + "List view" radio hunt misbehaved on the 199f048b
rootfs in the VM: it landed the Frame on the **empty Journal view** (screenshot
`home.png`: "Your Journal is empty", a stale-extents click leaving the Sort
dropdown open), so every name-driven launch NOTFOUNDed — and the stray clicks
then **closed the ShowObject-opened Read window** and **double-launched
Terminal** (two `terminal.TerminalActivity` processes, PSS 25736 + 25886 kB,
two 1200x900 "Terminal Activity" windows in `windows-terminal.txt`).
Contrast: the same tooling HIT on the v02zy rootfs in D65's K8 rehearsal
(view-click 0.828/0.813 s). Why the difference (image family? zygote flavor?
tree-settling timing?) is an open question — **flagged for the architect
because the K8 card runbook's view-click path inherits this risk on
v02chat-lineage images.** D58 run 2+ launches via the direct path instead.

### F3 — Read-with-PDF works on this rootfs; one harness bug made it look broken (run 1)

The K15/A-79 recipe passed end to end in-guest: Gio mime pre-check answered
`application/pdf` (the K15 defect class — missing mime DB — is NOT present on
this rootfs), `journal_add.py` created the entry (uid captured), the A-93 dedup
confirm saw exactly one new matching entry, and `journal_open.py`'s ShowObject
path **opened Read** (single window, confirmed). The run's `FAIL logs-clean`
was a harness bug, not a product failure: `grep -c` prints "0" *and* exits 1 on
no match, so `|| echo 0` doubled the value and the string compare failed. Fixed
in 58a4ff4 (`|| true` + default); the underlying log was clean
(failed-to-start=0, can-not-load=0, traceback=0).

### F4 — three direct-launch bugs, fixed across runs 2–3 (all in-harness, no product defect)

1. **Redirect into a root-owned dir** (run 2): the launch log path lived in
   `/tmp/d58-ev` (root:root 755); olpc could not create it, the failed redirect
   killed the command *before python ran* — two 240 s TIMEOUTs, empty logs, no
   activity log, dmesg clean. Fix: pre-create the log as root, chown olpc.
2. **Naive pid search** (run 2): the `su`/`sh` wrapper cmdlines carry the whole
   `-b <bundle>` string and briefly match a cmdline grep — run 2 "found" client
   pids that were never clients. Fix: require `comm == python3`.
3. **Missing session env** (run 3): the launch line never sourced
   `session.env`, so no DISPLAY/DBUS_SESSION_BUS_ADDRESS —
   `Gtk.IconTheme.get_default()` returned None and sugar3's `Activity.__init__`
   died with `'NoneType' object has no attribute 'append_search_path'`
   (activity.py:341; the GDK_IS_SCREEN assertion appears first in the log).
   k8-mem's `as_user` has always sourced the session env; the port had not.
   Fix: `set -a; . session.env; set +a` at the head of the launch line.
   Run 4 is the first attempt with all three fixed.

### F5 — zram exists and matches SPEC; legacy sysfs stats absent, mm_stat live

`/proc/swaps` shows `/dev/zram0`, 124 532 kB (≈50% of the ~243 MB usable — the
SPEC S02zram figure), priority -2. The legacy per-device sysfs files
(`/sys/block/zram0/orig_data_size` etc.) read n/a on this kernel, but the
new-style `/sys/block/zram0/mm_stat` is live and its first field
(orig_data_size = 577 536 B at S3) cross-checks `/proc/swaps` Used (560 kB) —
the two sources agree. Swap-activity truth at every stage came from
`/proc/swaps` + `/proc/vmstat` pswpin/pswpout: zero through S2, **560 kB /
140 pages at S3** (§2–3).

### F6 — S0 is reproducible across boots

Σ PSS 99 696 / 98 586 / 98 025 / 98 523 kB and MemTotal−MemAvailable 67 072 /
63 400 / 63 336 / 63 348 kB across the four boots — run-to-run spread ~1.6 MiB
Σ PSS / ~3.6 MiB MemAvailable. Enough stability to treat a single boot's stage
deltas as meaningful at the ±few-MiB level.

## 6. Evidence

smarty (all under `~/`):

- `d58-results/d58-20261220T054317Z/` — **run 4, the measurement run** (EV;
  `current-ev.txt` points here): `summary.txt`, per-stage `caps-*.txt`
  (meminfo/free/swaps/zram mm_stat/vmstat/loadavg), `pss-*.txt` (d44-mem.py
  tables), `windows-*.txt`, `ps-*.txt`, `launch-timings.csv`, `read-pdf.log`,
  `final-windows.txt`, `driver.log`, `context.txt` (source shas),
  `home/write/read/terminal.png`, `guest-manifest.txt`, console logs.
- `d58-results/d58-20261220T045250Z/` — run 1 (view-click path; partial).
- `d58-results/d58-20261220T051300Z/`, `d58-results/d58-20261220T052954Z/` —
  runs 2–3 (killed after diagnosis; their launch logs are the F4 evidence).
- `d58/tools/` — harness + staged tools (17 files, sha-verified both ends);
  `launcher-stdout-r{2,3,4}.log`; `d58-vm/` — the run-4 rootfs copy, kept
  (`rm -rf ~/d58-vm` for a clean slate).

Pi: `~/.hermes/cache/scratch/d58-ev-r4/` (run-4 pull, complete) and
`~/.hermes/cache/scratch/d58-ev/` (run-1 pull).

Repo commits carrying the method: `37cdc01` (harness v1), `58a4ff4` (direct
launch + guest count fix), `bcb06bc` (log pre-create + comm-checked pid
search), `d1024b7` (session env in the launch line), plus the census-needle
fix and this report in the closing commit.