# N79 Spanish evidence — 2026-12-27

Image `sdimage-v02chat-cb5c6e54` (N79 build, repo HEAD `cb5c6e5`), VM work dir
`~/n79-fbdev-cb5c6e54-20261227` on smarty, port **2279**, kernel 6.18.68.

## What these two screenshots prove

`wizard-persona-es.png` — first-run setup wizard, persona page, fully Spanish:
heading "Clic para cambiar de color:", avatar, "Atrás" / "Siguiente".

`wizard-grade-es.png` — wizard step 2, "Seleccionar grado:" with the eleven
Spanish grade labels (Preescolar, Jardín de niños, 1er…7mo Grado,
Escuela secundaria, Adulto) + Atrás / Siguiente.

This is picture evidence that the es_PE locale propagates into **Sugar's own
UI** on the new image — not just into activity `.mo` catalogs. The 5e6b5dad
baseline VM had already completed its first-run wizard, so this wizard is new
surface on the fresh N79 image.

## How Spanish was applied on this image

`/usr/bin/sugar` (lines 58–59) sources `~/.i18n` after defaulting
`LANG=en_US.utf8`. Written on the guest:

```
export LANG=es_PE.utf8
export LANGUAGE=es_PE
```

(chmod 644, then guest `reboot`). Plain `es.utf8` is **not** generated in this
image — `locale -a` has `es_PE.utf8`, so es_PE is the correct choice here.
After the reboot, jarabe's `/proc/<pid>/environ` reads exactly those two vars.

## Build gate results (N79)

- `fix-catalogs: 613 activity names` (gate: >200) ✔
- `fix-catalogs: 1039 translations checked, 0 repaired` ✔
- `test-languages: 155 choices, 733 translations, 0 faults` ✔
- `test-settings: 445 time zones, 249 countries, 283 keyboard languages, 0 faults` ✔
- `alt-kernel.sha256` **identical** vs the `5e6b5dad` baseline ✔
- new `rootfs.tar` carries 613 `activity.linfo` + `etc/shadow`; `.pyc` count
  unchanged (1418 — no bytecode dirclean) ✔
- in-image proof: `Memorize.activity/locale/es/activity.linfo` → `name = Memorizar` ✔

## Not yet verified (next run)

- The **rendered** activity name on Home ("Memorizar") — blocked at the
  first-run wizard: AT-SPI dumps return only `invalid` nodes on this session
  (name-based clicking unavailable), there is no skip/close control on the
  wizard, and a vision-guessed click on a grade icon at (635,265) did not
  register a selection (Next stayed disabled). Next approach per the CRON-1430
  lesson: **measure the icon centres from the screenshot pixels with PIL** and
  click those coordinates, then Siguiente through to Done.
- Remaining N70 checks on this image: LIST view, Neighborhood, Journal, nine
  activities, the eight locales, back to English, the 155-locale loop.

## Tooling notes for the next run

- Guest tools live in `/tmp/` (`atspi.py`, `click.py`, `atspi-run.sh`); the
  guest `/tmp` is tmpfs, so **re-stage after any guest reboot**.
- Dropbear has no SFTP — stage by stdin pipe, single-quoting the remote command
  so `$HOME` expands on smarty:
  `ssh smarty 'SSH="ssh … -p 2279 root@127.0.0.1"; $SSH "cat > /tmp/x" < ~/Build/Apps/xweetx/tools/x'`
- Screenshots: `D74_WORK=$HOME/n79-fbdev-cb5c6e54-20261227 tools/d74-vm-harness.sh shot NAME`
  → PPM; convert with **`magick`** (ImageMagick; `pnmtopng`/`convert` are absent).
- Clicks: `DISPLAY=:0 python3 /tmp/click.py X Y`.