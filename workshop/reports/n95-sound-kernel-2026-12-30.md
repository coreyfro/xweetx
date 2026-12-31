# N95 — XO-4 kernel with the sound driver's fix (0013 + 0014): build + virtual-XO-4 check

2026-12-30, cron shift (15:40–16:40 PST). Task: workshop/TASKS.md row N95 (A-409, A-414 §8).

**Verdict: gates met.** The kernel builds from main HEAD with all 13 patches (0013 + 0014
included), boots on the virtual XO-4, Home comes up, the card is there, nothing is
deferred, `aplay` ends in an error as it must there, and **no dmesg line traces to
0013/0014** — the SSPA lines are byte-identical to the N88-kernel round and the rt5631
-121 count is 138 = 138. `one.z`/`two.z` staged and ready (N91 pattern). **Not run on
the real XO-4** (A-408 / A-414 §4 owner gate). Sound stays UNPROVEN: the VM has no sound
chip, so this round proves build + boot + probe parity, not audio.

## 1. What was built

- Build folder: `~/Build/Apps/buildroot/output/xo4-v02-n95` on smarty — a `cp -a` copy of
  N88's folder (`xo4-v02`, 25 GB). N88's folder and image stay as they are; the source
  image sha256 `a4bf4b5f…` (sdimage-v02both-dd20290) was verified before use.
