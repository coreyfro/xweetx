# K1 run report — Q3 bounded Chat check: entry PRESENT on-screen (cron-1030 correction), alert MISSING, whole-fb stripe artifact flagged

**Run — 2026-12-14 ~20:05-20:40 PST (cron-2000).** K1 per Instruction 44 board (top ready HANDS task) =
A-58's bounded Q3 check: launch Chat with stderr captured, look for the `Gtk.Entry` and the
"Off-line / Share, or invite someone." alert anywhere in the AT-SPI tree (including off-screen extents),
report off-screen or missing, stop. Verdict per A-58's framing: **the entry is neither off-screen nor
missing — it is present, on-screen, in its designed insensitive state. The alert is missing. And cron-1030's
"no entry in AT-SPI" was a probe artifact.** New finding for the architect: the whole framebuffer carries a
1-pixel-period two-value stripe pattern (stable, predates this run, spans activities) — see §4.

Card (.152): bootid 4d5dc54e unchanged all run (owner has NOT written 43701aae; card lane works the
CURRENT card per I-44), identity per rule 8 verified (i586 + xo-kernel present + 192.168.3.152). Lock taken
`apps` "cron 2000 K1 Q3 bounded Chat check" --ttl 40 at 20:05, released as this run's last card step.
Session healthy throughout (Xorg + jarabe.main pid 248 + metacity). smarty: N2 candidate build running
(tmux `n2-v02chat`, untouched by this run).

## 1. Launch + stop (the row's launch/stop cells)

- **Launch PASS**: `su olpc -c "DISPLAY=:0 DBUS_SESSION_BUS_ADDRESS=<jarabe.main's> /usr/bin/sugar-launch
  org.laptop.Chat"` at 20:05:57 PST -> window 0xc00004 mapped, bundle org.laptop.Chat, geom (0,0 1200x900),
  pid 6197, AID c6f292eb05e02a60f25665bec7633a1211bbf38f (verified via /tmp/xactwins.py within 16 s).
  shell.log carries "Launcher was not registered for c6f292eb..." = the known-benign sugar-launch artifact
  (same pattern as every prior sugar-launch run).
- **Stop PASS**: xfocus 0xc00004 + CTRL-q (/tmp/xfocus.py + /tmp/xo-xtest.py, the proven recipe) -> process
  gone, window gone, focus back to the Journal frame. Lock released; bootid/uptime unchanged; no card write.

## 2. The AT-SPI answer (the core of Q3)

Full-desktop walk, every node inline with role/name/extents/state-set, errors printed never skipped
(tool promoted: `tools/chat-probe.py`; full output: `workshop/reports/evidence/k1-chat-atspi-tree.txt`, 202 lines).
Chat subtree (evidence lines 98-129):

- **`Gtk.Entry` equivalent: PRESENT, ON-SCREEN.** `[text] '' @(150,819 900x75)` with states
  `[showing,visible]` — notably NOT sensitive/enabled, exactly the designed state: activity.py:566 makes
  the bottom entry insensitive until the activity is shared. It sits in the expected entry-grid row:
  panel @(75,819 1050x75) with flanking 75x75 panels @(75,819) and @(1050,819). On-screen (y 819-894 <
  900); the `_fixed_resize_cb`/`_chat_height` off-screen hypothesis (A-58) is NOT what happened here.
- **Conversation area has structure**: scroll pane + viewport + two nested panels @(0,69 1200x750),
  scroll bar @(1185,69 15x750) (+ one sentinel-extent hidden scrollbar) — present but empty.
- **Toolbar**: button @(75,0 69x69), title text+icon @(144,0 400x69)/(168,26), Previous @(544,0) and
  Next @(613,0) both [showing,visible] but INSENSITIVE, panel @(682,0 374x69), Stop @(1056,0).
- **"Off-line / Share, or invite someone." alert: MISSING.** No dialog/alert node anywhere in the tree;
  role census has ZERO labels; no name/desc matching off-line/invite/share anywhere. The private-new-session
  alert (activity.py:167-176) does not exist in this tree.
- **Off-screen extents**: only pre-existing non-Chat nodes carry them (Journal/shell sentinel
  -2147483648 table headers + fillers, metacity/main.pyc app-level (-1,-1), one (-200,-200 1x1) window).
  No Chat-owned node is off-screen.

### Correction to cron-1030's F3 description

