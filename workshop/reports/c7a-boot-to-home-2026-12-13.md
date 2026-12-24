# C7(a): boot-to-home on camera — 75.2 s (reboot trigger → home view), v0.2 fold card

Run: cron-1900 (2026-12-13 ~19:40 PST), desk-side analysis of the film cron-1700 captured.
Card: XO @ .152, fold build `a951e26f` (v02), kernel 6.18.66-olpcmodern.
No card lock needed (film + refs are on the Pi; syslog read is read-only).

## The number

**Reboot trigger → home view on screen: 75.2 s** (01:11:01 → 01:12:16.2 UTC).

Phase breakdown (same cycle):

| Phase | Duration | Anchors |
|---|---|---|
| trigger → kernel start | 31 s | shutdown tail ~2 s + 29 s down/firmware log gap |
| kernel start → Xorg up | ~9 s | kernel [11.0] MSR-write line stamped 01:11:41 |
| kernel start → session start | ~13 s | `xweetx-session: starting … sugar as olpc` 01:11:45 |
| kernel start → home arrival | ~44 s | 01:11:32 → 01:12:16.2 |
| session start → home arrival | ~31 s | shell init + first draw |

## Method and evidence

1. **Film**: `~/Build/Apps/artifacts/cam/v02-bootcycle-20261214T011054Z.avi` — 240 s @ 5 fps,
   started 01:10:54 UTC (filename), captured by cron-1700 at 17:10-17:14 PST. A-38's ≤300 s
   requirement met.
2. **Arrival frame**: `tools/cam_timeline.py FILM refs/20261214-home-arrival-t82s.png
   --threshold 3.0 --settle 5` → arrival frame 411, **t = 82.2 s film-relative**, MAD 0.6;
   previous frame MAD 76.65 (dark→home, ~128x separation); post-arrival same-state MAD
   0.58-1.11 (tool's calibrated noise floor). Confirms cron-1700's `home-arrival-t82s` label.
3. **Trigger anchor (syslog)**: `/var/lib/xo-log/messages` on the card (persists across
   reboots): 01:11:01 dropbear child connection from the Pi + `starting pid 7712 …
   /etc/init.d/rcK` (shutdown); 01:11:02-03 services SIGTERM, `syslogd exiting` 01:11:03;
   29 s gap; 01:11:32 `syslogd started` + klogd flush of kernel `[0.000000]` lines.
4. **Clock alignment**: card clock (UTC) vs Pi clock (PST) agreed to the second at run time
   (03:22:10 +0000 vs 19:22:09 -0800 — same instant); chronyd runs on the card. Film-start
   wall time (filename, UTC) + film-relative arrival → arrival wall time 01:12:16.2 UTC;
   trigger wall time from syslog. Both ends anchored, no free parameters.
5. **Phase refs** (cron-1700, relabeled 17:22 PST post-reframe, `refs/20261214-*`):
   session-running-t2s (vision-checked this run: live block-programming window — the owner's
   pre-reboot session, TurtleArt-style palette + canvas; per A-38 the running session is just
   the session), dark-handoff-t8s (01:11:02 = service kill ✓), dark-boot-t60s (X up but
   nothing drawn yet — visually dark, distinct cause from the old burst's backlight-off dark),
   home-arrival-t82s, home-settled-t100s (01:12:34, stable).

Stage timeline (wall UTC | film t | event | source):

```
01:10:54 |  0.0 s | film starts; Sugar session running        | filename; ref t2s
01:11:01 |  ~7  s | reboot trigger (ssh + rcK)                | syslog dropbear/rcK
01:11:02 |  8   s | services down, screen dark            | syslog SIGTERMs; ref t8s
01:11:03→32| 9-38 s | down + firmware (no logs)               | syslog gap
~01:11:32 | ~38  s | kernel 6.18.66 starts                | klogd [0.000000] flush
01:11:41 | ~47  s | Xorg running (kernel +11 s)          | syslog MSR line
01:11:45 | ~51  s | xweetx session start (sugar/olpc)    | syslog session line
01:11:54 |  60  s | screen still dark (X up, undrawn)    | ref t60s
01:12:14 | ~80  s | Sugar NM secret agent registered     | syslog "agent registered"
01:12:16.2| 82.2 s | HOME VIEW ON SCREEN                  | cam_timeline MAD 0.6
01:12:34 | 100  s | home settled                         | ref t100s
```

## Bonus findings (feed other items)

- **D3 / C7(c) context**: `agent-manager: agent[…org.sugarlabs.sugar/1000]: agent registered`
  at 01:12:14 — Sugar's NetworkManager secret agent DOES register on this v02 card at session
  start. cron-1700's 0-GetSecrets capture therefore means the Wi-Fi join never reached the
  secret stage (UI-level stall, palette click never fired), not a missing agent. The C7(c)
  retry should focus on driving the Neighborhood UI deliberately (A-26 press/release ~100 ms).
- **B6 context**: jarabe activated `org.freedesktop.Telepathy.AccountManager` at 01:12:13 —
  the MC/AccountManager/salut side of the collaboration stack is live on v02 at session start;
  gabble (the XMPP connection manager) is the missing piece B6 adds. Consistent with the 18:05
  scoping matrix.

## Artifacts

Film + refs stay in `~/Build/Apps/artifacts/cam/` (privacy rule: never in the repo).
Syslog window quoted above lives on the card at `/var/lib/xo-log/messages` (Dec 14 01:09-01:14 UTC).