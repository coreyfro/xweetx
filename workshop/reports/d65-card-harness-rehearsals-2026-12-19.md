# D65 — Card-harness rehearsals for K8 and K18 (VM)

Date: 2026-12-19 ~18:40 → ~20:00 PST (cron-1839 onward). Executor: Hermes (agent), autonomous cron runs.
Task line: `workshop/TASKS.md` D65 — "Card-harness rehearsals for K8 and K18, D64-style, so each card run
works first time ... Fix tools only; write each card runbook (commands, expected outputs, the end state)" (A-142).

**Result: BOTH lanes rehearsed; 3 tool/harness bugs found and fixed; both card runbooks below are
VM-proven end to end.**

| lane | image | runs | verdict |
|------|-------|------|---------|
| K8 (zygote matrix) | `sdimage-v02zy-df34c341` (N28) | 4 (run 1 finding; 2-3 fix verification; 4 final) | **GREEN** — runbook proven |
| K18 (boot A/B procedure) | `sdimage-k18-ed871354` (N32) | 3 (run 1 timing; 2 finding 4; 3 final) | **GREEN** — 3/3 boots, runbook proven |

Every number in this report is a **VM** number (QEMU TCG pentium2, 256 MB, Xvfb + socat bridge);
the card runs produce the real data. The card lane itself was untouched (no .152 contact, no lock,
no card-image writes anywhere).

## Method (shared)

* **Rootfs**: throwaway sparse copies of the CARD images' own `input/xo1-rootfs.ext4`
  (N28 `df34c341…`, N32 `ed871354…` — SHA256SUMS-verified images on smarty). vxo.sh makes the copy;
  `-snapshot` per boot = identical cold state every boot; the source image is NEVER modified.
