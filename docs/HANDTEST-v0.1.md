# v0.1 hand test (XO-1, about 15 minutes)

For whatever the scripted card session (`tools/o12-session/`) could not prove by run 11 (A-95). You do these at the
XO-1 with the touchpad and keyboard; each line is PASS or FAIL, and a FAIL gets one sentence on what you saw.
Sugar's own keys: **F1** Neighborhood, **F3** Home, **F6** Frame (the Journal is the first icon in its top row).
**First:** if Sugar's first-boot setup (name and colour) is on screen, finish it. Sugar's keys don't work until it's done.

## Results for the v0.1 release (frozen 2026-12-24, image `c3031f8f`)

The release decision rested on the agent's hardware runs plus the owner's check on a card freshly written from the
release file:

| Check | Result | Where |
|---|---|---|
| 7a Sound at boot | **PASS**, by ear on the release card (owner, 2026-12-24), and by microphone: an XO-1 records its own speaker at the original OLPC levels | owner; `workshop/reports/k37-acoustic-loopback-2026-12-24.md`, `n57-sound-respin-2026-12-24.md` |
| 8a Shutdown from the Home menu | **PASS**, powered off on the release card (owner, 2026-12-24) | owner |
| The release file itself | **PASS**: a freshly written card boots as the release image (kernel, sound script, first-boot state) | `workshop/reports/k38-firstboot-facts-2026-12-24.md` |
| 6 Launches incl. TurtleBlocks, 16-bit display | **PASS** on the image before the sound fix, which changes one file | `workshop/reports/k36-release-image-xo1-118-2026-12-23.md` |
| 9–10 The 7.4 kernel | **PASS** on two XO-1s (boots to Home, lid, brightness, clean return) | `workshop/reports/k28-linux-7.4-card-2026-12-21.md` |

The other lines were not re-run in full on the release card. The last full run (2026-12-20, an earlier image) failed
lines 2 and 4; both fixes are proven at component level since (the key dialog chain, D75; the double-click guard, D74
in a virtual XO at 256 MB). Every claim and its evidence: `workshop/reports/r1-evidence-v0.1.md`. If you run this
list on your own XO, PASS or FAIL per line is welcome in an issue.

