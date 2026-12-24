# D39 — cold-cache first-boot measurement (VM)

Run: cron-0131, 2026-12-18 ~01:31 → ~01:50 PST. Task: A-110 / D39 row
(D35 follow-up). All numbers are **VM numbers** (qemu TCG pentium2, 256 MB,
`-snapshot`, host NVMe); never card numbers (D35 §7 labelling rule).

## Verdict

**There is no measurable first-boot cold-cache penalty on the first jarabe
window.** Two cold boots: first jarabe window (`main.pyc`) at **14.74 s /
14.40 s** (mean 14.57 s) vs the D35 warm baseline **14.58 / 14.64 / 14.53 s**
(mean 14.58 s, spread ±0.06 s). Delta ≈ **0.0 s** — the cold runs land inside
and straddle the warm band. D35 §10's open item closes: boot 1's "sugar still
without a painted window 70 s in" was **entirely the dead-watcher bug** (§8
bug 3), not a slow cold boot. Nothing is gained by "warming" a first boot on
this image family.

Why the penalty is ~zero, consistent with what the tree already ships:
`.pyc` ships precompiled (Buildroot python3 default — A-110 correction 2, the
lever is spent), the ext4 image starts clean (no journal replay of note), the
host is NVMe (cold reads are cheap even after explicit eviction), and the
guest's 256 MB absorbs the working set into buff/cache within the first
seconds. Kernel→init is identical cold vs warm (0.698/0.695 vs 0.69 s) —
the early phases are TCG-CPU-bound, not disk-bound.

## Method

One variable intended (host page-cache state); everything else held at the
D35/D38 proven shape:

- **Driver:** `~/d39/d39-run.sh` on smarty (in-repo copy
  `workshop/reports/d39-evidence/harness/d39-run.sh`), derived from the D38 bridge-mode
  driver: fresh sparse copy of `output/xo1-v02chat/images/rootfs.ext4`
  (N26 `edcc9629` source), `-snapshot`, D35 instrumentation (d35-mark,
  instrumented rcS, INIT-START), the D35 test kernel (`6.18.66-olpcmodern`,
  module-dir match re-verified in-guest on both boots), Xvfb :17 + socat
  fork-direct relay — both legs health-checked before boot (D38 ledger).
- **The fixed watcher:** `d38-watch.py` (retry form; D35's `d35-watch.py`
  exits on the first XOpenDisplay failure — the bug that killed boot 1).
  Watcher error logs empty on both boots; self-calibrated map_state offset 68
  (guest) as expected.
- **Stock S40xorg:** the `sleep 3` is KEPT (drift guard asserts its presence
  and fails the run if gone), so rcS has the same shape as the warm baseline
  and the comparison isolates the cache variable. No D38 edit applied.
- **Cold condition:** after `cp` + `sync`, `evict.py` issues
  `POSIX_FADV_DONTNEED` on the boot image copy and the test kernel — the
  strongest cold state available without root/reboot (D35's warm boots rode a
  host cache warmed by `cp` itself and prior reads). Best-effort caveat in §5.
- **Session shim:** `d38-vxo-session` (D35 route-wait + display-reachability
  probe) — see §5 for the labelled harness delta it introduces.
- **Row said one boot; two were run** (cold-2 added as a confirmation sample
  — a single cold number against a three-boot warm baseline invites the
  single-sample objection; ~3 min each).
- No intro-wizard walk: the metric (first jarabe window, ~14.5 s) lands
  before the wizard would matter, and walking adds ~30 s of harness time with
  no information for this row.

## Results (guest clock = /proc/uptime, kernel t0 = 0)

| Phase | warm b3 | warm b4 | warm b5 | **cold-1** | **cold-2** |
|---|---|---|---|---|---|
| kernel → init (dmesg) | 0.69 | — | — | 0.698 | 0.695 |
| RC-BEGIN | 0.88 | 0.88 | 0.92 | 0.88 | 0.92 |
| … S10udevd | 1.28 | 1.29 | 1.27 | 1.29 | 1.29 |
| … S40xorg (sleep 3 kept) | 3.03 | 3.02 | 3.02 | 3.02 | 3.02 |
| RC-DONE (rcS total 5.45 warm) | 6.33 | 6.30 | 6.34 | 6.47 | 6.43 |
| WATCH-BEGIN (X socket) | 7.13 | — | — | 7.28 | 7.24 |
| SESSION-EXEC (d38 shim — §5) | 7.40 | 7.40 | 7.43 | 7.86 | 7.80 |
| first root-child window | 13.98 | 13.84 | 13.61 | 14.01 | 13.67 |
| metacity | ~14 | ~14 | ~14 | 14.24 | 13.94 |
| **jarabe first window (`main.pyc`)** | **14.58** | **14.64** | **14.53** | **14.74** | **14.40** |
| ssh reachable (HOST t0 +) | 11.32 | 11.29 | 11.30 | 12.46 | 12.35 |

