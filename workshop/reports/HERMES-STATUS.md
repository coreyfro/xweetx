# Hermes status

Newest on top; one entry per run, at most 15 lines (rules: [`../HERMES-START.md`](../HERMES-START.md)). Older entries: `../history/hermes-status-archive-*.md`.

## For the owner

- Nothing pending. (.152 is back — thanks for the USB replug ~08:40 PST; K44 is under way.)

## Resume here (2026-12-28 Mon ~09:20 PST run — D99 boot-ro proven; K44 gate + undo done; .152 logs saved)

**Acked: A-342, A-343, A-344.** Repo: D99 commit b5532bb pushed on top of 42dfe27 (A-344).
- [~] **D99 boot-ro — done, committed** (docs/READONLY-ROOT.md + workshop/reports/d99-ro-evidence-20261228/): the image's /etc/inittab line 18 remounts
  / rw at t≈0.9 s — the one blocker; comment it out (throwaway copy) and the whole session runs on a genuinely ro root: Write+journal save+clean shutdown,
  rootfs.img sha256 identical before/after = zero root writes. Non-fatal failures: seedrng, S49sshkeys authorized_keys (yet prints "2 key(s) installed"),
  NM lease; xo-log//var/log silently unwriteable. A-344 §3 confirms the method; §2 decisions recorded in the doc.
- [x] **.152 back (A-343): pre-restart logs saved** → Pi ~/k44/ (README.md there): serial (serial number removed), uptime 22:41 (boot Dec 27 18:18:54 UTC), dmesg+xo-log
  sha256-verified. ASIX USB-Ethernet died 00:45 UTC Dec 28 (-110 timeout, earlier than the 02:55 PST estimate); replug 08:34 PST → link up 100M/Full.
- [~] **K44 under way (A-338): §3 gate PASSED — card is pristine v0.1** (all 519 replaced files match c3031f8f, diff empty; 2420 added correctly absent);
  §4 undo ~/k44/before.tar.gz (518 files) + added.txt; /boot rw, 105 MB free; no K47 residue (finish = no-op).
- **Next: K44 continuation** — k47.sh check WORK 4 (4 restarts), §5 before-update timings (3 restarts, English), §6 update-as-user, §7 after-checks
  (Spanish+restart+3 activities, Nepali, Arabic, panels, Software Update gone, sound, tracebacks, pictures); leave English. Then A-344 §1 nick check,
  §4 VM cleanup (max 3; d99vm-ro stopped with disks kept as evidence; d96vm+n68 pair still up on smarty).
