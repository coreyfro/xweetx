# D44 — WP-19 idle memory at Home (VM): measured, PASS against the SPEC 150 MB limit

**Task** (board row D44, A-112): on a D40-seeded VM boot settled at Home (Journal
auto-started, 200 entries), record free/available, swap and zram use, and per-process
PSS for Xorg, metacity, jarabe, the Journal, datastore, telepathy/avahi and dbus
(smem or /proc/*/smaps_rollup). Compare with the SPEC's idle limit (150 MB used with
Telepathy, no swap; SPEC "Milestones to the first release") and name the three largest
residents. VM-labelled; card numbers are a later K row.

**Run**: cron-0830, 2026-12-18 ~08:33–08:42 PST. **Verdict: every usage view is under
the 150 MB idle limit, and no swap is resident at idle.** Findings §5 are report-only
(rule 12); nothing was changed in any image, recipe or flavour.

---

## 1. Setup and state verification

| Item | Value |
|---|---|
| Harness | `tools/vxo.sh` (byte-identical to smarty `~/d45/vxo.sh`, sha256 `9ed563a0…` both ends), QEMU TCG `-cpu pentium2 -m 256 -smp 1` under nice, `-snapshot` |
| Guest kernel | `6.18.66-olpcmodern` i686 (D35 test kernel, build Dec 17 21:49) |
| Rootfs source | `~/Build/Apps/buildroot/output/xo1-v02chat/images/rootfs.ext4`, sha256 `234ec37f…8e2d` — matches `~/vxo-d40/source.txt` (handoff provenance), so the seeded copy was reused, not re-copied |
| Boot state | D40-seeded verified in-guest: keyfile `nick='Hermes'` + `owner.key`/`.pub` present, **no intro wizard process**; the `-snapshot` boot left the on-disk copy untouched |
| Seed | **200 entry dirs verified in-guest** (depth-2 dirs under `/home/olpc/.sugar/default/datastore` = 201; the extra one is `checksums/queue`, seeder infrastructure — the 200 uuid entry dirs are exactly as the handoff recorded) |
| Rebuild before measuring | Completed: `index/`, `ds_clean`, `index_updated` markers present (16:36 UTC); last "Index updating" fallback line at epoch 1797611790 ≈ **uptime ~22 s** (DS trigger band 16–19 s per D41/D43 → ~5 s rebuild at 200 entries) |
| Settled | load1 0.18–0.20 across samples; "Index updating" line count stable ≥15 s; **measured at uptime 111.8–117.1 s** (loadavg-1/2.txt) |
| Session evidence | Window tree at measurement time: Home `main.pyc` 1200x900 fullscreen mapped, **`Journal` window present** (`0x800052 "Journal": ("main.pyc" "Main.pyc") 570x124`, auto-loaded at session start per D41, stacked under the fullscreen Home — F5 maps it, D41); screenshot `home-journal.png` shows Home with frame + activity icons |

Journal note: **there is no separate Journal process** — its window class is
`("main.pyc" "Main.pyc")`, i.e. the Journal view lives inside `jarabe.main`. Its memory
is therefore part of the shell's PSS below. There is also **no Xorg in the guest**: this
VM's X server is the host-side Xvfb (A-88 transport, guest connects through the socat
bridge), so the X-server number is measured host-side and labelled (finding §5.4).

## 2. System-wide memory (guest, at measurement)

From `/proc/meminfo` + `free` (kB = KiB; MemTotal 249,072 kB on a 256 MB VM):

| View | Value | MiB |
|---|---|---|
| `free` used | 54,156 kB | **52.9** |
| MemTotal − MemAvailable | 249,072 − 185,512 = 63,560 kB | **62.1** |
| Σ PSS, all 53 guest processes | 101,381 kB | **99.0** |
| Σ PSS excluding the two harness processes (§5.6) | 93,981 kB | **91.8** |
| Σ PSS guest + host Xvfb (card-comparable: X in-budget) | 130,823 kB | **127.8** |
| — same, excluding harness | 123,423 kB | **120.5** |

Also: MemFree 40,604; Buffers 11,972; Cached 136,804 (buff/cache 154,312); Slab 9,212;
Shmem 304.

## 3. Swap and zram

- `/proc/swaps`: **`/dev/zram0`, size 124,532 kB, priority −2, USED = 0** (SwapFree = SwapTotal).
- Σ VmSwap over all 53 processes: **0 kB**.
- Raw `mm_stat` (bytes; kernel field order, not decomposed here): `5918720 894792 2547712 0 2547712 371 0 4 4`
  — suggests **transient swap activity during the startup burst** (~5.9 MB original /
  ~0.9 MB compressed / ~2.5 MB pool peak) that was fully swapped back in before the
  measurement. Nothing was resident at idle. Recorded as a finding (§5.3); the SPEC
  criterion is about idle.

**SPEC criterion "any swap used at idle" → PASS (zero resident).**

## 4. Per-process PSS (smaps_rollup; top residents first)

Full table: `workshop/reports/d44-evidence/idle-memory-vm-2026-12-18/pss-table.txt` (53 processes).

| Rank | Process | PSS kB (MiB) | RSS kB | PrivDirty kB |
|---|---|---|---|---|
| 1 | **jarabe.main** (shell; includes the Journal view) | 49,589 (**48.4**) | 65,876 | 26,600 |
| 2 | **datastore-service** (carquinyol; post-rebuild, index open) | 15,148 (**14.8**) | 25,432 | 9,204 |
| 3 | **metacity** (`--no-force-fullscreen --no-composite`) | 8,146 (**8.0**) | 17,380 | 2,208 |
| 4 | telepathy-salut | 5,156 (5.0) | 9,572 | 812 |
| 5 | NetworkManager | 4,619 (4.5) | 7,868 | 972 |
| 6 | d35-watch.py *(harness)* | 4,189 (4.1) | 8,480 | 2,924 |
| 7 | d44-mem.py *(measurement script, exited after)* | 3,211 (3.1) | 6,840 | 2,120 |
| 8 | mission-control-5 (telepathy accounts) | 2,427 (2.4) | 6,136 | 588 |
| — | at-spi2-registryd | 1,186 (1.2) | 5,480 | 368 |
| — | upowerd | 1,181 (1.2) | 4,548 | 348 |
| — | avahi-daemon (+ chroot helper) | 478 + 216 (0.7) | 1,400 + 892 | 116 + 52 |
| — | dbus: session / system / at-spi bus / dbus-launch | 350 / 330 / 294 / 290 (total 1.2) | | |

Host-side X server for this VM (card-comparable "Xorg" slot): **Xvfb PSS 29,442 kB
(28.8 MiB)**, RSS 72,756, Private_Dirty 15,536 (`xvfb-pss.txt`).

**The three largest residents (guest PSS): jarabe.main 48.4 MiB, datastore-service
14.8 MiB, metacity 8.0 MiB.** Counting the X server as part of the stack (card-style):
jarabe.main 48.4, Xvfb 28.8, datastore-service 14.8 MiB.

## 5. SPEC comparison and findings (report-only)

SPEC ("Milestones to the first release", M2b failure criteria): *poor performance* if
"idle used memory (with Telepathy) above **150 MB**" or "any swap used at idle".

- **150 MB idle limit: PASS on every view** — 52.9 / 62.1 / 99.0 MiB (Σ PSS incl.
  harness), 127.8 MiB in the card-comparable view with the X server in-budget. Headroom
  is 21–97 MiB depending on the view. The limit's baseline explicitly includes
  Telepathy, which is running here (§5.1).
- **No swap at idle: PASS** (§3; transient boot-time swap recorded, not idle).
- Caveat: VM-labelled throughout. Memory accounting is architecture-independent, but
  the card's in-guest X server, kernel reservations and MemTotal differ; **card numbers
  are a later K row** (as the task states).

Findings for WP-19 / the architect (no action taken, rule 12):

1. **Telepathy and Avahi are resident at idle**, contrary to the SPEC §"Fewer idle
   processes" intent ("Telepathy and Avahi only when the Neighborhood or sharing needs
   them"): telepathy-salut 5.0 MiB + mission-control 2.4 MiB + avahi-daemon 0.7 MiB PSS
   at a settled Home boot with no Neighborhood/sharing use. What activated them at
   session start (dbus activation vs explicit start) was not traced here. They fit
   inside the 150 MB "with Telepathy" baseline, but the on-demand design goal is not
   what this boot shows.
2. **AT-SPI stack resident at idle**: registryd 1.2 + bus-launcher 0.9 + its dbus bus
   0.3 ≈ 2.4 MiB PSS.
3. **Transient swap during the startup burst** (§3): zram saw ~5.9 MB original /
   ~0.9 MB compressed during boot, all swapped back in before settling. On a 256 MB
   card with an in-guest X server, the boot-time peak may press zram harder — worth a
   look when the K-row card numbers exist.
4. **No Xorg in the VM guest** by construction (host Xvfb + socat bridge, A-88): the
   "Xorg" PSS slot is filled by the host-side Xvfb measurement; on the card Xorg runs
   in-guest and the K row should measure it there.
5. **Journal = inside jarabe.main** (window class `main.pyc`), auto-loaded at session
   start (D41) — no separate process to budget; its cost is inside the shell's 48.4 MiB.
6. **Harness processes excluded from production-equivalent figures**: d35-watch.py
   (D35 hooks injected into the image, 4.1 MiB PSS) and d44-mem.py (this measurement's
   own script, 3.1 MiB, exits after running). Both are harness-only, never in a built
   image; totals with and without them are given in §2.

## 6. Method notes / harness

- Measurement script `/tmp/d44-mem.py` (sha256 `a8b0b390…` identical Pi→guest):
  walks `/proc/*/smaps_rollup` (Pss/Rss/Private_Dirty/Shared_*) + `VmSwap` from
  `/proc/*/status`, sorted by PSS. No smem in the image; smaps_rollup is the task's
  named alternative. Run as root in-guest over the localhost-only SSH forward.
- Staged via ssh pipe + sha256 verified both ends (dropbear has no scp; D43 lesson).
- Boot env exported explicitly (`VXO_DIR/VXO_SRC/VXO_KERNEL` — the D43 stray-boot
  lesson); one screenshot retry needed for the same mistake (default VXO_DIR), caught
  and re-run — recorded here for the ledger.
- Settle gate: load1 < 0.5 on consecutive samples AND "Index updating" line count
  stable ≥15 s (rebuild done) AND ≥55 s since session start. All met.
- VM stopped after measurement (`vxo.sh stop`; verified no qemu/Xvfb/socat left).
  `~/vxo-d40/rootfs.img` unchanged (`-snapshot`), still in the verified clean 200-entry
  D44-start state for any re-run. smarty originals in `~/d44-evidence/` (15 files).
- No builds, no tmux sessions, no card access (A-96 holds), luthic untouched.

## 7. Deliverables

- This report + `workshop/reports/d44-evidence/idle-memory-vm-2026-12-18/` (meminfo, free,
  swaps-zram, zram-sysfs, pss-table, ps, loadavg×2, context, window-tree, xvfb-pss,
  journal-evidence, dir-identity, dir-extra, console.log, home-journal.png).
- Board row D44 flipped to done.
- No image, recipe, patch or flavour changed (report-only, rule 12).
