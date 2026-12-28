# N68 — Chat share/join between two virtual XOs, fresh cycle (2026-12-28)

The last open clause of the N68 row: **launch Chat through zygote 0.3 on both
pair VMs and prove the actual share/join between the two XOs.** A prior run
(~05:49–06:15 PST, CRON-0620) achieved federation but died without reporting;
per A-272 this run re-ran the whole leg as a fresh cycle for definitive
evidence. Result: **GREEN — share, join, and messages both ways.**

## Setup (unchanged from CRON-0700)

- VM A `~/n68-pair-a` (smarty, :2272, nick Alpha, JID `9c3c3470@xo`)
- VM B `~/n68-pair-b` (smarty, :2273, nick Bravo, JID `7881de1a@xo`)
- Throwaway `-snapshot` copies of the N58 v02share disks; zygote 0.3
  (`0.3-a268`) daemons live on both; LAN = QEMU socket pair on 127.0.0.1:4448
  with the 224.0.0.251 (Salut/mDNS) route seeded.
- Harness: `bash ~/n68-chat-pair.sh <status|shot|vt> …` on smarty.

## What was proven, step by step

### 1. Chat launched through zygote 0.3 on A (jarabe LaunchBundle path)

- `dbus-send … org.laptop.Journal.LaunchBundle string:org.laptop.Chat` →
  `boolean true` at 15:14:13 UTC (`xlt-chat.out`: `READY 5241.466`,
  `MAPPED 5246.378` — window mapped ~4.1 s after t0=5242.24).
- Chat log: `sugar-activity3: zygote hit, child pid 2196 (client 0.2-d26)`.
- Window→pid map (`_NET_WM_PID`, `/tmp/n68/wmpid.py`): new Chat window
  aid `b5f3e5628b2365afbc39880f60d7d5bfe9f7feb2`, client 2192, zygote child
  **2196** (PPID 524 = the zygote), Frame-managed (PPID 231 = jarabe).
  This confirms the jarabe-launch path makes Chat Frame-tracked, as the row's
  caveat required.

### 2. Share via the activity toolbar Share button (A)

- Clicked the ActivityToolbarButton (80,30) → toolbar page opened.
- ShareButton (sugar-toolkit `sugar3/activity/widgets.py`, a RadioMenuButton
  inside the ActivityToolbar page) read **"Private"** (unshared).
- XTEST click on it opened the scope palette (two radio buttons at
  548,179 CHECKED / 627,179 — `atspi-a-palette-open.txt`); clicked
  "My Neighborhood" (653,205) → `activity.share()`.
- ShareButton name flipped to **"My Neighborhood"** (`atspi-a-after-share.txt`).
- Telepathy: new **MucChannel TargetID `b5f3e562…`** (= the Chat aid) on A's
  Salut connection (`evidence-fresh-a.txt`).

### 3. Join on B (zygote 0.3 launch with `-a <aid>`)

- `python3 /tmp/n68/sugar-activity3 activity.Chat -b org.laptop.Chat
  -a b5f3e5628b2365afbc39880f60d7d5bfe9f7feb2`, cwd = the Chat bundle dir
  (the zygote child re-runs the activity with the client's cwd; a wrong cwd
  makes the child print the client usage — first attempt hit that, fixed).
- Chat log: `sugar-activity3: zygote hit, child pid 2293 (client 0.2-d26)`
  (`launch-b-chat2.log`).
- B's UI showed **"OLPC user is here"** (A visible in the room) before any
  message was sent.

### 4. Federation — both sides, same room

`group-probe.py` on each VM for TargetID `b5f3e562…`
(`evidence-fresh-a.txt`, `evidence-fresh-b.txt`):

| side | InitiatorID | Members | RemotePendingMembers |
|---|---|---|---|
| A | `9c3c3470@xo` | `[1, 2]` | `[]` |
| B | `7881de1a@xo` | `[1, 2]` | `[]` |

Both XOs are members of the same federated room (each SelfHandle=1).

### 5. Messages both ways

- A typed **"hello from alpha - n68 fresh cycle"** into the Chat entry and
  pressed Return (`_entry` activate → send).
- B typed **"hello from bravo - n68 fresh cycle"** the same way.
- Final screenshots (`n68-fresh-final-a.png`, `n68-fresh-final-b.png`):
  **both bubbles present on both VMs** — the alpha message and the bravo
  message each appear in A's log and in B's log. Two-way delivery proven.

## Notes / cleanup

- B's prior-run orphan Chat (client 1091, PPID 1, child 1092, in the old
  room `3418c9cf…`) was killed before this leg to remove window ambiguity on
  B's desktop; it is throwaway test residue on a `-snapshot` VM and does not
  affect the fresh room. A's prior-run Chat (old window, aid `3418c9cf…`)
  was left running (it sits under the new window; clicks were unambiguous).
- The old window's ShareButton reads "My Neighborhood" (it was shared by the
  prior run) — the new window's reads "Private" until step 2 flips it.
- X11-fd scans are unreliable for this (connected unix-socket fds show as
  `socket:[inode]`, never a path); window→pid mapping via `_NET_WM_PID`
  (`wmpid.py`) is the reliable method.
- The ShareButton palette opens on a real button-release (`clicked` with a
  current GDK event); an AT-SPI `do_action` click does **not** open it
  (`Gtk.get_current_event()` is None in that path).

## Files

- `evidence-fresh-a.txt` / `evidence-fresh-b.txt` — per-side probe bundles.
- `xlt-chat.out` — A launch window-map timing.
- `launch-b-chat2.log` — B zygote-hit log.
- `atspi-a-palette-open.txt` — A AT-SPI dump with the share scope palette open.
- `atspi-a-after-share.txt` — A AT-SPI dump after sharing (ShareButton =
  "My Neighborhood").
- `n68-fresh-final-a.png` / `n68-fresh-final-b.png` — final chat logs, both
  messages on both VMs.