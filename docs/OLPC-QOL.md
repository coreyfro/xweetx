# OLPC quality-of-life features: what we have, what's missing

Owner, 2026-12-23: "Let's think of all the quality of life things OLPC implemented on the XO … and make a list of
what needs to get done. We'll review the list." Draft for that review; nothing here is scheduled until the owner
has marked it. Status words: **Done** (tested on a real XO), **Untested** (should work, nobody has checked),
**Missing** (not in our image), **Out** (deliberately not doing).

The release column is the architect's proposal of 2026-12-23. "Hand test" means the check of v0.1 on a real XO-1 the day after.

**Status at the v0.1 freeze (2026-12-24):** v0.1 shipped with what the table marks Done. The release check confirmed
#14 (Shutdown). #12, #16 and #20 are built in but were not hand-checked on the release card, so they stay "not yet
checked by hand". The v0.2 packages below are unchanged.

**2027-01-01, the owner:** all of it belongs in v0.2, unless something truly stops all other progress. What has been tested is kept
in [`SUGAR-COVERAGE.md`](SUGAR-COVERAGE.md) from now on.

## Boot and shutdown

| # | Feature (what OLPC OS did) | Ours | Proposal |
|---|---|---|---|
| 1 | **Boot animation:** OLPC's XO-figure animation from firmware to Sugar, no text | Missing: the screen shows kernel messages (`loglevel=6`, on purpose for the bench) | v0.2: an animation, with the text hidden unless a key is held |
| 2 | **Seamless handoff:** the DCON froze the boot picture so the screen didn't flicker or go black when X started | Missing | v0.2, with #1 |
| 3 | **Quiet boot** with a way back to the text (a key held at power-on) | Missing (text always shows) | v0.2, with #1 |
| 4 | **Game keys at power-on** pick boot options | Done for O (one boot on the other kernel); the others are firmware's | — |
| 5 | **Shutdown screen:** a clean frozen picture while powering off | Missing (the console shows through) | v0.2, with #1 |
| 6 | **Boot without typing:** the card boots by itself | Partly: our card is found automatically on most XOs; the XO-1 sticker fallback is in SPEC | owner's firmware choice (SPEC) |

## Power

| # | Feature | Ours | Proposal |
|---|---|---|---|
| 7 | **Power button, short press:** sleep (or a Shutdown/Restart/Sleep choice in Sugar) | Built 2027-01-01: the screen goes off, no sleep yet ([`POWER.md`](POWER.md)); to be tried on an XO (K86) | v0.2 |
| 8 | **Power button, long hold:** hard power-off (done by the EC chip) | Done (firmware, always works) | — |
| 9 | **Lid close: sleep; open: resume** | As #7 | v0.2 |
| 10 | **Sleep between keystrokes** with the picture held by the DCON: the XO-1's battery trick | Missing (kernel pieces present, nothing asks for sleep) | v0.2, the biggest power item |
| 11 | **Dim, then sleep, when idle** | Missing | v0.2, with #10 |
| 12 | **Battery icon in the Frame** with charge level and charging state | In the image; not yet checked by hand | hand test 7c |
| 13 | **Low-battery warning, then a clean shutdown** before the battery dies | **Partly (found 12-23):** Sugar already shuts down at 5% on battery (after a 90 s boot grace), but with no warning beyond a badge, and before N50 that shutdown hung. Untested on hardware | v0.2 patch staged (`patches/v0.2/sugar3/0014`): "Battery low" at 15%, then "Battery almost empty" and a one-minute countdown the charger cancels; 8/8 native tests |
| 14 | **Shutdown/Restart from Sugar's menu** | Done: fixed in v0.1 (N50); Shutdown powered off the release card (owner, 12-24); Restart proven in a virtual XO | — |

## Keys and input