- Cold mean **14.57 s** vs warm mean **14.58 s** → Δ ≈ 0.0 s; cold spread
  (14.40–14.74) straddles the warm band (14.53–14.64).
- rcS row-by-row: every script within ±0.09 s of warm boot 3 (largest:
  S45NetworkManager +0.09); rcS total 5.59/5.51 vs 5.45 (+0.14/+0.06) —
  noise-level, no script shows a cold-read signature.
- Guest state at collection (both boots): MemTotal 249 MB, MemAvailable
  ~203.5 MB, zram 124.5 MB configured / **0 used** — same profile as D35.
- Kernel/module match: `uname -r` == `/lib/modules/` entry on both boots.

## Evidence

- In-repo: `workshop/reports/d39-evidence/cold-1/`, `cold-2/` (console.log,
  driver.log, guest-d35-times.log, guest-d35-windows.log + .err, dmesg,
  meminfo, session log, S40xorg snapshot, host anchors, kernel-match check)
  + `harness/` (d39-run.sh, evict.py). Live copies: smarty
  `~/d39-results/cold-{1,2}-20261218T09*Z/`, harness at `~/d39/`.
- Warm baseline: `workshop/reports/d35-boot-to-home-vm-2026-12-17.md` §3/§4 +
  `workshop/reports/d35-evidence/boot-{3,4,5}/`.

## Findings & caveats

1. **The finding:** first-boot cold-cache penalty on the first window is
   indistinguishable from zero at this scale (≤ ~0.2 s, inside/near run noise).
   D35 §10's open item is closed; boot 1's silence was the watcher bug alone.
2. **Eviction is best-effort:** `POSIX_FADV_DONTNEED` gives no failure signal
   (issued + logged per boot, after `sync`). If it silently no-opped, the two
   runs read as additional warm boots — which still answers the open item
   ("no first-boot penalty"), only the cold label would weaken. The host-side
   t0→ssh anchor being ~+1.1 s slower on BOTH cold boots (12.46/12.35 vs
   11.29–11.32) is weak corroboration of a colder read path — but that anchor
   sits in the qemu-launch→kernel phase (VM-only host overhead, D35 §6.3), so
   it is recorded as an observation, not evidence.
3. **SESSION-EXEC moved +0.4 s for a harness reason, not cache:** D39 uses
   `d38-vxo-session` (route-wait + display-reachability probe; a python3
   start under TCG) where D35's shim exec'd right after the route-wait. The
   absolute first-window metric is unaffected; the exec→window interval is
   correspondingly shorter and is NOT quoted as a win.
4. **VM scope limit:** "cold" here is host page-cache state; every `-snapshot`
   VM boot is already a first boot of its copy (wizard included). A TRUE card
   cold boot — first power-on after write, firmware/bootloader chain + real SD
   latency — is outside VM scope (D35 §7) and belongs to O16/the owner's
   hand test; C7(a)'s 75.2 s card total stays the labelled context point.
5. D38's staged-not-enabled status is untouched by this run (stock S40xorg
   booted; v0.1 stays frozen at `edcc9629`; nothing reaches any built flavour
   before R1 — A-110).

## Open items / next

- None from this run. The D35 §10 list now stands at: S40xorg `sleep 3`
  removal → **done (D38, staged)**; cold-cache first-frame → **done (this
  run)**; zygote-on-v02chat → withdrawn by A-110; card-phase comparison data
  → unchanged (would complete D35 §7 if C7(a) phase numbers exist anywhere).
- Board order per A-110 after D39: **D37** (v0.3 Tier 2 recipes) — next DESK
  pick unless the owner's N27 deletion lands first (then: verify seven dirs →
  N27 done → N28).