* **Kernel**: `~/d62/kernels/var-618.xo1`, sha-gated `3c7a5e80…` (same gate as d62-partA.sh) —
  the shipped 6.18.68 config + `qemu-test.fragment` (virtio block/net built in), LOCALVERSION
  untouched so the rootfs module tree loads unmodified (D35 lesson). Why a variant: the shipped
  card kernels carry NO virtio (they target the card's USB boot — N31 note), so they cannot boot a
  virtio-disk VM.
* **Route**: virtio, loglevel 6 (kernel phase on serial; D35/D62 precedent), intro pre-seeded
  (D40 `VXO_SEED_INTRO=1`: measurement boots go straight to Home), X via Xvfb :17 + socat bridge,
  SSH 127.0.0.1:2222. vxo.sh sha-pinned (`29816518…`, Pi == mirror).
* **Harness**: `tools/d65-vm-harness.sh` (new, this run) — `k8` / `k18 [boots]` subcommands, runs on
  smarty, guards (kernel sha, no foreign qemu, display/port free), bounded waits everywhere, stops
  its own VM, exits non-zero on FAIL. Evidence on smarty `~/d65-results/<ts>-<lane>/`; key artifacts
  pulled to `workshop/reports/d65-evidence-2026-12-19/`.

## K8 rehearsal — k8-mem.sh matrix on the N28 image

D28 dry-ran the matrix on the **N25** image; this is its first run on the **N28** rootfs the owner
will actually write (O17). Procedure per the D28 runbook: stage `k8-mem.sh` + the five o12-session
tools + `xo-xtest.py` into the guest (`/root/o12-tools`, 755/644 — D28 bug 3/8 lessons), wait for a
live session, `K8_LABEL=VM sh /root/o12-tools/k8-mem.sh`, pull the CSV + evidence back.

### Run 1 — matrix GREEN except the first View launch (finding 1)

Evidence: `workshop/reports/d65-evidence-2026-12-19/k8-run1/` (CSV + full run log).smarty twin
`~/d65-results/20261220T025417Z-k8/`. Boot→SSH→session ≈ 2.5 min; matrix ≈ 6 min.

* All **7 scenarios recorded** (pre, zygote-idle, zygote-1, zygote-2, normal-1, normal-2, restored);
  CSV 25 data rows, 23 columns intact; process roles all present and correct
  (`session`, `zygote`, `zygote-child`, `client`); zygote lifecycle worked (starter up → stop →
  socket gone → restore serving again).
* Launches that worked: **normal-1 (Calculate, View click) 0.840 s**; zygote-2 (Maze, direct)
  3.11 s; normal-2 (Maze, direct/fallback) 3.21 s. Memory behaved (MemAvailable 178 → 151 MB
  across the matrix; zram idle at 12 kB, no swap pressure this run — D28 run 2 showed zram catching
  under normal-2, run-dependent).
* **Finding 1 (tool bug — the rehearsal's headline catch):** the FIRST View launch after boot
  (zygote-1) failed: `ensure_list_view` saw no AT-SPI rows for ~30 s (F4 path + 3 radio clicks, all
  unverified), k16 then NOTFOUND → recorded honestly as `TIMEOUT` (no fabricated numbers). The
  IDENTICAL launch minutes later (normal-1) HIT at 0.84 s. Diagnosis: post-boot AT-SPI settling
  transient — the D28 bug-9 family, longer-lived under TCG on this image.
  **Fix (tools-only, within D65 scope):** one bounded retry with a 15 s settle gap in
  `view_launch` (`tools/k8-mem.sh`); both attempts stay in the evidence (appends); double failure
  still records `TIMEOUT` with note `launch failed x2`. Verified by the re-run below.

### Run 2 — retry verified; the transient is longer than one retry (finding 1b)

smarty `~/d65-results/20261220T033027Z-k8/`. With the k8-mem retry in place, the first View
launch STILL failed — attempt 1 (LISTVIEW unverified + NOTFOUND), 15 s settle, attempt 2 failed
too — while the NEXT View launch (normal-1, ~2 min later) HIT on its first attempt. Conclusion:
the post-boot settling window on this image family can exceed ~75 s; a single short retry is not
enough by itself.

### Run 3 — pre-flight warm-up is the effective fix; matrix fully GREEN

smarty `~/d65-results/20261220T034403Z-k8/`. Harness change: one pre-flight
`ensure_list_view` pass (as the session user, `set -a` env) before the matrix starts. The
pre-flight itself timed out — but the ACT of poking the tree (F4 toggle + radio clicks + waits,
~45-60 s) warmed it: **zygote-1 then HIT on attempt 1 at 0.816 s**, and the whole matrix was
green:

| scenario | launch | time |
|----------|--------|------|
| zygote-1 | Calculate, View click | **0.816 s** (attempt 1, HIT) |
| zygote-2 | Maze, direct | 3.08 s |
| normal-1 | Calculate, View click | 0.825 s |
| normal-2 | Maze, direct | 3.29 s |

Swap counters 0 across the matrix; MemAvailable 178 -> 151 MB at the heaviest point; zram idle
(12 kB). The k8-mem internal retry stays as the safety net (it did not fire here). The card
runbook therefore includes the pre-flight step.

### Finding 2 (harness): guest evidence pull — two stacked bugs

Runs 1-3 each lost most of the guest evidence dir: (a) the guest busybox tar has **no gzip** —
every `-z` form failed (`cz`, `czf -`, `czf file`); (b) the find-based fallback ran an
`ssh cat` inside `while read ... done < manifest`, and the ssh **ate the manifest from stdin**
after the first file — runs 2 and 3 pulled exactly one file each (the twin of the d56
"never `ssh -n` when piping data through ssh stdin" lesson, in reverse). Fix in the harness:
find-based primary pull with `-n` cats (`-n` BEFORE the destination — after it would become part
of the remote command), manifest count verified, loud `PULL-FAIL` lines. Run 4 below verifies.

### Run 4 — final verification: pull fix proven; matrix reproduced GREEN

smarty `~/d65-results/20261220T035239Z-k8/` (pulled whole to `workshop/reports/d65-evidence-2026-12-19/k8-run4/`).

* **Pull fix proven**: `manifest=11 local=11` — the complete guest evidence set came back
  (CSV + the 10-file `ev-VM-*` dir: run.log, meta.txt with tool shas + boot_id, k16/listview
  logs, session.txt, zygchildren before/after) plus pre-flight logs, console, source.txt.
* **Matrix reproduced**: zygote-1 view-click **0.828 s on attempt 1** (pre-flight warm-up — the
  same result as run 3's 0.816 s), zygote-2 direct 3.20 s, normal-1 0.813 s, normal-2 3.11 s —
  runs 3 and 4 agree within ±0.2 s on every launch.
* **CSV verified**: 32 data rows, all 7 scenarios, **0 TIMEOUT rows**, roles
  `session`/`zygote`/`zygote-child`/`client` all present, first column `VM`.

**K8 lane verdict: GREEN.** The card procedure (stage -> pre-flight warm-up -> one command ->
collect) is proven end to end on the N28 rootfs the owner will write.

## K18 rehearsal — 3 cold boots of the N32 image, D35 window-level method

d35-inject instrumentation on the copy (INIT-START inittab marker, marked rcS, WNEW window watcher;
VM stopped, after vxo.sh's own injection — the documented order). Per boot: markers from
`/run|/tmp/d35-times.log`, first jarabe window = first WNEW matching `main.pyc`, Home = WNEW
quiescence (count stable 20 s — the D35 rule), F5 via `xo-xtest.py key F5` as the session user,
Journal window via `win_count.py` (+ WNEW journal grep as secondary), tracebacks from
`/home/olpc/.sugar/shell.log*` + the serial console.

### Run 1 — boot chain GREEN and remarkably consistent; F5 leg invalid (finding 3)

Evidence: smarty `~/d65-results/20261220T030448Z-k18/` (3 boot dirs; F5 leg void — see below).

Boot-phase markers (guest clock, uptime seconds; epoch in the logs):

| phase | boot 1 | boot 2 | boot 3 | spread |
|-------|--------|--------|--------|--------|
| RC-BEGIN | 0.89 | 0.84 | 0.85 | ±0.03 |
| **S40xorg START→END** | **2.59→2.61 (0.02 s)** | **2.55→2.57 (0.02 s)** | **2.55→2.56 (0.01 s)** | ±0.01 |
| RC-DONE (rcS total 2.3–2.4 s) | 3.27 | 3.20 | 3.20 | ±0.04 |
| SESSION-EXEC | 4.34 | 4.31 | 4.30 | ±0.02 |
| first WNEW (any window) | 10.35 | 10.26 | 10.34 | ±0.05 |
| first jarabe window (`main.pyc`) | 11.57 | ~11.6 | ~11.6 | — |
| last WNEW (Home burst ends) | 13.76 | 14.09 | 14.03 | ±0.17 |
| WNEW total | 13 | 13 | 13 | 0 |

* **D38 is directly visible**: S40xorg now costs **0.01–0.02 s** (D35 measured it at 3.0 s on
  edcc9629 — the hard-coded `sleep 3`). rcS total lands at 2.3–2.4 s vs D35's 6.3 s. (Different
  rootfs than D35's tree, so not a pure A/B — but the per-script S40xorg timing is the clean
  signal, and it is the change D38 made.)
* **Zero tracebacks** on all 3 boots: 0 in `/home/olpc/.sugar/shell.log*`, 0 on the serial console
  — the 0012 deferred Journal + View Source imports are clean through session start (the point of
  the K18 A/B).
* **Finding 3 (harness bug)**: `session_env.py` died with `PermissionError` writing
  `/tmp/d65-tools/session.env` — the session user cannot write into the root-owned tool dir (the
  D28 bug-1 family). Every `. session.env` call then failed, so **F5 was never actually pressed**
  and the Journal confirmation leg is void for run 1 (the boot-chain and traceback data above are
  unaffected — they need no session env). **Fix:** session env to `/tmp/.d65-session.env`
  (world-writable /tmp), sourced from there by the F5/win_count calls.
* Minor caveat: the INIT-START inittab marker does not append to the TIMES log (RC-BEGIN at ~0.85 s
  is the usable init reference; kernel→init is readable from the serial console at loglevel 6).

### Run 2 — verification attempt; finding 4 (export semantics)

smarty `~/d65-results/20261220T031609Z-k18/`. Boot chain green again (identical timing shape to
run 1), but with the env file now written correctly the tools STILL saw no DISPLAY
(`win_count` -> NODISPLAY, `xo-xtest` fell back to `:0`).

* **Finding 4 (harness)**: `session_env.py` writes PLAIN `KEY=VALUE lines (no `export`),
  so sourcing without allexport leaves the variables unexported. The battle-tested callers
  (`k8-mem.sh` as_user, D56) all source with `set -a; . env; set +a`. Fixed in the harness (and
  in the runbooks above).

### Run 3 — verification GREEN: 3/3 boots pass the full procedure

smarty `~/d65-results/20261220T033027Z-k18/` (pulled to `workshop/reports/d65-evidence-2026-12-19/k18-run3/`,
incl. per-boot screenshots). Harness verdict: `FAIL=0 (passed 3/3)` — every boot reached Home,
F5 was pressed, the Journal window was confirmed, zero tracebacks:

| boot | RC-BEGIN | RC-DONE | SESSION-EXEC | first jarabe window | WNEW total | Journal pre/post F5 | F5 | tracebacks |
|------|----------|---------|--------------|---------------------|------------|---------------------|----|------------|
| 1 | 0.88 | 3.19 | 4.31 | 11.62 s | 13 | 1 / 1 | pressed | 0 / 0 |
| 2 | 0.87 | 3.38 | 4.49 | 11.76 s | 13 | 1 / 1 | pressed | 0 / 0 |
| 3 | 0.87 | 3.27 | 4.38 | 11.60 s | 13 | 1 / 1 | pressed | 0 / 0 |

(The Journal pre-F5 count of 1 is the D41 semantics made visible: the shell auto-starts the
Journal at session start, so F5's job on a completed-profile boot is to MAP the already-loaded
window — the runbook says exactly this.)

## Card runbook — K8 (after O17: owner writes the N28 card from `sdimage-v02zy-df34c341`)

Prereqs: O17 done (owner wrote the card, agent's key in sshkeys.pub, XO on the bench network);
card reachable over SSH; `xo-lock show` taken/released per A-31/A-8 for card-changing work (K8 is
read-only measurement — take the lock anyway if anything writes).

1. **Identity (rule 6, once)**: `ssh root@<card> 'uname -r; cat /proc/device-tree/model 2>/dev/null || true'`
   — expect `6.18.68-olpcmodern`; confirm it is the bench XO the owner named. No timed run before this.
2. **Stage tools** (from the Pi; dropbear has no scp — pipes only):
   `tools/o12-session/run-session.sh`'s staging pattern, or directly:
   `cat tools/k8-mem.sh | ssh root@<card> 'umask 022; mkdir -p /root/o12-tools; cat > /root/o12-tools/k8-mem.sh; chmod 755 /root/o12-tools; chmod 644 /root/o12-tools/k8-mem.sh'`
   and the same for `tools/o12-session/py/{session_env,win_count,k16_launch_one,ensure_list_view,xshow}.py`
   and `tools/xo-xtest.py` into `/root/o12-tools/`. Verify sizes both ends (the harness's
   `stage_file` does this automatically; on the card, `wc -c` compare).
3. **Pre-flight warm-up (D65 finding 1 — do not skip):** as the session user, one
   `ensure_list_view.py Calculate 45` pass (after `session_env.py` + `set -a; . env; set +a`).
   The first View launch after boot can time out while the AT-SPI tree settles; on the rehearsal
   VM the warm-up pass — even when IT times out — was enough for the measured launch to HIT
   immediately. `k8-mem.sh` also retries the first launch once internally (safety net); a
   `launch failed x2` line means stop and check the screen state (wizard? Frame up?) before
   re-running.
4. **The run is ONE command** (as root on the card):
   `K8_LABEL=card sh /root/o12-tools/k8-mem.sh`
   Expect: `pre` baseline, then the zygote scenarios (the starter left the zygote up; if not, the
   script starts it — idempotent), View + direct launches with hit evidence, normal (fallback)
   launches, restore. Duration on silicon: well under the VM's ~6 min (launch timeouts are bounded
   at 240 s each). A first-View-launch timeout now retries once automatically (D65 finding 1);
   a `launch failed x2` line means stop and check the screen state (wizard? Frame up?) before
   re-running.
5. **Expected outputs**: `/root/k8-mem/k8-mem-VM-…` → on the card `/root/k8-mem/k8-mem-card-<stamp>.csv`
   (23 columns, 7 scenarios) + `ev-card-<stamp>/` (run.log, meta.txt with tool shas + boot_id,
   per-launch k16/listview logs, zygchildren before/after). Sanity: every scenario has a `sys` row;
   zygote scenarios have `zygote` + `zygote-child` rows; the CSV's first column is `card`.
6. **End state**: zygote RESTORED and serving (`/tmp/sugar-zygote-1000.sock`), no activity windows
   left open (the script stops its clients), system as the session expects it.
7. **Collect**: find-based per-file pull with `ssh -n` cats (D65 finding 2: the busybox tar has
   no gzip, and a non-`-n` ssh inside a `while read` loop eats the file list after the first
   entry) — or plain `tar cf - -C /root/k8-mem .` (NO `-z`) if the card's busybox supports it.
   Verify the local file count against the guest manifest, then commit the CSV + evidence under
   `workshop/reports/`.
8. Numbers go to the architect labelled **card**; the VM matrix (this report) is the directional
   comparison only (TCG, no geode, no touchpad).

## Card runbook — K18 (after O18: owner writes the N32 card from `sdimage-k18-ed871354`)

The K18 card procedure per boot, 3 boots on the test card AND 3 on the v0.1 baseline card
(A-114's A/B; the baseline side uses the identical procedure — its boot chain was already rehearsed
via D64's 199f048b run, and edcc9629/199f048b share the v0.1 chain):

1. **Power-on + capture**: serial console capture if the XO is cabled to the bench (the Pi's serial
   broker); otherwise the owner reports the power-on time. This is the only channel that sees the
   kernel phase (the shipped kernel's serial loglevel may hide it — loglevel 6 was a VM-only knob).
2. **SSH as soon as dropbear answers** (the image starts it via S50dropbear; keys come from the
   card's own S49sshkeys + the owner-placed sshkeys.pub):
   `ssh root@<card> true` — then record `uptime` (boot-relative epoch anchor).
3. **Window watcher (D35 method, window-level)**: stage `~/d35-inject/d35-watch.py` +
   `session_env.py` to the card (`/root/o12-tools`, 644/755), then as the session user:
   `python3 session_env.py /tmp/.k18-session.env` (writes to /tmp — NOT into the root-owned tool
   dir; D65 finding 3), `set -a; . /tmp/.k18-session.env; set +a` (the env file is plain KEY=VALUE —
   allexport is required or children see no DISPLAY; D65 finding 4), `python3 d35-watch.py` (logs WNEW lines with
   uptime+epoch to its stdout/D35_WINLOG). Caveat (honest): ssh-gated, so the watcher starts a few
   seconds AFTER power-on — it catches the Home burst (which under TCG ran 10.3→14.1 s uptime; on
   silicon it is faster but still after dropbear) but misses the earliest windows. The absolute
   power-on→Home number therefore = serial/owner power-on timestamp → last-WNEW + 20 s quiescence;
   the watcher gives the burst shape and the quiescence point exactly.
4. **Home (window-level)**: WNEW count stable for 20 s after the first jarabe window
   (`main.pyc` in the line) — the D35 rule, exactly as rehearsed.
5. **F5 to Journal**: as the session user, `set -a; . /tmp/.k18-session.env; set +a`,
   `python3 /root/o12-tools/xo-xtest.py key F5`. Confirm the Journal window:
   `python3 win_count.py Journal` (count ≥ 1) and/or a new WNEW line matching journal. Note: on a
   completed-profile boot the shell AUTO-starts the Journal at session start (D41) — F5's job is to
   MAP the already-loaded window; a pre-F5 count ≥ 1 is the normal state, not a failure.
6. **Zero shell tracebacks**: `grep -c Traceback /home/olpc/.sugar/shell.log*` must be 0 (plus the
   serial capture if available). Any hit → record it verbatim in the report; that IS the A/B signal
   for D38/0012.
7. **Repeat 3×** (each boot is a fresh power cycle — no warm-state carryover between the three).
8. **End state**: the card left at Home with the Journal mapped or hidden (normal), no instrumentation
   left running (kill the watcher by explicit PID), tools may stay staged (read-only additions under
   /root, image bytes untouched).
9. **Expected outputs per boot**: marker/WNEW timeline (compare against this report's VM table for
   shape, NOT for absolutes — TCG vs silicon), F5→Journal delta (VM: map of an already-loaded
   window, D41 measured 0.38–0.51 s), traceback count 0. The A/B verdict (D38 + 0012 into v0.2 or
   not) is the architect's from the three-boot comparison against the baseline card.

## Deviations & caveats (both lanes)

* **var-618 instead of the shipped kernel**: virtio block/net added (qemu-test.fragment, D35
  precedent accepted A-110); shipped config otherwise; LOCALVERSION preserved so the rootfs module
  tree loads. Card runs use the SHIPPED kernels via OFW — untouched by any of this.
* **Intro pre-seeded (D40)** in the VM; a freshly written card shows the first-boot setup wizard
  once (owner completes it; O14's hand test covers the wizard itself). Measurement procedure
  unchanged after the first boot.
* **-snapshot cold state** every VM boot; the card keeps its state across power cycles.
* **WNEW `bundle=` fields came back empty** in the watcher log (X property read timing) — journal
  matching therefore rests on name/AT-SPI/win_count, which is what the runbooks specify.
* **vxo power-down timeout → TERM fallback** observed in both lanes (harmless; the VM stops).
* The K18 A/B's baseline side (edcc9629 card) was NOT rehearsed here — D65 names only the N32 copy;
  the procedure above is image-agnostic.

## Evidence index

* Pi (`workshop/reports/d65-evidence-2026-12-19/`): `k8-run1/` (CSV + run log — the finding-1 dataset),
  `k8-run4/` (complete final set incl. CSV + ev dir), `k18-run1/` (boot-chain timing dataset,
  3 boots), `k18-run3/` (verification GREEN, 3 boots incl. screenshots).
* smarty: `~/d65-results/` — 20261220T025417Z-k8 (run 1), 20261220T030448Z-k18 (run 1),
  20261220T031609Z-k18 (run 2), 20261220T032553Z-k18 (run 3), 20261220T033027Z-k8 (run 2),
  20261220T034403Z-k8 (run 3), 20261220T035239Z-k8 (run 4). VM working copies kept at
  `~/d65-k8/`, `~/d65-k18/` (~2 G each; reusable, deletable per vxo.sh's note).
* Harness: `tools/d65-vm-harness.sh` (new); tool fix: `tools/k8-mem.sh` view_launch retry.
* Gated inputs: var-618 `3c7a5e80…` (d62 gate), vxo.sh `29816518…` (Pi == mirror).