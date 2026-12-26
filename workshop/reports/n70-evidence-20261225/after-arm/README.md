# N70 after-arm evidence — 2026-12-25

Raw evidence for `workshop/reports/n70-after-arm-2026-12-25.md` (N70 after arm, v0.2-chat
`63279563` language behaviour + first-run flow in a VM; answers A-282 §4/§5). Captured by
CRON-1900 from the running `~/n70-after/` VM on smarty (mgmt ssh 127.0.0.1:2275, no `-snapshot`).

## Provenance

- Guest rootfs: **v0.2-chat (63279563-era)** — the after-arm image with the v0.1.1 language fix.
- Guest kernel: `6.18.70-olpcmodern` (i686 VM test kernel).
- AT-SPI observation was enabled this run (`gsettings set org.gnome.desktop.interface
  toolkit-accessibility true` + jarabe restart) so widget positions could be read without eyes
  (A-282 §4: "positions from AT-SPI"). The guest has `python3.14` + `gi`/`Atspi` (PyGObject);
  `pyatspi` is absent but not needed. Dump tool: `/tmp/atspi-dump.py` (run as the session user
  `olpc`, with the session's `DBUS_SESSION_BUS_ADDRESS`).
- `vision_analyze` was down during capture (connection errors); the PNGs are committed per
  A-258 §3 marked **needs eyes**. The findings rest on the verbatim AT-SPI tree dumps and the
  `shell.log` lines quoted in the report, which need no vision.
- **Two screenshots are near-black and were NOT committed** (`n70a-sec-language`,
  `n70a-grade-selected`: 24 unique colors, mean luminance 0.0003 — captured during the session
  restart / a page transition). The Language-section finding rests on the AT-SPI tree dump
  (verbatim, in the report), not on a screenshot.
- `n70a-lang-add.png` is byte-identical to `n70a-state.png` (both show Home after the session
  restart); only `n70a-state.png` is committed.

## The decisive lines

- **Language section opens and renders with NO traceback** (the v0.1 crash does not reproduce).
  AT-SPI tree, 19:34 PST: title `Language` (146,55); `Cancel` button (1119,55,53,53); `Ok`
  button (1172,55,53,53); description label "Add languages in the order you prefer. If a
  translation is not availab…" (75,130,1130,17); `Add` button (495,187,85,37); `Remove` button;
  language list entry `United States` (344,187,131,37) + `Down` button (297,187,37,37).
  `grep -cE 'Traceback|Error'` over the session log at that moment: **0**.
  (Before arm, same section, 3×: `cpsection/language/model.py:247 read_all_languages()` →
  `Popen(['locale','-av'])` → `FileNotFoundError: … 'locale'`, then Cancel/OK crash at
  `jarabe/controlpanel/gui.py:374`.)
- **ControlPanel opened with all 12 sections visible** (AT-SPI, 19:33 PST), window frame
  (54,54,1172,692), `Done` (1172,55,53,60): row 1 y=235 — About Me (109,235,186,17), About my
  Computer (349,235,210,17), Background (613,235,156,17), Backup (823,235,133,17), Date & Time
  (1010,235,161,17); row 2 y=426 — Frame, Keyboard, Language (613,426,156,17), Modem, Network
  (1010,426,161,17); row 3 y=617 — Software Update, Web Services.
- **Owner-icon path found** (CRON-1730 could not): Home favourites-view centre icon
  (586,346,108,108) → centre click (640,400) opens the Owner `BuddyMenu` — items `Logout`
  (649,533,174,31), `My Settings` (649,564,174,31), `Register` (649,595,174,31). `My Settings`
  centre (736,579) opens the ControlPanel. (`OwnerIcon`/`BuddyMenu` live in
  `jarabe/desktop/favoritesview.pyc`.)
- **First-run intro flow in this build: name → colour → grade → Done** (no separate gender/age
  page — differs from A-282 §4's recorded description). Grade page label "Select grade:",
  options Preschool…Adult on a slider; "3rd" at ~(540,381); `Done` (1174,742) → centre (1216,760).
  Name typed "Sam" verified by PPM pixel-diff of the entry region (1276 px changed).
- **Session instability / VM corruption** (see report): session restarted 19:34:53 PST (old
  session log ends silently — no Python traceback); metacity restart loop; `Error relocating
  /usr/lib/libdbus-1.so.3: _dbus_hea: symbol not found` for fresh processes; libdbus-1/libgtk-3/
  libatspi fail fresh load (glib/gobject/gio/X11 OK). Old-session log: metacity 312 ATK
  assertions (`impl_GetPosition/GetExtents: assertion 'ATK_IS_COMPONENT (user_data)' failed`)
  03:23:59–03:35:19 UTC while a11y was enabled.

## sha256 (computed at capture, 2026-12-25)

| file | sha256 |
|---|---|
| `n70a-namepage.png` | `b660c74c98198144568eed85bc7ba6d9342fd26829b1b9b8f4e95dc8e5c6c3a5` |
| `n70a-name-typed.png` | `eb90f7739d98652d9285fcccf9bfb072234028de2f3505d9c4adbe7e2fd0158f` |
| `n70a-colorpage.png` | `899cdbdce7acca6e282b80e117ef0c526d910cfc362f50fbe3c0cc172eab125b` |
| `n70a-color2.png` | `e5997a8877cef172fab69c6dfc373425f373a49e921a9c97d0bd6fdb03a060be` |
| `n70a-after-done.png` | `778ce2ee89b5aeee9003824024cd48d883e9de0e806a7de90f0790fb3bca22cb` |
| `n70a-center-click.png` | `cbea291fb563b93f53e3e60723c6a36dd42ebd5f9062bba131a0fd43c50c5433` |
| `n70a-cp-open.png` | `6bb33fb935188d3d87fc841f54906494649428ff133193e4e40c3156f0623f77` |
| `n70a-state.png` | `b8f727faf92546dc025f63bc62f20efb995f21ec6c534db51c5844fc08c0535f` |
| `session-1798255263-shell.log` | `71364d08a6fdabbfe5826208870c2f22722d35dcbfaa065fb7afbadbc6ac35fc` |
| `session-1798256089-shell.log` (trimmed) | `c13e2c35b234e489b4523c031b905d1449d28a6a76226465c5b1cc55bf1a6f72` |