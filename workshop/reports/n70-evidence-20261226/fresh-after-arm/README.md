# N70 after-arm evidence — fresh `63279563` VM (2026-12-26)

Screenshots from the N70 after-arm on a **fresh copy of the clean `63279563`
image** (A-291 §3 — never n70-after). VM: smarty `~/n70-fresh-20261226`,
port 2276, 1280x800, kernel `6.18.68-olpcmodern`, guest `63279563` rootfs.
Provenance hashes of the source image: smarty `~/tmp/n70-fresh-src-sha.txt`.
**Accessibility ON** (`toolkit-accessibility=true`, at-spi2-registryd up).
Captured via the QEMU monitor (`screendump` → PPM → `convert`), the same
method as the D74 harness `shot` subcommand.

## Intro flow (name → color → grade → Done → Home)

| File | What it shows |
|---|---|
| `n70f-boot01.png` | First boot: intro wizard color page ("Click to change color:"), a11y still false |
| `n70f-boot02.png` | Color page after a11y set true + jarabe restart (figure color cycled) |
| `n70f-name.png` | Name page — field prefilled "OLPC user", typed name appends → "OLPC userCorey" |
| `n70f-grade0.png` | Color page after the one transient segfault auto-restarted jarabe (intro resumed here) |
| `n70f-grade.png` | Grade page (Preschool → Adult, Done button) |
| `n70f-home.png` | Home reached after Done (view switcher + activity ring + center owner icon) |

## Twelve-section sweep (A-276 §2 — one screenshot each, all opened, Cancel clean)

`n70f-sec-AboutMe.png`, `n70f-sec-AboutMyComputer.png`, `n70f-sec-Background.png`,
`n70f-sec-Backup.png`, `n70f-sec-DateTime.png`, `n70f-sec-Frame.png`,
`n70f-sec-Keyboard.png`, `n70f-sec-Language.png`, `n70f-sec-Modem.png`,
`n70f-sec-Network.png`, `n70f-sec-SoftwareUpdate.png`, `n70f-sec-WebServices.png`

All twelve opened; each returned to the grid via Cancel with no crash (the
v0.1 close-path `AttributeError` — A-270 §2 — is fixed); session-log error
census since the pre-sweep marker: empty.

## Language panel (N70 step 1)

| File | What it shows |
|---|---|
| `n70f-lang-section.png` | Language section open (opens in ~1.2 s — v0.1 never opened it) |
| `n70f-lang-add.png` | After clicking Add: a second row "English / USA" added |
| `n70f-lang-dd.png` | Country-dropdown click attempt (popup resists XTEST; not expanded) |

The panel is row-based (language + country dropdown per row). The dropdown
option list is virtualized in AT-SPI (19 rendered, reverse-alphabetical
Zimbabwe→Antigua & Barbuda); confirming the exact "155 choices" count is a
follow-up. Cancel discarded the added row (clean state restored).

*Captured 2026-12-26 ~07:20–07:42 PST by the CRON-0700b run.*