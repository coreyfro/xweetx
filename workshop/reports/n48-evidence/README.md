# N48 evidence — child-style join (A-195)

## prior-20261223-chat-leg/
Screenshots + AT-SPI tree from a PARTIAL N48 attempt run 2026-12-23 ~08:51-09:17 PST by an
interactive Hermes lane that died before committing anything (heartbeat ~/.hermes-live last
touched 12-23 17:39; lane unattended per A-18; recovered by cron-0330 on 2026-12-24).
The attempt proved the Chat leg of N48 through the child UI path; the Write leg (A-side
launch only, never shared) and the invitation leg were never done. Files were found in
smarty /tmp (never copied to the repo) — rescued here as PNG (PPM originals stay in
smarty /tmp/n48-*.ppm).

Sequence (file = smarty mtime, PST):
1. n48-t1-a-shared.png      09:01  A's Chat shared via the stock ShareButton (aid n46_n48ca2_1798044666)
2. n48-t1-b-neighborhood.png 09:02  B's Neighborhood view: A's buddy icon WITH a yellow Chat bubble under it (the shared activity), B's own icon without
3. n48-b-click1.png         09:03  B clicks A's Chat bubble
4. n48-b-click2.png         09:07  second click state (see report: palette interaction notes)
5. n48-t1-b-joinpalette.png 09:11  palette on B: "Chat / Chat Activity" row + "Join" row (play glyph)
6. n48-t1-b-chat-joined.png 09:12  B's Chat window open, presence banner "Alpha is here" — jarabe launched it
7. n48-t1-a-joined.png      09:15  A's side state
8. n48-msg-a.png            09:17  A's view: Bravo's blue bubble "n48" (message crossed B->A)
9. n48-msg-b.png            09:17  B's view: same bubble + "Alpha is here" banner
10. n48-a-tree1.txt         08:51  A's AT-SPI desktop tree (pre-share reference)

## probes-20261224/
Captured by cron-0330 on 2026-12-24 (recovery run), 39 h AFTER the join — the room is
still federated:
- members-<aid>-guest{a,b}.txt — n48-members.py (recursive Telepathy walk, Group.GetMembers
  + Channel properties) as olpc in each guest: MucChannel/2 + MucTubesChannel2,
  TargetID=n46_n48ca2_..., GetMembers=['1','2'] BOTH sides, no pending members.
- forensics-guestB-chat-jarabe-launched.txt — B's Chat (pid 19759): PPID=231 (jarabe.main
  itself), CWD=bundle dir, SUGAR_ACTIVITY_ROOT=/home/olpc/.sugar/default/org.laptop.Chat
  (the STANDARD per-bundle root, NOT the per-aid /tmp/<aid> root N46's hand-launch needed),
  stdout -> ~/.sugar/default/logs/org.laptop.Chat-1.log (shell's standard log slot).
  START tick = 9559387 = 09:11:06 PST 12-23 — inside the joinpalette(09:11)->chat-joined(09:12) window.
- forensics-guestA-activities-harness-launched.txt — A's Chat (19560) + Write (20166):
  PPID=1 (setsid harness launch via n46-launch.sh shape), per-aid /tmp roots, harness logs.
