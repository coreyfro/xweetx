# Fifteen small fixes for Sugar

All checked on 2026-12-29 (numbers 8 to 13 on 12-31, 14 on 2027-01-02) against the newest code of each project: the bug is still there, and the patch fixes it.
`python3 test-fixes.py FOLDER` shows each one, before and after; it needs neither Sugar nor a screen.

| | Goes to (github.com/sugarlabs/…) | In one sentence |
|---|---|---|
| 1 | `sugar-toolkit-gtk3` | The network module can't be loaded in Python 3, so Read doesn't start. |
| 2 | `sugar` | The message "this activity was not found" crashes itself. |
| 3 | `sugar` | Clicking a Journal entry twice, while it is still opening, crashes. |
| 4 | `calculate-activity` | Arabic and Kannada digits: some come from the wrong script and are not understood. |
| 5 | `turtleart-activity` | An error at the start in Arabic, Hebrew and other right-to-left languages. |
| 6a, 6b | `sugar-toolkit-gtk3`, then `sugar` | The newest OpenSSH can't make the kind of key Sugar asks for, so the first questions come back at every start. |
| 7 | `turtleart-activity` | With Python 3.14 every program with a number stops at its first block; the turtle doesn't move. **The most important one**, as more systems get Python 3.14. |
| 8 | `memorize-activity` | Whoever joins a shared game sees an empty board. |
| 9 | `read-activity` | Whoever joins a shared book never gets it: "Receiving book..." stays. |
| 10 | `sugar-toolkit-gtk3` | The same book, one step later: the download needs a module that nobody loaded. |
| 11 | `sugar-toolkit-gtk3` | A book or other entry without a color is shared so that nobody else can show it. |
| 12 | `sugar` | A friend who shares such an entry, or an activity you don't have, disappears from your Neighborhood. |
| 13 | `sugar-toolkit-gtk3` | In `ps` and `top` every activity has a name of one letter. One line, harmless, easy to see. |
| 14 | `calculate-activity` | In Danish, Polish, Romanian, Armenian, Malagasy, Pame and Chinese the "times" key only gives errors. **Easy to see and easy to explain: the best one to begin with.** |

For a shared book to arrive, Read needs 1, 9 and 10 together. `tools/qol/test-read-sharing.py` sends real books from one Read window to another: none
arrives before, all five do after (texts, a PDF, a name with an accent).

11 and 12 belong together; either one helps alone. `tools/qol/test-neighborhood-shares.py` shows both on the real Neighborhood screen.

7 was tested here with Python 3.14.6 on TurtleArt's own functions (stops before, works after, also with 3.13). A longer version drew on our XO-1 image. Exporting a program as Python code
may still fail in another place (`starargs`, gone since Python 3.5); this patch doesn't touch that.

6a goes first; 6b is only useful once 6a is in. What we could not test here: 6b with OpenSSH 10 itself (the test machine has 9.6). On our XO-1 image,
which has OpenSSH 10, a longer version of the same change works since 2026-12-09.

Our own images carry these fixes in a longer form (`patches/global/sugar3/`, `package/`). They should be swapped for these, so that we ship what we send.

**Sending one, without git:** open the file on GitHub, press the pencil, make the change the patch shows (`-` lines out, `+` lines in), press
"Propose changes". GitHub makes your own copy and opens the form. The first line of the patch's text is the title, the rest the description.
Start with 14: everybody understands that 7 times 8 has to work.

`needs-work/` holds nine more. They work in our images, but are not ready for others:

| | What is missing |
|---|---|
| password window that stays open (0006, 0007) | make one patch of two; their two texts contradict each other about what NetworkManager does |
| Journal: double-click and rename (0003) | the comments tell its history instead of saying what the code does |
| start without WebKit, GtkSource or Xkl (0001) | ask first whether they want this |
| brightness without polkit (0002) | the same, and it returns text in one case and bytes in the other |
| the XO-1's brightness keys (0009) | it takes F9 and F10 on every computer; ask first |
| the Journal's index: faster, and safe when the power fails (datastore 0001 to 0003) | the most valuable one, and the longest; texts of 60 lines and more that only we understand |
