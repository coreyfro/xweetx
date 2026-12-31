# N99 — XO-4 kernel with the MMP3 audio-switch fix (0016): build + virtual-XO-4 check

2026-12-30, cron shift (22:00 PST start). Task: workshop/TASKS.md row N99 (A-422 §3:
patch `0016-clk-mmp-leave-two-bits-of-the-MMP3-audio-switch-alone`, kernel only, N98's
folder copied, VM round as N95, plus `one.z`/`two.z`). Acked: A-422.

**Verdict: gates met.** The kernel builds from `c18d28d4` with all 15 patches (0016
included), boots on the virtual XO-4, Home comes up, the round ends in a clean shutdown,
and the only clock/audio dmesg difference against the base round is the timestamp drift
plus one function-size trace in the very function 0016 edits. `one.z`/`two.z` staged.
**Not run on the real XO-4** (A-422 §4: the machine is the owner's first on 12-31; K69
per §5 after the owner's original-system run). Sound stays UNPROVEN: the VM has no sound
chip, so this round proves build + boot + probe parity, not audio — and the register
effect (0x164 reading 0x700 instead of 0x712) is only checkable on the real machine.

## 1. What was built

- Build folder: `~/Build/Apps/buildroot/output/xo4-v02-n99` on smarty — a `cp -a` copy of
  N98's folder (`xo4-v02-n98`, 25 GB; `CP_EXIT=0`). N98's folder and image stay as they
  are (A-422 §3). The source image sha256 `a4bf4b5f…` (sdimage-v02both-dd20290) was
  verified before use by the prepare step.
- Source tree: `~/Build/Apps/xweetx` (smarty's Apps-lane clone) fast-forwarded
  `fc53ff62..c18d28d4` (origin/main) before the build — the tree that carries 0016.
  The only kernel-path change in that range is `patches/linux-xo4/0016-…` (+32 lines;
  `git diff --stat fc53ff62..c18d28d4 -- patches/ board/` shows nothing else).
- Build: `make O=…/xo4-v02-n99 linux-dirclean && make O=…/xo4-v02-n99 linux`, tmux
  `n99build`, under `systemd-run --user --scope -p MemoryMax=4G -p MemorySwapMax=0
  nice -n 19` (SMARTY.md shared-mode rules; 15–16 GB available at start, gate ≥ 10 GB;
  `/home` 198 GB free before the 25 GB copy). `DIRCLEAN_EXIT=0`, `BUILD_EXIT=0`
  (`~/scratch/n99/build.log`).
- Patches: **all 15 applied cleanly** — `grep -c "^Applying " build.log` = 15 (the dir
  holds 0001, 0003–0016; there is no 0002). 0016 moves the `{MMP2_CLK_AUDIO,
  "audio_clk","audio_mix_clk",…}` gate entry out of `mmp2_apmu_gate_clks` into
  `mmp3_apmu_gate_clks` with mask `0x0,0x0` — so our MMP3 audio switch (register 0x164)
  is left at the original's 0x700 instead of our 0x712. Zero rejections in the log.
- Kernel: `Linux xo 6.18.70-olpcmodern #1 SMP Wed Dec 30 22:12:09 PST 2026 armv7l`
  (the test round's uname line — the build's own banner).
- `images/zImage.mmp3-olpc-xo-4`: 6,613,502 B (bare zImage 6,597,008 + board DTB
  16,494), sha256 `77d2cc0369700915fcf74bee79710ce07ef6696d6ee429ca878683a06c57b788`.
  The OFW header's end field does not cover the appended DTB after a bare `make linux`,
  so the repo's own `scripts/zimage-dtb-fix.py` was run (idempotent; `--check` passes
  after: "OK, firmware loads all 6613502 bytes"). Same established procedure as N95/N98.

## 2. Staged, kept ready (NOT deployed anywhere)

`~/n99-kernel/` on smarty, N91/N95's `one.z`/`two.z` pattern. `n99-stage.py` (sed-copy of
N98's; `tools/xo4-vm/wbcheck.py` copied in from the repo for the round's wizard gate)
verifies every step: DTB totalsize vs length, bare-zImage header self-consistency, DTB
append position, and the bootargs readback of each written DTB. Sums (`sha256sums.txt`
in the folder):

