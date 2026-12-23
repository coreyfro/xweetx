# v0.1 hand test (XO-1, about 15 minutes)

For whatever the scripted card session (`tools/o12-session/`) could not prove by run 11 (A-95). You do these at the
XO-1 with the touchpad and keyboard; each line is PASS or FAIL, and a FAIL gets one sentence on what you saw.
Sugar's own keys: **F1** Neighborhood, **F3** Home, **F6** Frame (the Journal is the first icon in its top row).
**First:** if Sugar's first-boot setup (name and colour) is on screen, finish it. Sugar's keys don't work until it's done.

| # | Check | Steps | PASS when |
|---|---|---|---|
| 1 | Terminal works (K14a, fix 0002) | F3 → switch Home to the list view (the list icon right of the search box; Terminal isn't on the ring) → start Terminal → type `echo hello` + Enter → Stop (top right) → F6, open the Journal → resume the Terminal entry | `hello` prints; Stop closes it; it resumes from the Journal |
| 2 | Key dialog closes by itself (K14b, fix 0007) | F1 → click a secured Wi-Fi network this XO has never joined (a neighbour's network is ideal; your home AP only if this XO has never joined it) → when the password dialog opens, **touch nothing** and time it | the dialog closes on its own after about 2 minutes (110 s), and Sugar is still usable |
| 3 | …then joining works (K14b) | click the same network again → type its password → OK | it connects (the network icon fills in) |
| 4 | Double resume (K14c, fix 0008) | F6 → Journal → double-click an activity entry, and double-click it again straight away while it is still starting | exactly one window opens; no error |
| 5 | Read opens a PDF (K15) | copy any small PDF onto a USB stick → plug it in → open it from the Journal's USB view | Read opens and shows the first page |
| 6 | Launch times (K16) | F3 → for each of Calculate, Chat, Maze, Memorize, Paint, Read, Terminal, TurtleBlocks, Write: one click, count seconds (Read and Terminal aren't on the ring by default: start them from the list view) until its window shows, then Stop | each opens on the first click; write down the nine times |
| 7 | Brightness (owner request) | press the brightness keys (the sun icons on the top row) down and up, a few steps each way; then F6 → the Frame's display/brightness icon (bottom right) → move the slider | the screen dims and brightens in steps both ways, and the slider follows |
| 7b | Volume (owner, 2026-12-23: never tested) | start Speak and let it talk (type a sentence, Enter); while it speaks, press the volume-down key (speaker icon, right of the sun keys) several times, then volume-up several times; then F6 → the Frame's speaker icon (bottom right) → move its slider | the voice gets quieter and louder in steps both ways, down to silent, and the slider follows the keys |
| 7c | Battery icon (OLPC-QOL #12) | F6 → the Frame's battery icon (bottom right); hover it; plug and unplug the charger once | it shows a charge level, and switches between charging and not charging within a few seconds |
| 7d | Screenshot (OLPC-QOL #20) | on the Home screen press Alt+1 → F6 … open the Journal (F6 → Journal icon, or the Journal key) | a new "Screenshot" entry is at the top of the Journal and opens to show the picture |
| 8 | Passive mode (owner request) | brightness all the way down; look at the screen under a lamp or daylight | the backlight goes off and the screen is still readable by reflected light (mono is fine); one key press up brings the backlight back |
| 8a | Shutdown from the Home menu (N50 fix) | click the owner icon in the middle of the ring → click **Shutdown** in the palette that opens; then repeat once more with an unsaved Write document open (A-213) | every window closes, the screen goes dark, and the XO powers off completely (power LED off); with an unsaved Write document open: Shutdown asks first, then powers off. VM proof of the software chain: `reports/n50-session-shutdown-2026-12-22.md` §9 (shutdown scripts run to completion; the VM kernel halts because the test kernel has no ACPI — the physical power cut is what this card line verifies) |
| 8b | Restart from the Home menu (N50 fix) | owner icon → **Restart** | the XO reboots by itself and comes back to Home (no login step). VM-proven end-to-end (§9: same guest process, fresh boot, Home returns) |

Typing your Wi-Fi password into your own XO is fine: no agent sees it. Write the results in a reply or a photo
of a paper list; the architect records them in `reports/` and the v0.1 decision (R1) uses them.

## The second kernel (7.3.9) — lines 9–10, after line 8 passes (required: 7.x is first-class in v0.1, A-127)

The v0.1 card (`199f048b`) carries two first-class kernels: 6.18.68 (what lines 1–8 test) and
7.3.9 (the O-key kernel). These two lines exercise the second one on real hardware; everything
above stays on 6.18 — do lines 1–8 first, in a normal boot.

| # | Check | Steps | PASS when |
|---|---|---|---|
| 9 | Boot the 7.3.9 kernel (O key) | power the XO off → hold the **O (game) key** while powering on → let it boot → log in → Terminal → `uname -r` | the system boots to Sugar; `uname -r` prints `7.3.9-olpcmodern-k73d61`; nothing reboots it out (a first-class boot is never trial-rebooted); if it does not boot, note what you saw and carry on with 6.18 — the default path is untouched |
| 10 | Return to the default (6.18) | in that 7.3.9 session's Terminal: `xo-kernel use 618` → reboot (or power-cycle) → log in → Terminal → `uname -r` | `uname -r` prints `6.18.68-olpcmodern` again, and the whole first-boot setup / Journal state is still there |

Notes: `xo-kernel status` (Terminal) shows which kernel is active vs alternate at any time. The
7.x kernel ships with the same activity set; its extra assurance on hardware is the D62
side-by-side + K19 benchmark, which come after this hand test. VM-side proof of both kernels
from these exact image bytes is already recorded in `reports/n31-two-kernel-image-2026-12-19.md`.