| # | Check | Steps | PASS when |
|---|---|---|---|
| 1 | Terminal works (K14a, fix 0002) | F3 → switch Home to the list view (the list icon right of the search box; Terminal isn't on the ring) → start Terminal → type `echo hello` + Enter → Stop (top right) → F6, open the Journal → resume the Terminal entry | `hello` prints; Stop closes it; it resumes from the Journal |
| 2 | Key dialog closes by itself (K14b, fix 0007) | F1 → click a secured Wi-Fi network this XO has never joined (a neighbour's network is ideal; your home AP only if this XO has never joined it) → when the password dialog opens, **touch nothing** and time it | the dialog closes on its own after about 2 minutes (110 s), and Sugar is still usable |
| 3 | …then joining works (K14b) | click the same network again → type its password → OK | it connects (the network icon fills in) |
| 4 | Double resume (K14c, fix 0008) | F6 → Journal → double-click an activity entry, and double-click it again straight away while it is still starting | exactly one window opens; no error |
| 5 | Read opens a PDF (K15) | copy any small PDF onto a USB stick → plug it in → open it from the Journal's USB view | Read opens and shows the first page |
| 6 | Launch times (K16) | F3 → for each of Calculate, Chat, Maze, Memorize, Paint, Read, Terminal, TurtleBlocks, Write: one click, count seconds (Read and Terminal aren't on the ring by default: start them from the list view) until its window shows, then Stop | each opens on the first click; write down the nine times |
| 7 | Brightness (owner request) | press the brightness keys (the sun icons on the top row) down and up, a few steps each way; then F6 → the Frame's display/brightness icon (bottom right) → move the slider | the screen dims and brightens in steps both ways, and the slider follows |
| 7a | Sound on at boot (N53 + N57 fixes) | straight after a fresh boot, BEFORE touching any volume key: open Terminal, type `espeak-ng -w /tmp/h.wav "hello" && aplay /tmp/h.wav` then Enter (plain `espeak-ng "hello"` is silent by design: the CLI has no audio backend in this image, A-238) | you hear "hello" at a normal level (on the n56 card this FAILED — K37 measured the codec coming up with PCM off; on this card `/etc/init.d/S40xo-mixer` sets the stock mixer values at boot, so sound is there before you touch anything) |
| 7b | Volume (owner, 2026-12-23: never tested) | open Terminal and type `espeak-ng -w /tmp/v.wav "testing the volume"` then Enter, then `while true; do aplay -q /tmp/v.wav; done` then Enter, so the XO keeps talking (Speak is not in v0.1); while it talks, press the volume-down key (speaker icon, right of the sun keys) several times, then volume-up several times; then F6 → the Frame's speaker icon (bottom right) → move its slider; Ctrl+C in Terminal stops the talking | the voice gets quieter and louder in steps both ways, down to silent, and the slider follows the keys |
| 7c | Battery icon (OLPC-QOL #12) | F6 → the Frame's battery icon (bottom right); hover it; plug and unplug the charger once | it shows a charge level, and switches between charging and not charging within a few seconds |
| 7d | Screenshot (OLPC-QOL #20) | on the Home screen press Alt+1 → F6 … open the Journal (F6 → Journal icon, or the Journal key) | a new "Screenshot" entry is at the top of the Journal and opens to show the picture |
| 8 | Passive mode (owner request) | brightness all the way down; look at the screen under a lamp or daylight | the backlight goes off and the screen is still readable by reflected light (mono is fine); one key press up brings the backlight back |
| 8a | Shutdown from the Home menu (N50 fix) | click the owner icon in the middle of the ring → click **Shutdown** in the palette that opens; then repeat once more with an unsaved Write document open (A-213) | every window closes, the screen goes dark, and the XO powers off completely (power LED off); with an unsaved Write document open: Shutdown asks first, then powers off. VM proof of the software chain: `workshop/reports/n50-session-shutdown-2026-12-22.md` §9 (shutdown scripts run to completion; the VM kernel halts because the test kernel has no ACPI — the physical power cut is what this card line verifies) |
| 8b | Restart from the Home menu (N50 fix) | owner icon → **Restart** | the XO reboots by itself and comes back to Home (no login step). VM-proven end-to-end (§9: same guest process, fresh boot, Home returns) |

Typing your Wi-Fi password into your own XO is fine: no agent sees it. Write the results in a reply or a photo
of a paper list; the architect records them in `workshop/reports/` and the v0.1 decision (R1) uses them.

## The second kernel (7.4.0) — lines 9–10, after line 8 passes (required: 7.x is first-class in v0.1, A-127)

The v0.1 card (release file `xweetx-v0.1-xo1-sd.img.xz`, image `c3031f8f…`) carries two
first-class kernels: **6.18.70** (what lines 1–8 test) and **7.4.0** (the O-key kernel). These two
lines exercise the second one on real hardware; everything above stays on 6.18 — do lines 1–8
first, in a normal boot.

| # | Check | Steps | PASS when |
|---|---|---|---|
| 9 | Boot the 7.4.0 kernel (O key) | power the XO off → hold the **O (game) key** while powering on → let it boot → log in → Terminal → `uname -r` | the system boots to Sugar; `uname -r` prints `7.4.0-olpcmodern-k74`; nothing reboots it out (a first-class boot is never trial-rebooted); if it does not boot, note what you saw and carry on with 6.18 — the default path is untouched |
| 10 | Return to the default (6.18) | in that 7.4.0 session's Terminal: `xo-kernel use 618` → reboot (or power-cycle) → log in → Terminal → `uname -r` | `uname -r` prints `6.18.70-olpcmodern` again, and the whole first-boot setup / Journal state is still there |

Notes: `xo-kernel status` (Terminal) shows which kernel is active vs alternate at any time. The
7.x kernel ships with the same activity set; its hardware proof already exists — K28 (owner at the
bench, .152 + the .93 USB-stick run: boots to Home, lid and brightness legs, clean returns;
ACCEPTED by A-213) — and lines 9–10 confirm it on the release card itself.

**Recheck list for this card (A-174/D79):** lines **2, 4** — both failed the 2026-12-20 O14 run
(`workshop/reports/o14-handtest-2026-12-20.md`; the Key Dialog self-close chain was proven at component
level by D75, the double-click guard by D74 in the VM at 256 MB) — and **9, 10**, which now carry
the new 7.4.0 tags. The rest of the lines run once, as written.
