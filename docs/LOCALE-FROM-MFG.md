# The laptop's own language and keyboard

*Task Q4, 2027-01-01. Built and tested on a PC; the first try on an XO is task N113. For v0.2.*

OLPC wrote into every XO, at the factory, which language and which keyboard it was made with. The original system used that:
a Spanish XO started in Spanish. Ours started every XO in English. This brings it back.

## What the laptop says

The firmware shows the factory data to Linux as small files in `/proc/device-tree/mfg-data`. We only read, and only these:

| File | Meaning | A US XO-1 (read under our system, 2027-01-01) | Others |
|---|---|---|---|
| `LO` | language | `en_US.UTF-8` | `es_UY.UTF-8` |
| `KL` | keyboard layout | `us` | `es`, or two: `us,mn` |
| `KV` | its variant | `olpc` | `olpc2,olpc` |
| `KM` | kind of keyboard | `olpc` (rubber) | `olpcm` (single keys) |

The same folder holds the serial number and other things that identify the laptop. They are not read and never belong in a report.

## What we do with it

`/usr/sbin/xo-factory-language` runs at every start, just before the screen (`S39factory-language`). It writes two small files
into `/run/xweetx`, which is memory:

- `language`: the session starts with it (`xweetx-session`). What somebody chose in My Settings is stronger.
- `keyboard.conf`: the X server reads it through a link in `/etc/X11/xorg.conf.d`. Sugar's own keyboard settings are stronger.

Nothing is stored. A card moved from a Spanish XO to an English one is English there. Without the data, or with data we
can't use, everything is as it was.

## What we learned on the way

- **The XO layouts in our keyboard data work:** 25 of the 27 compiled and compared key by key (xkeyboard-config 2.38).
- **The XO's own "keyboard model" is mostly left out.** It is needed for a few keys of the Spanish and the single-key keyboards.
  For the others it changes no key, breaks the three Afghan ones, and turns the game keys into Shift-like keys, which we
  don't want once they steer games.
- **The key with the signs for times and divide can't have done anything in our system so far** (read in
  the source, not tried by hand). With two layouts, it is the key
  that switches between them. The kernel has another name for it than X's XO layouts expect; the rule that names the XO-1's
  own keys now covers it too.
- **A keyboard that doesn't exist can't lock anybody out:** the program checks first, and X itself falls back to English.

## Still open

- **On a real XO:** N113 (emulator), then K84 (.152).
- **The XO-4.** It starts with our own device tree, so the firmware's data isn't visible there, and an XO-4 stays English
  for now. The boot script could hand it over; task D134.
- A language without a translation of Sugar in our image starts in English, with its own keyboard.

Test: `sh scripts/test-factory-language.sh`.
