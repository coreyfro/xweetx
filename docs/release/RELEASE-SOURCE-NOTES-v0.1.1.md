# XWEETX v0.1.1 source bundle — release notes

This bundle is the complete source for the BEETX/XWEETX v0.1.1 for OLPC
XO-1 release: v0.1 plus Sugar in 155 languages (with the fonts those
languages need), four settings pages that open, and nothing else. Cut
2026-12-27 from the release commit below; the image it describes was built
the same day and passed the 155-language boot test (155 of 155, no gaps,
no errors) and the build gate (0 stale byte-compiled files).

## Identities

- Release commit: 8595f162afbd426a07cb8f3a0ebe689e9e19a84a (main)
- Image as built: beetx-v02chat-xo1.img
  sha256 f712fb9e808f19d4cadf8208d4099ef474336214a53ac4ebfd29a15f311b6681
  (preserved as output/sdimage-v02chat-8595f162)
- Release image file: xweetx-v0.1.1-xo1-sd.img.xz. It is the image above with one file
  replaced, the licence list `boot/LICENSES.txt`, which now names the new fonts. Unpacked:
  sha256 1a659930fb16890be7fdc71bf8c3032d2dad147198af5360a6faf6a404d77022, as in sbom.json.
  (The copy of these notes inside the source bundle was written before that step.)
- Update file for v0.1 users: xweetx-v0.1-to-v0.1.1-update.tar.gz
  (with README-v0.1.1-update.txt; tried on a v0.1 VM before release)
- Kernels: 6.18.70-olpcmodern (first-class) + 7.4.0-olpcmodern-k74 (alt
  slot) — unchanged from v0.1; the boot-partition kernel files are
  byte-identical to v0.1's. The 7.4 kernel is built outside Buildroot, so
  its source is the separate release file linux-7.4.tar.xz; Buildroot
  itself does not archive itself, so buildroot-2026.02.3.tar.xz is also
  a separate release file.

## What is in this bundle

- xweetx-8595f162/ — the repository tree at the release commit. Excluded:
  workshop/ (the agent's working notes: status, task board, reports,
  history), reports/ (internal status), docs/history/ (not present at this
  commit). Everything else is included, build scripts and all.
- legal-info/ — Buildroot's legal-info, regenerated for this release
  (manifest.csv lists 190 target packages; v0.1 had 188 — the two added
  are xweetx-fonts and tzdata). licenses/ carries each package's licence
  files, sources/ its source archives, legal-info.sha256 the hashes.
- ISO-CODES-LGPL-2.1.txt — the GNU LGPL 2.1 text, for the one file in the
  image whose data comes from the iso-codes project (see below).

## What changed vs v0.1 (source level)

v0.1 was commit 46b310791fbf9a39ff0b2f613c5a2b9bb7fb3603; v0.1.1 is
216 commits later. The release-level delta, in one line each:

- 155 languages: Sugar's own translations for 155 locales (patches/v0.2/
  sugar-*), and the locale data linked into the image. (The fixes for
  Calculate's Arabic and Kannada digits came later and are NOT in v0.1.1.)
- xweetx-fonts (package/xweetx-fonts/): Noto Sans for Arabic, Bengali,
  Devanagari, Ethiopic, Georgian, Kannada, Khmer, Sinhala, Tamil, Telugu,
  Thai, plus DroidSansFallbackFull — so right-to-left scripts and the
  minority scripts draw at all. Licences: OFL-1.1 (Noto) and Apache-2.0
  (Droid Sans Fallback); their LICENSE/NOTICE files are in
  legal-info/licenses/xweetx-fonts-1409e184.../.
- tzdata (BR2_TARGET_TZ_INFO): /usr/share/zoneinfo, without which Sugar's
  Date & Time and Modem settings cannot open. Public domain;
  legal-info/licenses/tzdata-2026b/.
- iso_639.xml (board/common/rootfs-overlay/usr/share/xml/iso-codes/):
  the language names libxklavier needs for the Keyboard settings list.
  The iso-codes project no longer releases this file; it is regenerated
  from the project's JSON by tools/mk-language-names.py, for the
  languages in the X keyboard data only. The iso-codes data is
  LGPL-2.1-or-later; the file's own header says so, and the licence text
  ships in this bundle (ISO-CODES-LGPL-2.1.txt).
- Four settings pages: Date & Time, Keyboard, Modem and (with the
  zoneinfo) the rest of the control panel open. Software Update, which v0.1
  still showed, is hidden until it can work.

## Licence note, stated plainly

The card's LICENSES.txt lists all 190 packages and carries the font licences
(OFL-1.1, Apache-2.0) in full. It was written by scripts/mk-licenses-txt.sh as
of a commit later than the release commit (that script is beside these notes)
and put into the finished image with tools/release/n71-licence-cut.sh; the
system partition is byte for byte the one built from the release commit.

## Source offer

As with v0.1: the complete source for every GPL-2.0 / GPL-3.0 component
in the image is this bundle plus the two separate kernel/Buildroot
archives (linux-7.4.tar.xz, buildroot-2026.02.3.tar.xz) in the same
release. For the text of the offer as shipped on the card, see
section 4 of the boot partition's LICENSES.txt.