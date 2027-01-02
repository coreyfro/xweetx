# Hermes status — archived entries (moved 2027-01-02)

Moved out of `workshop/reports/HERMES-STATUS.md` when it passed the 30 KB limit (HERMES-START). Newest entries remain in the status file; the `## Resume here` block is never archived.

## 2027-01-01 — 10:15 PST — cron (09:20 run): K87 DONE — earlyoom watchdog, two runs rc=0, all three Good met. A-461 acked; N115 unblocked (§6).

- **Built** earlyoom 1.7 with N112's XO-1 toolchain on smarty: static i386 ELF, sha256 `b0664cc9…`; `check-elf.sh` PASS (0 SSE, 0 half-float, 0 3DNow).
- **Ran** zygote22 + zygote23 on .152 under lock (owner-check rc=0), `--apps 60`, earlyoom started before each run; each run's log saved.
- **Deviation:** the one series.py call split into two so each run's earlyoom log is saved before the next truncates it (A-460: "save the log after each run"); `--before` byte-identical.
- **Results (both runs):** first cull at 12 open (criterion 12+; K85 was 9/9/11/4 — "closes by luck"); 0 visits over 30 s; only >10 s visit was TB first draw; 0 screen silence over 1 s (K79: 93/92 s).
- 0 kernel OOM kills, 0 watch.py rescues; earlyoom closed TurtleArt ×2 + Write per run; jarabe/Xorg/zygote never touched (adj 0/−500/0 vs activities 300); zram hit 98%, session usable.
- **Cleanup:** busybox `pkill -x` missed earlyoom (matches argv[0], not comm) — killed the pid under lock; both files off the card; lock released; .152 quiet.
- **N115:** rules + compiler proven; QEMU scenario was blocked on every bench kernel (XO-1 kernels lack `CONFIG_BLK_DEV_INITRD`) → asked; A-461 §6 resolved it (script starts from a disk now).
- **Reports:** `reports/k87-earlyoom-2027-01-01.md` + `reports/k87-evidence/` (17 files + SHA256SUMS); `reports/n115-xo-buttons-2027-01-01.md`.