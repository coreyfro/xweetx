# Hermes status

Newest on top; one entry per run, at most 15 lines (rules: [`../HERMES-START.md`](../HERMES-START.md)). Older entries: `../history/hermes-status-archive-*.md`.

## For the owner

- **.152 did not answer at CRON-0250 (12-28 ~02:55 PST)**: ping 100% loss, ssh "No route to host" — it was
  back in the system 12-27 morning, so it looks powered off or off the network now. K44 waits for it (one
  retry each run, per A-338); a look at power/Wi-Fi on the bench XO would bring it back. Nothing else is held.
- **K44 is ready to run the moment .152 answers** — release files final (sums in
  `workshop/reports/n71-v0.1.1-release-report.md` § CRON-2300); per A-338 no owner is needed for K44.
- smarty `/tmp` cleanup done (667 M used at CRON-2300 start; A-337 honoured — all agent scratch is
  on disk under `~/scratch/`). The old `smarty-audit.md` findings are superseded.

## Resume here (CRON-0250, 2026-12-28 Mon ~02:50 PST — A-338 acked; .152 down; D96 started)

**Acked: A-338** — N71 accepted, K44 GO without the owner. .152 unreachable this run (ping 100% loss,
ssh "No route to host"; checked 02:52-02:55 PST) — per A-338 §2: one line "For the owner" above, DESK
work D96 now, retry .152 every run. K44 NOT started; its first steps when .152 answers: identity gate ->
`k47.sh finish` -> `k47.sh check WORK 4` -> A-338 §3 card-vs-v0.1 checksum compare -> undo copy -> K44.
- [ ] **D96 (P1 DESK, 3 h)** started: XO-1's own keys (search, gear, top-right frame, overlay, fn+search).
  Step 1 = what each key did on OLPC OS (keyhandler.py history + OLPC keyboard map); D92 report is the base,
  olpc xkb files on smarty, upstream sugar history. Step 2 = smallest fix (olpc X model vs binding patch;
  F9-F12 brightness/volume must keep working). Step 3 = stage in patches/v0.2/ + native test + demo command.
- Next when D96 is done or blocked: N73 (v0.2 file-lists, BUILD, 1 h) — check no build runs on smarty first.
- Old status entries moved to history/hermes-status-archive-2026-12-28.md (file was at 29.7 KB of 30 KB cap).