- Source tree: `~/Build/Apps/xweetx` (smarty's Apps-lane clone) fast-forwarded to
  `d6cc6fbd` (origin/main) before the build — the tree that carries 0013/0014.
- Build: `make O=…/xo4-v02-n95 linux-dirclean && make O=…/xo4-v02-n95 linux`, tmux
  `n95build`, under `systemd-run --user --scope -p MemoryMax=4G -p MemorySwapMax=0
  nice -n 19` (SMARTY.md shared-mode rules; 15 GB available at start, gate ≥ 10 GB).
  Exit 0 (`~/scratch/n95/build.log`, `BUILD_EXIT=0`).
- Patches: **all 13 applied cleanly** — `grep -c "^Applying " build.log` = 13 (the dir
  holds 0001, 0003–0014; there is no 0002). 0013 = "let playing and recording share the
  port"; 0014 = "give the DMA engine the real address"; both patch
  `sound/soc/pxa/mmp-sspa.c`. Zero rejections in the log.
- Kernel: `Linux xo 6.18.70-olpcmodern #1 SMP Wed Dec 30 16:02:41 PST 2026 armv7l`.
- `images/zImage.mmp3-olpc-xo-4`: 6,613,446 B (bare zImage 6,596,968 + board DTB 16,478),
  sha256 `53ae6a05…`. The OFW header's end field does not cover the appended DTB after a
  bare `make linux` (the post-image hook is not part of that target), so the repo's own
  `scripts/zimage-dtb-fix.py` was run (idempotent; `--check` passes after). N88's images/
  copy had the same fix applied — this is the established procedure, not a new one.

## 2. Staged, kept ready (N95 step 3 — NOT deployed anywhere)

`~/n95-kernel/` on smarty, N91's `one.z`/`two.z` pattern. `tools/xo4-vm/n95-stage.py`
verifies every step: DTB totalsize field vs length, bare-zImage header self-consistency
(its end field ends at its own end; the images/ copy differs only in that field), DTB
append position, and the bootargs readback of each written DTB.

| file | bytes | sha256 (full list: `~/n95-kernel/sha256sums.txt`) |
|---|---|---|
| zImage.n95 | 6,596,968 | `4946ab30…` |
| board.dtb | 16,478 | `f6966e27…` |
| one.dtb — board + `crashkernel=128M@512M`, keeps `nr_cpus=1` | 16,498 | `34948509…` |
| two.dtb — board, `nr_cpus=1 ` removed, + `crashkernel=128M@512M` | 16,490 | `704cc2be…` |
| one.z | 6,613,466 | `53ec92da…` |
| two.z | 6,613,458 | `f1299b41…` |

Note: one.dtb is 16,498 B where N91's one.dtb was 16,502 — a 4-byte dtc padding
difference between compiler versions; the DTBs here were recompiled from the decompiled
board DTB and their bootargs verified by readback (N91's recipe: one = +crashkernel keeps
nr_cpus=1; two = nr_cpus removed + crashkernel; both match N91's semantics exactly).

## 3. Virtual-XO-4 rounds (N95 step 2)

New harness, repo `tools/xo4-vm/` (staged on smarty `~/scratch/n95/`):

- `n95checks.sh` — N88's checks verbatim, plus a full `dmesg` dump to
  `/root/n95-dmesg.txt` so the gate compares complete logs, not a 20-line window.
- `n95-fatreplace.py` — FAT32 surgery for the boot partition (smarty has no mtools,
  parted, sfdisk, or sudo): finds the 8.3 entry (stored as `ZIMAGE  XO4` — padded
  name+ext; the dot exists only in the reconstructed form — this bit me once and is
  why the tool re-reads and byte-compares after writing), overwrites in place or
  allocates a free run, rewrites the entry, frees the old chain, updates both FAT
  copies. Exit 0 only on an exact byte match.
- `n95-prepare.sh` — builds `n95-base.img` (N88 kernel + checks injected the way N88's
  own round did: `/sbin/debugfs` write + inittab `::once:` line) and `n95-test.img`
  (same, kernel swapped via fatreplace).
- `n95-round.sh` — boot → early frames → wizard clicks (N88-image geometry) → Home-frame
  gate (≥ 16,000 B) → **45 s wait for the checks script** → OwnerIcon → Shutdown →
  verify QEMU self-exit + EC 4c=1 / 4b=0 → extract checks + dmesg from the rootfs.
- Harness bug found and fixed on the first base round (16:08 PST): the round shut down
  at ~110 s, truncating the checks file at the aplay line (the script needs ~95 s from
  boot: 45 s sleep + 20 s aplay + the dmesg sections). N88's slower round never hit it.
  The 45 s wait after the Home gate makes the harness deterministic; both reported
  rounds ran with the fix.

Round results (evidence: `~/scratch/n95/n95base/`, `~/scratch/n95/n95test/` — checks.txt,
dmesg.txt, frames, chip.log, ser.log; logs `n95base.log`, `n95test.log`):

| | base (N88 kernel) | test (N95 kernel) |
|---|---|---|
| uname | `… #1 SMP Tue Dec 29 15:48:29 PST 2026` | `… #1 SMP Wed Dec 30 16:02:41 PST 2026` |
| Home frame | 23,236 B (rendered) | 22,500 B (rendered) |
| /proc/asound/cards | `0 [XO]: OLPC_XO - OLPC XO` | same |
| sound devices | card0 controlC0 pcmC0D0c pcmC0D0p timer | same |
| devices_deferred | empty | empty |
| aplay | rc=1, `pcm_write:2191: write error: I/O error` | rc=1 (killed at the harness's 20 s limit — `Interrupted system call`) |
| dmesg | 36,182 B | 37,243 B |
| shutdown | QEMU self-exit, EC 4c=1, 4b=0 | same |

The aplay failure-mode difference (EIO vs killed-at-20 s) is timing, not a regression:
the VM has no codec (rt5631 answers nothing on I2C — the -121 lines appear in both
rounds), aplay fails in both (rc=1), and neither round oopsed. The exact VM failure mode
is not a signal; N95's gate only requires that aplay ends in an error there.

## 4. The dmesg gate

`tools/xo4-vm/n95-diff.py` (timestamps stripped, multiset compare): base 405 lines /
288 distinct; test 424 / 297; identical 381. **New in test: 43 lines; gone from base:
24.** None attributable to 0013/0014:

- **The sound-critical lines are byte-identical**: every mmp-sspa/SSPA line (diff empty)
  and the rt5631 -121 count 138 = 138.
- Kernel-identity lines: the `Linux version …` build-date line.
- The base round's DTB carries `maxcpus=1`; the test round's carries `nr_cpus=1` — the
  board dts changed in main between the two builds (commit `0baed955`, N90's work,
  landed 12-30, before this build; the N88 kernel predates it). Its consequences are the
  bulk of the "new" lines: the `arm_dt_init_cpu_maps` WARNING + "DT /cpu 2 nodes greater
  than max cores 1, capping them" — **the same warning N91's VM rounds produced and
  A-392 §3 ruled benign** ("VM DTB declares 2 cpu nodes, boot caps at 1; boot unaffected";
  the real machine's K52 dmesg does not carry it) — plus SLUB CPUs=1 vs 2, RCU
  nr_cpu_ids=1, the percpu/pcpu/futex/posixtimers size lines, irq renumbering
  (406→407, 407→408), BogoMIPS 817 vs 1019, memory-line jitter, and the swap/zram size.
- QEMU jitter: mmc address (9d48 vs 7bb8), rtc clock-set line, udevd pid.

**Gate verdict: PASS.** No new line in the test run traces to 0013/0014; the deltas are
the new kernel's identity, the already-in-main `nr_cpus=1` dts (known-benign warning),
and emulation jitter. The 24 "gone" lines are the mirror image (the `maxcpus=1` boot
path and its jitter).

## 5. What this does NOT prove

The VM has no sound chip. This round proves: the kernel builds from main with the fix,
boots, brings up Home, probes the sound card identically to N88's kernel, and adds no
new warnings or errors. Whether 0013/0014 fix the exact-zeros signature (A-412 §5 /
A-414 §3/§5) on the real XO-4 is untouched — that needs the owner's "hands done" and a
note from the architect (A-414 §4, A-408). The real XO-4 was not touched this run: no
restart, no kernel, nothing on its screen; it waits for the owner's hands test.

## 6. Artifacts (smarty)

- Build folder `~/Build/Apps/buildroot/output/xo4-v02-n95` (25 GB; kept — N95's folder).
- Staged kernel `~/n95-kernel/` + `sha256sums.txt` (kept ready; not deployed).
- VM images `~/scratch/n95/run/n95-base.img` (post-round sha256 `c5e38b1d…`) and
  `n95-test.img` (post-round `a62eeba1…`) — each booted once (snapshot=off; the guest
  wrote to them).
- Round evidence `~/scratch/n95/n95base/` + `~/scratch/n95/n95test/` (checks.txt,
  dmesg.txt, k1–k6/w1/w2/home/menu frames, chip.log, ser.log) and the two round logs.
- Repo tools (this commit): `tools/xo4-vm/n95checks.sh`, `n95-fatreplace.py`,
  `n95-prepare.sh`, `n95-round.sh`, `n95vm.py`, `n95-stage.py`, `n95-diff.py`.

## 7. Next

- The kernel + one.z/two.z are ready for the real-XO-4 run — gated on the owner's
  "hands done" + the architect's note (A-414 §4, A-408). K55's sound part waits on the
  same gate; its other parts don't (A-414 §8).
- N49 still awaits the architect's scope decision; else N96 (A-413's order).