# What a child can do with Sugar, and what we have really tested

The owner, 2027-01-01: whatever the original XO counts as a core feature belongs in v0.2, unless it truly stops all
other progress. And: "I feel like half of Sugar is not tested at all." This list is the answer to the second
sentence, and the work list for the first.

Each line is one thing a child or teacher can do. The state says how far **our** system has been tested:

| State | Meaning |
|---|---|
| real | done on a real XO-1 or XO-4 with our system, and it worked |
| virtual | done on a virtual XO only |
| part | some of it tested, or only the code behind it |
| open | it's in the image, and we have no record of anybody trying it |
| missing | the original has it, we don't |

"Real" means it worked once, mostly on an earlier image. It doesn't mean it works on the next one: that is what the
[release battery](../tools/battery/README.md) is for. Opening an activity or a page isn't a test of what's inside it.

**Where we stand (2027-01-01): of 103 things in Sugar and on the machine, 22 have worked on a real XO, 9 on a virtual one only, 15 are tested in part, 47 are untested, and 10 are missing.**
For the nine activities only the basics are counted. Of the original's other activities we ship none.

## Home

| # | What | State | Seen in |
|---|---|---|---|
| H1 | First start: name and colour | real | hand test, every new card |
| H2 | Start an activity from the ring | real | K36 |
| H3 | List of all activities, start one from there | real | O14, line 1 |
| H4 | Find an activity by typing its name | part | C3: typing works, Return didn't start it on an early image |
| H5 | Star an activity so it appears on the ring | open | |
| H6 | Other shapes of the ring (spiral, box, free) | open | |
| H7 | An icon's menu: start new, or resume one of the last ones | open | |
| H8 | Remove an activity | open | |
| H9 | Shut down | real | release card of v0.1 |
| H10 | Restart | virtual | N50 |
| H11 | Log out | virtual | N50 |

## Frame, windows and keys

| # | What | State | Seen in |
|---|---|---|---|
| F1 | Open and close the Frame with F6 | real | hand tests |
| F2 | Open the Frame with the pointer in a corner | open | |
| F3 | Switch activities by their icon in the Frame | open | |
| F4 | Stop an activity from its menu in the Frame | open | |
| F5 | Copy in one activity, paste in another | part | TurtleBlocks' paste mended (F2, 12-14); between two activities never |
| F6 | The clipboard in the Frame: keep, open, put in the Journal | open | |
| F7 | Battery icon: level, charging or not | open | hand test 7c never done |
| F8 | Brightness slider | real | O14, line 7 |
| F9 | Volume slider and mute | part | D91: the code behind it |
| F10 | Network icon: which network, disconnect | open | |
| F11 | Notices appear in the Frame | open | |
| F12 | Brightness keys | real | O14, line 7 |
| F13 | Volume keys | part | D91; the keys themselves never pressed |
| F14 | The XO-1's own search and frame keys | virtual | N60; cured by D96 |
| F15 | Neighborhood, Group, Home, Activity keys (F1 to F4) | real | hand tests |
| F16 | Alt+Tab, Alt+Escape | part | D92: read in the code |
| F17 | Screenshot into the Journal (Alt+1) | open | hand test 7d never done |
| F18 | Read the selected text aloud | open | |
| F19 | View Source | open | |
| F20 | Help for an activity | missing | the Help activity isn't in our image |

## Journal

| # | What | State | Seen in |
|---|---|---|---|
| J1 | Open it, resume an entry | real | K10, acceptance table 12-14 |
| J2 | Double-click starts one activity, not five | virtual | D74, after it failed on the real one (O14) |
| J3 | An entry's own page | virtual | D74 |
| J4 | Change title, description and tags | open | once by accident |
| J5 | Search by words | open | |
| J6 | Filter by kind, by date, only starred ones | open | |
| J7 | Star an entry | open | |
| J8 | Duplicate, erase | open | |
| J9 | Select several at once | open | |
| J10 | Put in a USB stick: it appears, its files are listed | open | |
| J11 | Copy an entry to the stick, and back | open | |
| J12 | Open a PDF from the stick | open | O14, line 5: not run |
| J13 | Take the stick out safely | open | |
| J14 | Install an activity from an `.xo` file | open | |
| J15 | Insert a picture from the Journal into Write or Paint | open | |
| J16 | Survive a power cut | virtual | D49 |
| J17 | Thousands of entries | virtual | D36, D43 |
| J18 | The Journal is full: a warning, nothing lost | open | |
| J19 | Send an entry to a friend | open | |

## Neighborhood and friends

| # | What | State | Seen in |
|---|---|---|---|
| N1 | See the Wi-Fi networks, join one with a password | real | O14, line 3; XO-4 on 12-29 |
| N2 | The password window closes by itself | part | D75; it failed on the real one before |
| N3 | Come back to the same network after a restart | real | the bench XO-4 |
| N4 | Leave or forget a network | open | |
| N5 | Connect two XOs with no router (ad-hoc) | part | D75: it gets in the way of real networks (D118) |
| N6 | XOs form a mesh by themselves (XO-1) | missing | switched off in our kernel |
| N7 | See the other XO | real | the owner, 12-29 |
| N8 | Make a friend; the Group screen | open | |
| N9 | Share an activity; the other one sees and joins it | virtual | Chat, Write, Calculate (N46, N48, N58) |
| N10 | The same with Memorize, Read, TurtleBlocks, Maze, Paint | part | Memorize and Read mended, new test due (N49) |
| N11 | Invite a friend into an activity | virtual | N59 |
| N12 | Work together through a Jabber server | open | |
| N13 | Register with a school server, back up the Journal | open | no server here to try it with |

