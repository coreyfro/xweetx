# v0.1 hand test (XO-1, about 15 minutes)

For whatever the scripted card session (`tools/o12-session/`) could not prove by run 11 (A-95). You do these at the
XO-1 with the touchpad and keyboard; each line is PASS or FAIL, and a FAIL gets one sentence on what you saw.
Sugar's own keys: **F1** Neighborhood, **F3** Home, **F6** Frame (the Journal is the first icon in its top row).

| # | Check | Steps | PASS when |
|---|---|---|---|
| 1 | Terminal works (K14a, fix 0002) | F3 → switch Home to the list view (the list icon right of the search box; Terminal isn't on the ring) → start Terminal → type `echo hello` + Enter → Stop (top right) → F6, open the Journal → resume the Terminal entry | `hello` prints; Stop closes it; it resumes from the Journal |
| 2 | Key dialog closes by itself (K14b, fix 0007) | F1 → click a secured Wi-Fi network this XO has never joined (your home AP is fine) → when the password dialog opens, **touch nothing** and time it | the dialog closes on its own after about 2 minutes (110 s), and Sugar is still usable |
| 3 | …then joining works (K14b) | click the same network again → type its password → OK | it connects (the network icon fills in) |
| 4 | Double resume (K14c, fix 0008) | F6 → Journal → double-click an activity entry, and double-click it again straight away while it is still starting | exactly one window opens; no error |
| 5 | Read opens a PDF (K15) | copy any small PDF onto a USB stick → plug it in → open it from the Journal's USB view | Read opens and shows the first page |
| 6 | Launch times (K16) | F3 → for each of Calculate, Chat, Maze, Memorize, Paint, Read, Terminal, TurtleBlocks, Write: one click, count seconds (Read and Terminal aren't on the ring by default: start them from the list view) until its window shows, then Stop | each opens on the first click; write down the nine times |
| 7 | Brightness (owner request) | press the brightness keys (the sun icons on the top row) down and up, a few steps each way; then F6 → the Frame's display/brightness icon (bottom right) → move the slider | the screen dims and brightens in steps both ways, and the slider follows |
| 8 | Passive mode (owner request) | brightness all the way down; look at the screen under a lamp or daylight | the backlight goes off and the screen is still readable by reflected light (mono is fine); one key press up brings the backlight back |

Typing your Wi-Fi password into your own XO is fine: no agent sees it. Write the results in a reply or a photo
of a paper list; the architect records them in `reports/` and the v0.1 decision (R1) uses them.