| # | Feature | Ours | Proposal |
|---|---|---|---|
| 15 | **Brightness keys** | Done (K17, .93 on 7.4) | — |
| 16 | **Volume keys** | Bound and proven below the keyboard (D91); the key press itself not yet checked by hand | hand test 7b |
| 17 | **View keys:** Neighborhood, Group, Home, Activity | Done (used in every hand test) | — |
| 18 | **Frame key** | F6 opens the Frame (hand-tested). D92: the XO-1's dedicated top-right frame key and the five chassis frame buttons do nothing in v0.1 | v0.2: bind them (small shell patch) |
| 19 | **Every other special key** on the XO-1 keyboard | D92 desk check: search key, gear key (fn+space), overlay key, fn+search and the game-pad modifiers do nothing in v0.1 | v0.2: bind what OLPC OS bound (with #18) |
| 20 | **Screenshot to the Journal** (Alt+1) | Bound (D92); not yet checked by hand | hand test 7d |
| 21 | **Close activity / switch activity** shortcuts | D92: Alt+Escape closes the window; **Ctrl+Q does nothing** (no binding in Sugar 0.122) | release notes say Alt+Escape; v0.2 decides on Ctrl+Q |
| 22 | **Speak the selected text** (Sugar's text-to-speech shortcut) | Untested; speech itself works (Memorize speaks) | v0.2 |
| 23 | **Touchpad works as a mouse** | Done (tap-to-click dropped on purpose, A-103) | — |
| 24 | **Keyboard layout and language from the laptop's factory data**, so a Spanish XO starts in Spanish | Built 2027-01-01, not yet tried on an XO: [`LOCALE-FROM-MFG.md`](LOCALE-FROM-MFG.md) | v0.2 |
| 25 | **Language switch key** on non-English keyboards cycles layouts | The key had the wrong name; cured with #24, not yet tried | v0.2, with #24 |

## Ebook (tablet) mode

| # | Feature | Ours | Proposal |
|---|---|---|---|
| 26 | **Screen folded flat:** keyboard and touchpad switch off so they can't be pressed by accident | Built 2027-01-01 ([`POWER.md`](POWER.md)); K86 | v0.2 |
| 27 | **Rotate button** on the bezel turns the screen | The key has a name now; nothing acts on it yet | v0.2 |
| 28 | **Game pad as arrows and Enter** when folded (Read page turns, games) | Named 2027-01-01 (directions, Page Up/Down, Home, End), also when folded; K86 | v0.2 |

## Sound, camera, network

| # | Feature | Ours | Proposal |
|---|---|---|---|
| 29 | **Headphones mute the speaker** when plugged in; the mic jack works | Untested | v0.2 |
| 30 | **Camera and microphone lights** (wired in hardware) | Done by hardware | — |
| 31 | **Mesh networking:** XOs talk without an access point | Out for now (driver option off; sharing over Wi-Fi first, A-190) | revisit after sharing works |
| 32 | **Activity sharing** | VM-proven (N46); two XOs next | v0.2 headline |
| 33 | **Clock set over the network** | D92: yes by construction: chrony runs from boot, steps the clock whenever it is >1 s off, keeps the RTC in sync (desk-verified) | claim it |

## Software and data

| # | Feature | Ours | Proposal |
|---|---|---|---|
| 34 | **Install an activity from a USB stick** (open the `.xo` file from the Journal) | Untested | v0.2 |
| 35 | **Copy Journal entries to a USB stick** | Partly (hand test line 5 opens a file from USB) | v0.2: a save-to-USB check |
| 36 | **Software updates** | Missing (RAUC in SPEC) | v0.3 |
| 37 | **School server:** Journal backup, registration | Out (no school server in scope) | — |
| 38 | **First boot: pick a name and colours** | Done (wizard) | — |
| 39 | **No login, no password** for the child | Done | — |
| 40 | **Theft protection, activation, developer keys** (Bitfrost) | Out (firmware and security, owner rule) | — |

## Owner decision (2026-12-23)

Ship by Christmas: until 2026-12-25 only claims and bug fixes. The cheap checks went into the hand test (7b volume,
7c battery icon, 7d screenshot) and desk check D92 (special keys, shortcuts, clock). Everything missing is tracked as
Q1 boot polish, Q2 power, Q3 tablet mode and Q4 language from factory data (after 12-25), and the release page
states it as the plan.

## The architect's proposal of 2026-12-23, before the decision (kept as a record)

Tomorrow's hand test also looks at #12, #16 and #20 (about a minute each), and Hermes desk-checks #19, #21 and #33
tonight. v0.2 gets three packages: **boot polish** (#1–3, #5), **power** (#7, #9–11, #13), and **tablet mode**
(#26–28), plus language from factory data (#24–25).
