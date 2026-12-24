# cron1300-framecheck — N59(c) RESOLVED: the invitation was in the Frame all along

Run of 2026-12-24 ~13:30–13:45 PST (cron job c38d63fa6241), executing
**A-248 step 1–2** (Frame-first) against the LIVE N46/N48 VM pair — which,
contra A-249's premise, had **not** died in the power cut: smarty kept power
(up 4d23h) and every qemu guest survived (~2d7h uptime at probe time). The
pending `do10` from cron-0700's clean test was therefore still open, and no
restart or fresh invitation was needed (A-249 §4's restart path was explicitly
NOT taken — it would have destroyed exactly this evidence; A-248 said open the
Frame first, and that is what happened).

Access as always: `ssh smarty 'ssh -p 2246|2247 root@127.0.0.1'`, session env
via `/root/d67-tools/session_env.py`, UI driven as `olpc` with
`/root/xo-xtest.py` (move → settle 0.8 s → click), tree dumps with
`/root/d36-tree.py`, screenshots via `~/n46-vmharness.sh <A|B> shot <name>`
(qemu monitor screendump, safe pattern). Guest clocks are UTC.

## Timeline (all 2026-12-24)

| UTC | PST | Event | File |
|---|---|---|---|
| 21:31 | 13:31 | Both guests up 2d6h53m; jarabe processes present | — |
| 21:32 | 13:32 | READ-ONLY probe on B: **do10 still open**, PossibleHandlers=[Client.Sugar], Channel=MucChannel/5 | `scripts/n59c-phase0-B.sh` |
| 21:34:32 | 13:34:32 | **F6 pressed on B** → Frame view; AT-SPI tree 271 nodes | `tree-b-frame.txt`, `n59c-b-frame2.png` |
| — | — | **The invite is THERE**: rightmost top-tray icon = red/orange Calculate glyph (Alpha's colour), ~455,28 px; AT-SPI node `button 429,0,53,54` — a lone button among the tray's 7 radio buttons (the InviteButton, per A-248's reading of `activitiestray.py`). It had been sitting there ~6 h since cron-0700's click (07:34:39 PST). | `n59c-b-frame2.png` |
| 21:38:43 | 13:38:43 | Click on (455,27) → **dialog appears**: frame `429,54,162,142`, labels "Calculate" / "Calculate Activity", rows **Join** (panel `431,122,158,31`) and **Decline** | `tree-b-afterclick.txt`, `n59c-b-afterclick.png` |
| 21:39:17.933 | 13:39:17.933 | Click Join at (510,137) (epoch `1798148357.933`) | — |
| 21:39:24 | 13:39:24 | **Calculate launched on B**: pid 8846 `python3 /usr/bin/sugar-activity3 calculate.Calculate -s -b org.laptop.Calculate -a 27fd05714b0c391c32506ffd10d643de2494f838 -i` — the aid is the one from cron-0700's pending channel | `B-postjoin.txt` |
| 21:40–21:44 | 13:40–13:44 | Bus verification both guests: `MucChannel/5 GetMembers=['1','2']`, SelfHandle=1, **pending lists empty**, Requested=0 (B) / 1 (A); `MucTubesChannel5` same members; **`DispatchOperations` count 0 — do10 consumed by the Join**; tubes channels up both ways | `B-postjoin.txt`, `A-members-postjoin.txt`, `B-allchannels-postjoin.txt` |

## Screenshots

- `n59c-b-frame2.png` — B's Frame view after F6. Top tray, rightmost icon
  (x≈455): **red Calculate glyph = Alpha's pending invitation** (vision-verified).
  Also visible: the leftover Write window ("cron0630B"), green/red presence
  figures on the right edge.
- `n59c-b-afterclick.png` — the Join/Decline dialog under the cursor.
- `n59c-b-afterjoin.png` — Calculate window on B: keypad (0–9, +, −, ×, ÷,
  parentheses, Clear, =), "All equations" side panel with one highlighted row,
  dialog gone, tray icon highlighted as the active activity.
- `n59c-a-afterjoin.png` — A's screen at the same moment (baseline context).

## What this settles

1. **N59 CLOSED — the invitation mechanism works end-to-end on the VM pair.**
   Send (A, cron-0700) → dispatch op do10 on B → Client.Sugar matches →
   InviteButton persists in the Frame's activities tray (~6 h here) → click →
   Join/Decline dialog → Join → activity launches with the invited aid → room
   joined with members on both sides. Nothing was broken on the receiving
   side; cron-0700's "presentation MISS" was a lookup-location error (HOME
   view checked, Frame never opened). The N48 evidence README carries the
   corrected wording per A-248.
2. **A-248 confirmed in every detail**: 5 s corner notification → persistent
   tray button; no dialog until the button is clicked; the gap between the
   07:34:39.8 click and the 07:35:01 screenshot was simply that nobody had
   opened B's Frame.
3. **A-249 §4's premise was wrong** (VMs alive, invitation pending intact) —
   recorded in the status; the fresh-copy restart was correctly not performed.
4. The dispatch operation lifecycle is now fully observed: created by A's
   Send, open while unaccepted, **consumed when B joins** (count 0 after).

## Left as-is

- VM pair left running (now with B in the Calculate room; the Write/Chat
  windows from earlier runs are untouched underneath). Reset instructions
  remain in `../README.md` if the architect wants a clean pair again.
- A's UI state was not driven (no clicks on A this run); only read-only bus
  probes and one screenshot.
