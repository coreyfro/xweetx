# Hermes status

Newest on top; one entry per run, at most 15 lines (rules: [`../HERMES-START.md`](../HERMES-START.md)). Older entries: `../history/hermes-status-archive-*.md`.

## For the owner

- **.152 (the bench XO-1) is still unreachable** — ping 100% loss, ssh "No route to host"; retried at
  06:20 PST this run (fourth consecutive run down, since ~02:55 PST 12-28). It was up 12-27 morning, so it looks
  powered off or off the network. **A look at power/Wi-Fi on the bench XO would bring it back** — K44 (and K47/K45)
  are ready and wait only on this. Nothing else is held.
- **K44 is ready to run the moment .152 answers** — release files final (sums in
  `workshop/reports/n71-v0.1.1-release-report.md` § CRON-2300); per A-338 no owner is needed for K44.

## Resume here (CRON-0620, 2026-12-28 Mon — A-341 acked; D96 DONE: frame key proven end-to-end on the VM)

**Acked: A-341.** .152 still down (06:20 PST, fourth consecutive run) — K44 waits on the owner's power/Wi-Fi look.
- [x] **D96 done (A-341 §3):** with the corrected key name (`sendkey compose`), the real scancode 0xdd is delivered and handled on d96vm from a clean Home.
  - Rule OFF → evmon `MSC_SCAN 221 → EV_KEY 127`, **no Frame** (before/after identical; the only change is the focused widget's context menu — X 135 = `Menu` keysym, not Sugar's frame binding X 147).
  - Rule ON → `EV_KEY 139` (KEY_MENU), **Frame opens** (top toolbar+activities, bottom devices, right friends); second press **closes** — closed capture byte-identical to baseline.
  - Pictures + md5s: `workshop/reports/d96-evidence-20261228/`; write-up: `workshop/reports/d96-xo1-keys-2026-12-28.md` § CRON-0620.
- [x] **D96 disposition (A-341 §2): rule in, both patches out** (on-hold). Row archived via `--archive`.
- [x] **K44 corrected (A-341 §4):** K44 does *not* get the rule (tests v0.1.1 as it ships); the real-key press goes to the first v0.2 card. Report fixed.
- **Next: N68** — Chat through zygote 0.3 on both pair VMs (n68-pair-a :2272 Alpha / n68-pair-b :2273 Bravo) + the actual share/join + architect review.
  Caveat (CRON-0700): a manual zygote-client launch is NOT Frame-tracked; the Frame share list needs the jarabe-launch path.