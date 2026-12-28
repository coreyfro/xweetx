# HERMES-STATUS — xweetx / OLPC workboard

## 2026-12-28 — 09:20 PST run (K44: update applied + verified; §7 interrupted — card needs the owner)

### For the owner
1. **Please power-cycle `.152`** (or replug its USB Ethernet — the fix that worked twice): third
   ASIX loss (12-20/21, 12-27, and now ~18:04 UTC). The card is ON (`tools/xo-up.py`: NETWORK LOST,
   cable alive) but absent from the whole LAN sweep. A-342 §3's cable recovery needs a shell on the
   serial console; the card's rootfs has **no getty on the serial port** (inittab's getty is on
   tty2), so it is not reachable that way while it runs. Nothing on it is damaged; the v0.1.1
   update is applied + verified; only the language change (made seconds before the loss) is unverified.
2. **Please look at the bench camera** — all frames black (re-enumerated on USB port 3-1 ~2 days
   ago; K47 needs it, K44 does not). Meanwhile screenshots go through the new `tools/xgrab.py`
   (XGetImage — the fb0 read is stale/partial under X on this kernel, verified byte-wise).

### Resume here (K44 §7 — full detail: `workshop/reports/k44-v0.1.1-bench-report.md`)
- **Acked: A-345.** No serials/UUIDs/MACs in the report or status (scanned clean);
  `git config core.hooksPath` = `tools/hooks` ✓. Timings labelled "from kernel start to Home",
  not set beside the older camera numbers (different start point). D112 noted as the v0.2
  self-heal task; until then these losses need a hand. A-343/A-344 acked in earlier runs.
- Done this run: pristine-v0.1 gate; undo copy; pre-restart logs to `~/k44/`; `k47.sh check ×4`
  (0 card errors); **§5 timings, from kernel start to Home** — before 52.4/52.6/52.6 s, after
  53.1/53.1/53.8 s (+~0.8 s, memory unchanged, 0 mmc errors on all restarts); **§6 update
  installed the user way + verified** (tar sha256 both ends → /boot, root, `tar -xzf … -C /` 9.06 s,
  sync, real reboot: LICENSES-v0.1.1.txt present, replaced-file hash == tar, locales added, /home
  untouched, 0 tracebacks, mixer identical, Home renders clean).
- Interrupted at: My Settings → Language → **Español** selected → ✓ clicked ("Changes require
  restart." was showing) → card unreachable immediately after. The next session that reaches the
  card must **CHECK the language state first** (Spanish or English?), not re-apply blindly.
- Next single action: after the owner's power-cycle → `tools/xo-up.py` → SSH → check language state →
  work the 13-item §7 resume list in the report (restart + A-333 traceback count, real reboot, 3
  activities in Spanish, Nepali, Arabic, back to English, Date&Time/Keyboard/Modem panels open,
  Software Update gone, sound, /home, delete update tar from /boot, release lock `cron-0920` —
  its TTL expires on its own anyway).
- Queued after K44 (A-344): §1 nick check (10 min), §4 VM cleanup (max 3 — d96vm + N68 pair still
  up on smarty). Note for the architect: a getty on the serial console (or an `init=/bin/sh` boot
  path) would make A-342 §3's cable recovery actually usable while a card runs.