| file | bytes | sha256 |
|---|---|---|
| zImage.n99 (bare) | 6,597,008 | `9e82523e4a21cc9d2f0a5d1154f553d680b6187618fea0dc261c9a0b4e465f54` |
| board.dtb | 16,494 | `2d6fbb7af1c16bb0778c12e758eb9d07c9528768ac0f775d942da2ade5e4479a` |
| one.dtb | 16,514 | `e6a85a036638d7670ebe178fec2232ce9309404102a26d79e2278dddc7d5ea24` |
| two.dtb | 16,506 | `652b27ff0712a7c6e1fe42fe87dd9d843bd9209345feb018b0c1142ba20f62d3` |
| one.z | 6,613,522 | `eae5a74924732a2e88338b91916c6c1b9d96308d52a728e41aeeeedc5a4d7ca7` |
| two.z | 6,613,514 | `7411b8eed7d4dec6acf88813343cd559450e5ae9427cae77a5b4afe88c206030` |

K69 (A-422 §5) will put the N98 kernel on the machine as `zimage.n98` (it is today's
`/boot/boot/zimage.xo4`, `a728b09c…`) and this kernel as the new `zimage.xo4`.

## 3. Virtual-XO-4 round (as N95/N98)

`n99-prepare.sh` built both images from the source image (sha `a4bf4b5f…` verified),
injected `/root/n99checks.sh` + inittab via debugfs, and swapped the test image's FAT
kernel for `images/zImage.mmp3-olpc-xo-4` (first prep run caught a missing `$2` — the
kernel path argument; re-run with it, `RC=0`). `n99-round.sh` ran both rounds in tmux
`n99vm`:

- **base** (`n99base`, source kernel): home frame 23,293 bytes (rendered ≥ 16,000),
  `PASS qemu exited on its own` (clean shutdown). Kernel banner `Tue Dec 29 15:48:29
  PST 2026` (the source image's kernel).
- **test** (`n99test`, N99): home frame 23,758 bytes, `PASS qemu exited on its own`.
  uname `Wed Dec 30 22:12:09 PST 2026` — the N99 build, confirmed on the machine.
- Wizard brightness gate (`wbcheck.py`, from the repo): broke at 253.9 (expected ≈253).
- dmesg parity, clock/audio lines only (30 base / 31 test): every line present in both
  apart from timestamp drift, except one expected trace — `mmp_register_div_clks from
  __mmp2_clk_of_clk_init_declare+0x47c/0x65c` (base) vs `+0x47c/0x658` (test): the
  function 0016 edits compiles 4 bytes smaller, i.e. the patch is in the binary. The
  `maxcpus=1` (base) vs `nr_cpus=1` (test) cmdline difference is the same round artifact
  the N98 round showed (checked: `n98base`/`n98test` carry the same pair).
- oops scan: `Call trace` count 1 (base) / 2 (test) — identical to the N98 round
  (1/2); the test's extra line is the boot-time `[0.000000]` WARN (`Tainted: [W]=WARN`,
  `arm_dt_init_cpu_maps` family — the same boot-time warning K57's status notes on the
  real machine). No new oops, no panic, no external aborts.
- `aplay` attempt: rc=1, terminated by the round (expected in the VM — "an oops is the
  failure"; none). rt5631 ASoC −121/−22 errors present — the VM has no real codec;
  same as the N95/N98 rounds.

## 4. What this proves, and what it does not

- Proves: 0016 applies cleanly on top of the 15-patch series; the kernel builds, boots
  to Home on the virtual XO-4, shuts down cleanly, and carries the patch in the binary
  (function-size trace) with no new dmesg signature vs the base round.
- Does not prove: any audio behaviour (no sound chip in the VM) and not the register
  effect itself. On the real XO-4 the check is K69 (A-422 §5): N98's kernel as
  `zimage.n98`, N99's as `zimage.xo4`, one reboot, `hear.py` + `sound-look.py` twice,
  files `k69-*`; if the owner is absent by 11:00, K69 runs without waiting. The register
  to read is 0x164 (the MMP3 audio/power switch): expected 0x700 (original) instead of
  our 0x712 — the K68 reading that started this thread.
- Not deployed anywhere tonight (A-422 §4). The XO-4 keeps running N98 (`zimage.xo4` =
  `a728b09c…`, bootid `1cd26484…` unchanged); the owner's original-system run happens
  first on 12-31.

## 5. Where things live

- smarty: build folder `~/Build/Apps/buildroot/output/xo4-v02-n99` (25 GB); scripts and
  logs `~/scratch/n99/` (`build.log`, `prep-base.log`, `prep-test.log`, `round-base.log`,
  `round-test.log`, VM artifacts in `n99base/`, `n99test/` — screenshots, dmesg.txt,
  checks.txt, serial log); staged kernels `~/n99-kernel/` (+ `board.dts` copy).
- The XO-4 stick: `/boot/original-sound.py` present since 06:03 PST (A-422 §2, sha
  `0bdd4d98…`, 5,548 B — copied under the K57 lock, owner-check passed); the owner's
  original-system output will return as `/boot/original-sound.txt` (§5).
- No restart of any machine tonight beyond the .152 K67 run (separate task). No HOLD.