# Hermes status

Newest on top; one entry per run, at most 15 lines (rules: [`../HERMES-START.md`](../HERMES-START.md)). Older entries: `../history/hermes-status-archive-*.md`.

## For the owner

- **.152 did not answer at CRON-0250 (12-28 ~02:55 PST)**: ping 100% loss, ssh "No route to host" — it was
  back in the system 12-27 morning, so it looks powered off or off the network now. Still down at end of run
  (~04:05 PST, one retry per A-338). K44 waits for it; a look at power/Wi-Fi on the bench XO would bring it
  back. Nothing else is held.
- **K44 is ready to run the moment .152 answers** — release files final (sums in
  `workshop/reports/n71-v0.1.1-release-report.md` § CRON-2300); per A-338 no owner is needed for K44.
- smarty `/tmp` cleanup done (667 M used at CRON-2300 start; A-337 honoured — all agent scratch is
  on disk under `~/scratch/`). The old `smarty-audit.md` findings are superseded.

## Resume here (CRON-0250, 2026-12-28 Mon — A-338 acked; D96 staged+tested; .152 down)

**Acked: A-338.** .152 unreachable all run (ping 100% loss, ssh "No route to host"; retried ~04:05 PST) — K44 waits.
- [x] **D96 done (staged + native test; on-device check pending .152)**: XO-1 search+frame keys restored by
  keycode (0x93→147, 0xDC→220). Root cause: recent GDK returns VoidSymbol (not 0) for unknown names, so the
  toolkit's 0x## parser branch was dead (#11721) — one-line eggaccelerators.c fix + two table entries; no xkb
  model selected (OLPC OS never did). F9-F12 verified intact; gear/overlay/fn+search stay unbound, as upstream.
  Patches: patches/v0.2/sugar3/0015 + patches/v0.2/sugar-toolkit-gtk3/0001. Test: tools/qol/test-d96-xo1-keys.py
  — 23/23 on smarty. Report: workshop/reports/d96-xo1-keys-2026-12-28.md.
- Next: N73 (v0.2 file-lists, BUILD, 1 h) — check no build runs on smarty first; else K44 the moment .152 answers.