## Settings

Every page opens on a virtual XO (N70, N77, N78), except About my Computer (D105). Changing something and finding it changed after a restart is another
matter:

| # | Page | State | Seen in |
|---|---|---|---|
| S1 | Language | real | 155 languages on a virtual XO (N70), three on the real one (K44) |
| S2 | About Me: name, colour | open | |
| S3 | About my Computer | part | fails on machines without a serial number (D105) |
| S4 | Background picture | open | |
| S5 | Date & Time | open | |
| S6 | Frame: how it opens | open | |
| S7 | Keyboard: another layout | open | |
| S8 | Network: switch the radio off, server | open | |
| S9 | Backup and restore | open | |
| S10 | Modem | open | |
| S11 | Web Services | open | |
| S12 | Power: automatic sleep | missing | the page hides itself: nothing here can sleep |
| S13 | Software Update | missing | hidden on purpose: the server it asked is gone |

## The nine activities

"Basics" means: start, do one thing, stop, resume from the Journal. What is behind the other buttons, nobody has looked at
in any of them.

| # | Activity | Basics | Everything else |
|---|---|---|---|
| A1 | Calculate | real | open |
| A2 | Chat | part | open |
| A3 | Maze | real | open |
| A4 | Memorize | part | open |
| A5 | Paint | real | open |
| A6 | Read | real | open |
| A7 | Terminal | real | open |
| A8 | TurtleBlocks | part | open |
| A9 | Write | real | open |

## Activities the original has and we don't

From our own look at the original systems (XO-1: builds with Sugar 0.82 and 0.94; XO-4: Sugar 0.112).

| # | Activity | State | |
|---|---|---|---|
| B1 | Speak, Record, Log, Measure, Image Viewer, Abacus, Pippy, Clock, Portfolio | missing | **built once (N22), never started.** N61 |
| B2 | Jukebox, Implode | missing | run on today's Python; no recipe yet. N61 |
| B3 | Browse | missing | Its engine needs processor instructions the XO-1 doesn't have. A small browser instead: N109. XO-4: possible |
| B4 | Etoys, Scratch | missing | each brings its own world (Squeak). Study: D132 |
| B5 | TamTam (four parts) | missing | half moved to today's Python. Study: D132 |
| B6 | Physics | missing | needs two libraries we don't have. Study: D132 |
| B7 | Help, Moon, Distance, Ruler, StopWatch, FotoToon, Get Books, Wikipedia | missing | Study: D132 |

## The machine

| # | What | State | Seen in |
|---|---|---|---|
| M1 | Sound from the speaker, XO-1 | real | K37, release card |
| M2 | Sound from the speaker, XO-4 | part | its own microphone hears the tone (K88); a control with the speaker muted (K55) and a person's ears are still missing. Recording alone is silent (K89) |
| M3 | Microphone, XO-1 | real | K37 |
| M4 | Headphones switch the speaker off | open | |
| M5 | **Camera** | missing | **its driver isn't in our kernel** (put off in December, `board/common/linux-common.fragment`) |
| M6 | Power button, short press: sleep | open | Built 2027-01-01: screen off, not sleep ([`POWER.md`](POWER.md)); K86 |
| M7 | Close the lid: sleep; open it: go on | open | as M6 |
| M8 | Dim and sleep when nobody uses it | missing | |
| M9 | Low battery: warning, then a clean end | part | warning written and tested without an XO; K34 |
| M10 | Start with a picture instead of text | missing | |
| M11 | Clean picture while switching off | missing | |
| M12 | Screen folded flat: keyboard off | open | as M6 |
| M13 | Turn the screen with its button | missing | |
| M14 | Game buttons: the directions, Page Up and Down, Home, End | open | named 2027-01-01, also when folded; K86 |
| M15 | Readable in the sun (backlight off) | real | O14, line 8 |
| M16 | Language and keyboard from the laptop's factory data | open | Built 2027-01-01 (Q4), never run on an XO; N113, K84. Not for the XO-4 yet (D134) |
| M17 | Touch: tap to click, XO-4 | part | moves the pointer, doesn't click (D125) |
| M18 | Keyboard on the screen, XO-4 | missing | |

## Not for v0.2, and why

- **Theft protection and activation:** the owner's rule. We touch no security parts of the firmware.
- **The school server's side:** there's no server here. The menu stays; we say that it's untested.
- **Software Update:** the server it asked no longer exists.

Anything else that turns out to stop all other progress goes on this list only with the owner's word, and into the release notes.

## How the gaps get closed

Each group becomes a program that does what a child would do, on a virtual XO, with real clicks and keys, and looks at the
result. It runs again before every release. Then a person or the bench does on a real XO what needs real hardware.

| Group | Task |
|---|---|
| Home, Frame, keys | D128 |
| Journal, USB stick | D129 |
| Settings that hold | D130 |
| Inside the nine activities | D131 |
| Friends, invitations, sending, sharing | N49, then N108 |
| The original's other activities | N61, D132, N109 |
| Camera | N110, then K82 |
| Mesh | N111 |
| Start picture, sleep, folded screen, factory language | Q1 to Q4 |
| Keyboard on the screen | D133 |