cron-1030 reported "AT-SPI exposes NO body widgets (only filler @(0,69 1200x831))". Their archived dump
(`workshop/reports/evidence/cron1030-chat-atspi-tree.txt`) **ends exactly at that filler** — the walk died
mid-subtree, right before the entry row. The entry row was below the cut. The probe-side
`impl_GetExtents: assertion 'ATK_IS_COMPONENT (user_data)' failed` CRITICALs reproduce today
(shell.log 04:07:49.962 metacity + 04:07:50.106 main.pyc, triggered by this run's probe) — same signature
as 12-13 and cron-1030. So F3's "no entry in AT-SPI" premise is withdrawn; what remains true is that the
body renders blank-ish and the expected alert is absent.

### Pitfall found (tooling)

An AT-SPI walk run as **root** sees an EMPTY registry (3 unnamed `[invalid]` apps) even with DISPLAY=:0 —
the probe must run as the session user with the session bus:
`su olpc -c "DISPLAY=:0 DBUS_SESSION_BUS_ADDRESS=<addr> python3 /tmp/chat-probe.py"`. Also: a probe file
written by root into /tmp needs chmod 644 for olpc to read it. Both cost one attempt each; recorded here
and in tools/chat-probe.py's header.

## 3. Stderr: uncapturable via the shell path on this build (finding)

The activity's fd 1/2 are pipes (52794/52795) with the WRITE end held only by the activity (pid 6197);
a full /proc scan found **no process holding the read end** — shell-launched activity stdout/stderr goes
nowhere on this build (GLib output silently dropped; Python ignores SIGPIPE). Chat's own stderr therefore
could not be captured without a direct-launch variant, which risks the documented sugar-launch
stale-resume trap (workshop/V01-NOTES.md: after killing an activity directly, `sugar-launch <bundle>` silently
does nothing until reboot) — left to the architect per rule 12. What IS captured: probe-triggered ATK
CRITICALs from metacity + jarabe themselves land in `/home/olpc/.sugar/default/logs/shell.log` (jarabe's
own stdout/stderr -> that file), quoted in §2. Note: cron-1030's TB stderr log exists and has content —
how it was captured is unexplained by the current fd state; flagged, not chased (bounded check).

## 4. NEW FINDING for the architect — whole-framebuffer 1-px stripe artifact

The framebuffer (dd /dev/fb0, geometry verified live: 16bpp, virtual 1200,900, stride 2400) carries a
**1-pixel-period alternating two-value pattern everywhere**, Chat window or not:

- Body + entry band: words alternate `0xFFFF` / `0x00FF` per pixel (= white / dark blue; entry band
  y819-894 is EXACTLY 50/50: 45000 + 45000 px, no distinct entry box visible).
- Toolbar rows too: e.g. y=30 alternates `0x2828` / `0x0028` (= (41,4,65) / (0,4,65)).
- Byte-stable: two captures minutes apart are md5-identical (0b4a9a7c...); cron-1030's two Chat captures
  were pixel-identical too (their report).
- **Predates this run and spans activities**: cron-1030's archived Chat PNGs show the same 50/50 pattern
  ((248,252,248)/(0,28,248) histogram), and their TB toolbar crop shows the underlying glyphs UNDER the
  same striping. Their "uniform blank pale-blue field" description = the stripes at viewing distance.
- Consequence: **no FB-based rendering verdict on this card is trustworthy at pixel level** (this affects
  how F3's "blank body" and the Dec-13 "dithered 16bpp mush" readings should be weighed). An X-side
  comparison (xwd) is impossible — xwd is not on the card. Whether the panel actually scans out the
  stripes (or the artifact lives in the fb memory/capture path) is the architect's diagnosis call.
- Evidence: `workshop/reports/evidence/k1-chat-fb-full.png` (decoded, RGB565 LE per tools/fbcap.sh's method),
  `k1-chat-fb-bottom-band.png` (y700-900 crop showing the entry-band region as pure stripes).

## 5. Row verdict + state at end

- Chat row (c3plus-acceptance-table): **launch/stop PASS, body: F3 OPEN with revised shape** — entry
  present in AT-SPI on-screen + insensitive (designed), alert missing, FB verdict blocked by the §4
  artifact. Q3 answered: not off-screen, not missing-from-tree; the architect takes the diagnosis (A-58).
- Card: lock free, bootid 4d5dc54e, uptime ~18.9 h, session healthy, Chat exited cleanly (empty-conversation
  stop-save written per the CTRL-q path, same baseline shape as cron-1030's b060e740), no leftover processes
  or servers. /tmp scratch additions: chat-probe.py (chmod 644), chat-k1-tree.txt, chat-k1.xwd attempt left
  nothing behind; harmless, vanish on reboot.
- Build lane untouched: N2 candidate build still running on smarty at report time (~1 h in; log
  ~/Build/Apps/build-logs/v02chat-n2-candidate-20261215.log).

## Questions for the architect

- **Q-K1-1 (§4):** the whole-fb 1-px stripe artifact — fbdev write path, LCD controller/scanout, or capture
  path? It gates every FB-based verdict on this card (and possibly explains the Dec-13 "mush"). An X-side
  image comparison needs a tool on the card (xwd absent; a ctypes XGetImage grabber is ~30 lines if wanted).
- **Q-K1-2 (§3):** activity stderr goes nowhere when launched via the shell (readless pipes). Is a
  direct-launch stderr capture worth the stale-resume risk now, or is the shell.log channel enough?