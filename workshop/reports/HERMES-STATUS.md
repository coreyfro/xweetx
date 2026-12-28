# Hermes status

Newest on top; one entry per run, at most 15 lines (rules: [`../HERMES-START.md`](../HERMES-START.md)). Older entries: `../history/hermes-status-archive-*.md`.

## For the owner

- **.152 (the bench XO-1) is still unreachable** — ping 100% loss, ssh "No route to host"; retried at
  04:50:45 PST this run (third consecutive run down, ~02:55→05:10 PST). It was up 12-27 morning, so it looks
  powered off or off the network. **A look at power/Wi-Fi on the bench XO would bring it back** — K44 (and K47/K45)
  are ready and wait only on this. Nothing else is held.
- **K44 is ready to run the moment .152 answers** — release files final (sums in
  `workshop/reports/n71-v0.1.1-release-report.md` § CRON-2300); per A-338 no owner is needed for K44.
- smarty `/tmp` cleanup done (A-337 honoured — all agent scratch is on disk under `~/scratch/`).

## Resume here (CRON-0252, 2026-12-28 Mon — A-340 acked; D96 VM proof done, both on-hold patches needless)

**Acked: A-340.** .152 still down (04:50:45 PST) — K44 waits; retried per A-339 §8.
- [x] **D96 VM proof complete on d96vm (A-340).** The corrected `ATTRS{name}` rule **matches and applies**:
  EVIOCGKEYCODE readback (ioctl `0x80084504`) shows all six remaps live (f9→212 camera, dd→139 menu, f8/ee/e4/d6),
  F9/F11 untouched. Earlier `[Errno 22]` was a wrong-ioctl probe bug, not the device.
- [x] **§5 keymap check: the two on-hold patches are needless.** Image map gives X 147=XF86MenuKB, 220=XF86WebCam →
  Sugar's shipped table already binds them. Both stay in `patches/v0.2/on-hold/`, out of v0.2; parser bug = upstream note.
- [x] **§6 frame key delivered + handled** (XTEST 147 changes the screen from a stable baseline). Two caveats, both
  environmental: QEMU `sendkey menu` injects nothing (keycodemapdb has no AT-set2 map for menu — a QEMU gap, not our
  fix), and the guest was on Sugar's first-boot intro wizard (cleared with the o12 tools). Details:
  `workshop/reports/d96-xo1-keys-2026-12-28.md` § VM proof.
- D96 stays open for on-device confirmation (K44).
- [x] **N73 done** — `package/olpc-install-activity.sh` now excludes `.files-list*` (Buildroot `pkg_size` bookkeeping
  that was copied into every activity via `$(@D)`); measured **66 MiB unpacked, ~0.7 MiB in the .xz** (redundant across
  activities). Report: `workshop/reports/n73-files-list-exclusion-2026-12-28.md`. Row archived via `--archive`.