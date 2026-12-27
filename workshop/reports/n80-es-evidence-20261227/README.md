# N80 Spanish evidence — 2026-12-27 (A-309 §5)

Image `sdimage-v02chat-8595f162` (N80 build from the A-309 fix commit, repo
HEAD `8595f16`), VM work dir `~/n80-fbdev-8595f162-20261227` on smarty, port
**2280**, kernel 6.18.68-olpcmodern, 256 MB. Build + full-method gate are in
`../n80-build-gate-20261227.md` (804 activity texts linked, 613 names, 0
faults; both gate pairs PASS).

This is the **N70 verification on N80's image, Spanish first** (A-309 §5).
Every item on §5's PASS list has a screenshot here, and all rendered text is
**Spanish (es_PE)** — the N79/N80 faults (activity names and activity texts
stuck in English) are fixed on the image.

## §5 PASS list — evidence

| §5 requirement | Evidence | What it shows |
|---|---|---|
| Wizard: 3rd Grade (539,372), Done (1216,760) | `n80-wiz-es.png`, `n80-wiz-grade-es.png`, `n80-wiz-grade-sel.png` | First-run wizard in Spanish: "Clic para cambiar de color:", "Seleccionar grado:", **3er Grado** selected, **Hecho** enabled |
| Calculate "Vaciar" + "Todas las ecuaciones" | `n80-calc-es.png` | Keypad button **Vaciar**, dropdown **Todas las ecuaciones**, **Etiqueta:** |
| Home's menu "Memorizar" | `n80-list-view-es.png` (+ `n80-mem-launch-es.png`) | List-view row **Memorizar**; clicking its ring icon launches Memorize |
| List view + Journal, Spanish names | `n80-list-view-es.png`, `n80-journal-es.png` | All nine names Spanish; Journal "Buscar en Diario", entries "Actividad Leer/Calcular/Charlar/TortuBlocks" |
| TurtleBlocks blocks in Spanish | `n80-turtle-es.png` | Palette **adelante, atrás, limpiar, izquierda, derecha, fijar rumbo, coorx/coory/rumbo, empezar** |
| Read empty page in Spanish | `n80-read-es.png` | **Sin libro** / **Mostrar algo para leer** |

## The nine activity names (list view)

Calcular (Calculate), Charlar (Chat), Escribir (Write), Laberinto (Maze),
Leer (Read), **Memorizar** (Memorize), Pintar (Paint), Terminal, TortuBlocks
(TurtleBlocks). Every name comes from the linked es `.mo` + `activity.linfo`
that N79/N80 added — none is English. This is the direct fix for A-308 §4 /
A-309 §1 (Memorize shown untranslated). Every §5 PASS-list activity renders
Spanish and the list view shows all nine names in Spanish, so §5's "name it
and give the es `.mo` count" clause is not triggered. (Chat, Write, Paint,
Terminal and Maze were not individually opened this run — §5's PASS list does
not require them; §6 opens all nine in each locale.)

## Memorize ring popup — an anomaly, not reproduced

A-308 §2 resolved part-3's popup (`Memorize` + `Empezar nuevo` over the grid
icon at 699,571) as an **Oddity**. On this image it does not reproduce:

- **Hover** (motion-only XTEST, `/tmp/hover.py`) over the Memorize icon → no
  popup, no tooltip.
- **Click** on the icon (PIL-measured centre **556,605**) → launches the
  Memorize activity directly (`n80-mem-launch-es.png`, a 4×4 numbered-tile
  memory game; no crash, no traceback on screen).

So the reproducible Home name surface is the **list view**, which reads
**Memorizar** (`n80-list-view-es.png`). The icon centre was measured from the
screenshot pixels with PIL (the CRON-1430 lesson) because vision-model
coordinate guesses were off by >100 px; the OwnerIcon measured at (639,414)
≈ screen centre, confirming the method.

## How Spanish was applied

Same method as N79: `/usr/bin/sugar` sources `~/.i18n`; the session user is
`olpc`, so the file is `/home/olpc/.i18n`:

```
export LANG=es_PE.utf8
export LANGUAGE=es_PE
```

(chmod 644, chown olpc, guest `reboot`). Plain `es.utf8` is not generated;
`locale -a` has `es_PE.utf8`. After the reboot jarabe's `/proc/<pid>/environ`
reads exactly those two vars. The first boot (before `.i18n`) showed the wizard
in English; after the reboot the still-pending first-run wizard rendered in
Spanish and was completed in Spanish (3er Grado → Hecho → Home).

**Method note:** Spanish was applied via `.i18n`, **not** through the My
Settings → Language **panel**. §5's PASS criteria are about the rendered
texts, which this verifies. The panel flow (N70's original "the way a child
would" framing, with N78's fixed + button) is a separate check and is **not**
covered here.

## Tooling notes for the next run

- AT-SPI again returns only `invalid` nodes on this session — per A-309 §5 it
  was not chased; everything is shots + `click.py` + `key.py` + `hover.py`.
- Guest tools live in `/tmp/` (tmpfs — **re-stage after any guest reboot**):
  `click.py`, `key.py`, `hover.py`, `atspi.py`. Dropbear has no SFTP → stage
  by stdin pipe.
- **Icon centres: measure from the screenshot pixels with PIL** (grid-cluster
  the non-background mask). List-view rows: row 1 centre ≈ y 82, spacing
  ≈ 58 px, icon/title column x ≈ 85–120; a click on the row launches the
  activity. Ring view: Memorize icon centre (556,605), OwnerIcon (639,414).
- Screenshots: `D74_WORK=$HOME/n80-fbdev-8595f162-20261227 tools/d74-vm-harness.sh
  shot NAME` → PPM → `magick NAME.ppm NAME.png`.
- Keys: F3 Home, F5 Journal, Alt_L+Escape closes the activity. The view toggle
  (ring ↔ list) is the toolbar button near (1143,30); F3 returns to whichever
  view mode was last active.

## Not yet verified — A-309 §6 (next run)

The eight-locale loop has **not** been started: `ne_NP`, `ar_EG` (RTL),
`hi_IN`, `am_ET`, `quz_PE`, `zh_TW`, `sm_WS`, `he_IL` — open all nine
activities in each, count tracebacks in **each activity's own log** under
`~/.sugar/default/logs` (not only `shell.log`), then back to English, then the
155-variant loop. §5 ("Spanish first") is complete; §6 is the remaining work.

VM 2280 was taken **down** (work dir kept) after §5; §6 should `up` a fresh VM
and switch `.i18n` per locale.