# N90 — the rest of the two.z checks: DONE (Calculate, Shutdown, three starts, sha256s)

Date: 2026-12-30 ~01:25 PST. Author: Hermes (cron). Notes: A-394, A-395 §3, A-403 §3.
Board: N90 -> done. Unlocked: N91, K59 (still needs an architect note to open), N94.

## What was left (A-395 §3) and the result

| Check | Result | Evidence |
|---|---|---|
| Home with `one.z` | done earlier (20:12 round, A-395 accepted) | `n90onesmp2-round.log` |
| `two.z` `-smp 2`: cpu online `0-1` | PASS, every boot this round | per-round checks files (below) |
| both timer lines count | PASS, every boot this round | per-round checks files (below) |
| Home | PASS (starts #1–#4 below) | round logs + frames |
| Calculate | PASS, vision-confirmed | `n90r-calc-calc1.png` (full calculator UI: keypad, expression entry, "All equations" panel, deg/rad, sci/eng, 10/2/8/16) |
| Shutdown | PASS: EC 4c=1, QEMU exited by itself | round W log + chip log |
| three starts | PASS — four done | see below |
| sha256 of both + kexec | below | `sha256-n90.txt`, FRESH rootfs |

## The wizard gate (A-403 §3 "mend the wizard gate")

The 20:45 calc round died on the Sugar wizard (frame 13447 B, static 300 s).
Two fixes were needed:

1. **Size-only gate is not enough.** First mend (v2, round at 01:04) kept the
   16000-byte threshold: it FALSE-PASSED on the kernel console — a console
   frame is 49–53 KB of white text on black (mean grayscale 12.7), over the
   threshold at 23 s. That round then correctly FAILed at the shutdown wait
   (4c=0, QEMU never exited); kept as evidence (`n90r-shutdown.log`, first run).
2. **Brightness-aware gate (v3, in place).** Measured means: console ~12.7,
   wizard ~253.7, rendered Home ~240.8, early white splash ~254.6.
   - Home = SZ >= 16000 AND mean >= 100.
   - wizard = 5000 < SZ < 16000 AND mean >= 100, stable across two samples,
     from sample 12 (~60 s) on → click through with the N88-verified
     geometry (figure 600,445 → Next 1138,858; grade 598,440 → Next 1143,857),
     max two attempts. Geometry re-verified against the wizard screenshot
     (figure ~(600,440), Next ~(1138,860)).

Result, unattended: round W saw the wizard at sample 12 (13447 B, mean 253.7),
clicked through, reached Home at sample 13 (22932 B, mean 240.8).

Harness: `~/n90-vm-test/n90round.sh` v3 on smarty (backups: `.orig-20261230`,
`.v2-bak`). Also: partition scratch moved off /tmp (tmpfs = RAM, SMARTY.md)
to `~/scratch/n90` on disk; leftover-qemu guard added before boot.

## The rounds (all on `n90-two.img`, repaired QEMU `~/xo4vm/build/qemu-system-arm`, `-smp 2`, snapshot=off, panel 1200x900)

| Round | Time (PST) | Mode | What happened |
|---|---|---|---|
| #1 (earlier) | 20:26 | (old script) | two.z, -smp 2, PASS reached Home (22916 B) — `n90two-round.log` |
| W | 01:11:22–01:13:52 | shutdown | wizard detected sample 12 → clicked through → Home sample 13 → menu Shutdown → **EC 4c=1, QEMU exited by itself** |
| C | 01:15:44–01:16:59 | calc | **Home at sample 6, NO wizard** (state persisted through W's clean shutdown — A-402 protocol confirmed on this image) → Calculate opened (vision-confirmed) → ended with QMP quit (menu-over-activity geometry unverified) |
| S | 01:18:51–01:21:26 | start | fourth start: Home 22837 B, **no wizard** (after C's hard quit — journal recovery ran, state still persisted) → clean menu shutdown, EC 4c=1, QEMU exited by itself |

Starts with two.z reaching Home: 20:26 (#1), W (#2), C (#3) = the three asked;
S is a fourth for margin and to leave the image with a clean journal.

## Two-processor evidence (the ::once hook, read back from the rootfs partition @1668 MiB)

Per boot (`n90r-<mode>-checks.txt` on smarty):

- `cpu online = 0-1`, possible `0-1`, present `0-1`, `nproc` = 2
- IRQ 211 (GIC 45, timer, CPU0) and IRQ 212 (GIC 46, timer, CPU1) both count
  between the two snapshots 5 s apart:
  - W boot: 211: 3782→4545 (+763); 212: 3881→4824 (+943)
  - C boot: 211: 2665→3370 (+705); 212: 2752→3753 (+1001)
- uname: `6.18.70-olpcmodern #1 SMP Tue Dec 29 18:42:45 PST 2026 armv7l` = two.z
- cmdline (W boot): no `nr_cpus=1` — two.z's DTB edit in force

(The 20:45 calc boot's file, read directly from the image at 01:07, showed the
same: 211: 3115→3976, 212: 2966→3680.)

## sha256 — the deliverables (on smarty `~/n90-vm-test/`)

```
one.z   f40fdcb1560089e87cb66cbc57f95a74e23c3fda6282ba3f8f23a3f1d78862e1
two.z   392f0ad6721fd606126def7c7c034d43e52d39bfd5e2a1c350cf7afefaf0e86d
two.dtb 4738fa139a8b5a379e78a54d62e4b57a6fb0771c8292aa2995da1ca9fec6403f
kexec   7775be5803997154191e9fa3e69ad9ba638bb8bbd8dc0eddc28be9e3e813c87f  (FRESH rootfs /usr/sbin/kexec, 87484 B)
```

- `one.z`/`two.z` are from the same zImage (the 18:42:45 build) and are the
  files every check above ran on — they are the pair K59 copies to the stick.
- The FRESH=1 rebuild's zImage (`63d1a31abb823cb33bd0c547358bc031d193684ef408f6bad5cc4e49bd4716ba`)
  differs from the tested zImage by **32 bytes only**: the embedded build
  timestamp ("18:42:45" → "20:37:01") and the build-id note — proven by byte
  comparison (`cmp`: first diff 0x515011, 32 bytes, same 6613326 B length).
  Functionally the same kernel; the FRESH build's value is the rootfs, which
  is the only one carrying the `kexec` tool (N91 reuses that folder).
- The parity question from the kexec-fix report stands for the architect:
  `BR2_PACKAGE_KEXEC=y` lives in `board/xo4/board.fragment`; XO-1 also gets
  kexec today, so either move it to `board/common/packages.fragment` or grow
  `scripts/check-parity.sh`'s allowlist.

## Not touched / standing

- K57 (real XO-4, tmux `k57b` on agent): healthy at 01:03 (cycling activities,
  open=yes, batt 100, load 0.2–0.6); runs to 07:00, undisturbed. The 07:00
  hands procedure (A-403 §4) is for after K57 ends.
- N93: harness still broken (rule 7) — raw debugfs injection into a
  dirty-journal ext4 is rolled back by journal replay; fix = menu-shutdown
  protocol (now proven on the N90 images) + verify the hook after writeback.
- K56/K59/K60 stay closed until an architect note names them open.
