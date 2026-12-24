# N48 evidence — cron-0500 (2026-12-24): chat message A→B + invitation leg

Run of the 05:00 cron on the N46/N48 VM pair (smarty; A=:2246/Alpha, B=:2247/Bravo).
Full narrative with timestamps in **ATTEMPT-LOG.txt**. This directory holds the raw
captures.

## The headline frame

**`b-alttab2.png`** — B's Chat window showing the complete thread in ONE screenshot:

| bubble | text | direction | when |
|---|---|---|---|
| gray | "Alpha is here" | presence | — |
| blue | "Bravo n48" | **B→A** | 12-23 (the message A-244 accepted) |
| red | "Alpha cron-0500" | **A→B** | 12-24 05:23 PST (this run) |

A-244's constraint 1 ("send one A to B as well") is satisfied: sent from A's UI
(`msg-a.png`, xtest log), delivered through the live MUC (room members `['1','2']`
both sides before and after — `logs-members-postmsg.txt`), and **rendered in B's
window** (`b-alttab2.png`).

## Invitation leg — negative result, documented

`a-bclick2.png` shows Bravo's buddy menu on A with the item **"Invite to Chat
Activity"**; it was clicked at 05:40 PST (AT-SPI geometry + xtest timestamp in
ATTEMPT-LOG.txt). Nothing arrived at any layer on B: no screen prompt
(`b-invite.png`, `b-home.png`), no AT-SPI dialog/alert node, no chat-log line,
and — decisively — **no new/pending Telepathy channel** in a full unfiltered
channel walk of B's connection (`logs-channels.txt`). Sender side showed no
error either. Code pointers (compiled jarabe strings): the buddy-menu invite
rides a deprecated `Activity.Invite` D-Bus path; the modern `BaseInvite` model
exists but is not imported by buddymenu. Candidate explanations (unresolved):
silent failure of the deprecated path, or by-design no-op because Bravo is
already a member of the target room. A clean test needs an activity neither XO
is in (see ATTEMPT-LOG "NOT ATTEMPTED").

## File guide

- `base-A.png` / `base-B.png` — state at run start (A: neighborhood; B: Write up, Chat buried)
- `chat-a1.png` — A's Chat resumed on the live aid: "Bravo is here", entry focused
- `msg-a.png` — **A-side send proof**: red "Alpha cron-0500" bubble
- `alttab-b.png`, `chatrow-b.png`, `dclick-b.png`, `chevron-b.png`, `resume-b.png` —
  the five failed B-window-raise attempts (kept as honest record; see log)
- `b-home.png` — B after Escape+F3 (clean home view; no invite UI anywhere)
- `b-alttab2.png` — **the winning frame** (both directions, above)
- `a-f1.png` — A's Neighborhood view (two person glyphs)
- `a-ownclick.png` — Alpha's own-icon menu (proves click mechanism + identity: orange=Alpha)
- `a-bclick2.png` — **Bravo's buddy menu with "Invite to Chat Activity"** (key invitation-leg capture)
- `a-invited.png` / `b-invite.png` — after the invite click: nothing on either side
- `logs-chat-tails.txt` — A's resumed-Chat stdout + B's Chat log tails
- `logs-channels.txt` — full Telepathy channel walks, both guests (no invite channel; tubes for both rooms present)
- `logs-members-postmsg.txt` — post-send members probe, both rooms, both sides
- `n48-*.sh`, `n48-allchannels3.py` — the harness scripts used this run (reusable)

Caveats (same spirit as A-243/A-244): every PNG here was captured once per state
by QEMU monitor screendump at distinct timestamps; none are duplicates of each
other. The sent text is exactly "cron-0500" (first attempt's longer string was
truncated by shell argument splitting through nested ssh — see log). Still
"proven between two virtual XOs" until real hardware does it.