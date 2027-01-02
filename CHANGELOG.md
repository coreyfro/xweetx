# Changelog

## v0.1.1 (in progress)

Sugar in its own languages. v0.1 said you could change the language by hand; you couldn't. This release fixes that, and the
other pages in My Settings that didn't open. Nothing else changes.

Built, and it passes every check so far; not yet tried on an XO. [A sample of every language](docs/photos/v0.1.1-languages.png),
drawn on a desk computer with the fonts this release adds.

- **The Language setting works.** In v0.1 it could not open: Sugar asks a program called `locale` for the list, and our C library (musl)
  doesn't have one. There is one now.
- **Sugar's own translations are back.** Our build tool removes every language but English unless told otherwise, and we hadn't told it.
- **69 languages, 155 country variants**, among them Spanish, Quechua, Aymara, Nepali, Hindi, Amharic, Kinyarwanda and Arabic. Some are
  complete, some only partly translated; the rest shows in English.
- **The activities are translated too.** Their texts were on the card, but in a folder where Sugar doesn't look, so every activity was in English
  whatever the language. Their names on Home and in the menus as well: Memorize is Memorizar in Spanish.
- **Fonts for the scripts v0.1 couldn't draw:** Noto Sans for eleven scripts, Droid Sans Fallback for Chinese and Japanese.
- **Translations that could crash Sugar are repaired in the build:** 35 texts and 5 files, in 13 languages.
- **Two new tests** check all of this on every image we build (`tools/test-languages.py`), and walk through every page and every
  activity in all 155 (`tools/languages/` on the main branch).
- **Calculate works in every language.** "Times" gave only errors in Danish, Polish, Romanian, Armenian, Malagasy and Chinese. In Arabic and Hebrew the
  number pad was laid out backwards. Arabic, Persian, Kannada, Bengali and Gujarati have their own digits now, and they can be typed.
- **TurtleBlocks** starts without an error in languages written from the right, and its palettes are called by their translated names.
- **Languages have their full names** in My Settings: Vietnamese was listed as "Tiếng", Māori as "Te", and Taiwan's Chinese as China's.

- **Date & Time, Keyboard and Modem open too.** They couldn't in v0.1 (see below). You can now set your time zone.
- **The + button on the Language page works.** A fault in Sugar made it lose the language you had just picked.
- **A settings page that fails no longer jams the window.** You get the list of pages back.
- **Software Update is hidden.** It couldn't open either, and the server it asks had nothing to offer when we looked. It stays hidden while we work out how XWEETX itself should be updated.

Not yet: starting in the laptop's own language, and keyboard layouts to match (planned for v0.2); Korean (no font).

## v0.1 (2026-12-24)

First release: Linux 6.18 and Sugar 0.122 on the XO-1, from an SD card.
[Release page](https://github.com/coreyfro/xweetx/releases/tag/v0.1).

- **Known fault:** the Language setting doesn't open, and Sugar itself is in English only. After you try it, the buttons in that window stop
  working too: turn the XO off and on again. Fixed in v0.1.1.
- **Known fault, found 2026-12-26:** Date & Time, Keyboard, Modem and Software Update in My Settings don't open either, with the same effect. The clock stays on
  UTC. Time zones and language names were missing from the image; Software Update has a fault in Sugar itself.
