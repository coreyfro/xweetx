# xweetx-session — the E16 side of the interface switch (WP-10 / SPEC §9, TASKS D51)

INERT DRAFT data for the E16 half of the XWEETX ↔ Desktop switch. Nothing
here changes any shipped behaviour: the helper runs only when invoked, and
the menu fragment loads only when something references it (see Activation).
Installed by `package/e16/e16.mk` (post-install hook, same convention as the
`xo-keymap/` beside this) — i.e. only in flavours that enable E16 (today the
scratch flavour `v02chate16`; no SD image is cut from it). No flavour enables
the switch before R1 (D51).

## Files

| File | Installed as | What it is |
|---|---|---|
| `xweetx-back-to-sugar` | `/usr/bin/xweetx-back-to-sugar` (0755) | Writes `~/.config/xweetx/session` = `xweetx`, then ends the desktop session so `/usr/bin/xweetx-session` starts XWEETX within seconds (never a reboot). E16 has no command-line client and installs no signal handler (e16 1.0.32 `src/main.c`), so it ends E16 with SIGTERM via a `/proc` comm scan — no procps/pkill dependency; that IS E16's "exit immediately", what its IPC `exit` command does (reachable only through an X client-message sender, `src/comms.c`, which we do not ship). `dbus-launch --exit-with-session` exits with it; the launcher counts the end as normal (the session ran longer than `FAIL_SECONDS`) and restarts on the new choice. |
| `xweetx.menu` | `/usr/share/xweetx/e16-session/xweetx.menu` (0644) | Flat-file menu fragment carrying the **"Back to Sugar"** entry. Format per e16 1.0.32 `src/menus-misc.c` (`FillFlatFileMenu`) and the upstream generator `scripts/e_gen_menu`: first line `"Title" "STYLE"`, items `"text" NULL exec "<command>"`. |

The Sugar-side half is the **"Switch to Desktop"** control-panel section
(`patches/ask/sugar3-0013-…`, under ask): same choice file, opposite
direction, ended through the session manager. The launcher contract
(write file → next session starts) is covered by
`scripts/test-xweetx-session.sh` (8 checks, PASS under dash and BusyBox ash).

## Activation (the architect's call — same convention as `xo-keymap/`)

E16 resolves menu names through `FindFile(name, Mode.theme.path,
FILE_TYPE_MENU)` (`src/menus-misc.c:385`). For menus (`fprm[2]` in
`src/config.c`: where `"UuEt"`, subdir `"menus"`), the search order is:

1. `<user conf dir>/menus/xweetx.menu` — normally `~/.e16/menus/` (per user)
2. `<user conf dir>/xweetx.menu`
3. `$(ENLIGHTENMENT_ROOT)/menus/xweetx.menu` — the e16 data dir; its value
   in our build to pin at activation
4. `<active theme dir>/xweetx.menu`

…but a found file still does nothing until a menu REFERENCES it. Two routes:

- **(a) System route** — move the INSTALL line in `e16.mk` to put
  `xweetx.menu` in `$(ENLIGHTENMENT_ROOT)/menus/` (system-wide), and add a
  reference line to the root menu of the default theme (or inline the item
  there directly): `"XWEETX" NULL menu "xweetx.menu"` embeds it as a
  submenu, or copy the single item line into the root menu. Which menu file
  the default theme loads is the piece to pin down at activation (theme-
  driven; not established by N23).
- **(b) User route** — drop the file into the `olpc` user's `~/.e16/menus/`
  (first-boot wiring) and reference it the same way.

Naming note: SPEC §9 calls the desktop-side entry **"Switch to XWEETX"**;
WP-10 and TASKS D51 call it **"Back to Sugar"**. The label follows D51/WP-10
(newer); rename in `xweetx.menu` if the architect prefers the SPEC string.

## Status

- Drafted 2026-12-18 (D51). Helper + fragment format verified against e16
  1.0.32 sources; NOT built into any image yet (the scratch flavour has not
  been rebuilt since this landed — the hook rides the next `v02chate16`
  build, if one happens).
- The full round trip (Sugar → E16 → Sugar, no reboot) is WP-10's acceptance
  and needs the card lane or a `v02chate16` VM; the Sugar half's
  "section loads + writes the file" is covered headless
  (`workshop/reports/d51-evidence/`, D33 precedent).