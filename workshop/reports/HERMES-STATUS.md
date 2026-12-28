# Hermes status

Newest on top; one entry per run, at most 15 lines (rules: [`../HERMES-START.md`](../HERMES-START.md)). Older entries: `../history/hermes-status-archive-*.md`.

## For the owner

- **.152 did not answer at CRON-0250 (12-28 ~02:55 PST)**: ping 100% loss, ssh "No route to host" — it was
  back in the system 12-27 morning, so it looks powered off or off the network now. Still down at 04:08:03 PST this run (two
  retries, times from `date`); every run retries at the start (A-339 §8). K44 waits for it; a look at power/Wi-Fi on the bench XO would bring it
  back. Nothing else is held.
- **K44 is ready to run the moment .152 answers** — release files final (sums in
  `workshop/reports/n71-v0.1.1-release-report.md` § CRON-2300); per A-338 no owner is needed for K44.
- smarty `/tmp` cleanup done (667 M used at CRON-2300 start; A-337 honoured — all agent scratch is
  on disk under `~/scratch/`). The old `smarty-audit.md` findings are superseded.

## Resume here (CRON-0251, 2026-12-28 Mon — A-339 acked; D96 reworked: udev rule staged, patches on hold)

**Acked: A-339.** .152 down (ssh "No route to host" 03:52:05 + 04:08:03 PST) — K44 waits; retried per A-339 §8.
- [x] **D96 reworked per A-339 (stays open)**: the keys die in the kernel — atkbd's set-2 table has no entry for
  search/fn+search/overlay/gear (0xf9/0xf8/0xee/0xe4/0xd6 → UNKNOWN → dropped, no EV_KEY); frame (0xdd) →
  KEY_COMPOSE 127 → X 135, not X 147. Verified from the 6.18.70 source + our 12-06 serial log (6.18.60-olpcmodern).
  Fix = one udev rule, staged: patches/v0.2/files/90-olpc-xo1-own-keys.rules — eudev 3.2.14 keyboard builtin
  confirmed in the built udevadm/udevd (all five names present); EVIOCSKEYCODE reaches atkbd (it exports its
  table). The GDK VoidSymbol parser bug is real but secondary — kept as an upstream note.
- [x] **The two D96 patches moved to patches/v0.2/on-hold/** (sugar3/0015 + toolkit 0001): N60 reads patches/v0.2/
  as a second patch folder and buildroot applies every <pkg>/*.patch there; on-hold/ is not a package → skipped.
  README + D96 report + D92 table corrected (A-339 §7).
- Next: D96 §5 VM keymap check (xprop/xmodmap on a VM with our image — do X 147/220 carry XF86MenuKB/XF86WebCam?)
  → decides the patches' fate; then N73 (v0.2 file-lists, BUILD, 1 h). K44 the moment .152 answers.
