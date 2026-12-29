# D110 (b) — language change + "Restart now": session-leftover proof (VM A)

**Run:** 2026-12-29 ~01:00–01:30 PST
**Task:** D110 (b) — after a language change, take "Restart now" once, then run the same
leftover checks as after a plain logout (D110 (a)). Guest A ("Alpha", 169.254.46.1, :2246),
v02next image, on smarty.
**Verdict: PASS** — the restart path leaves nothing behind: the old session is fully torn down,
the fresh Journal opens its index cleanly (0 failures), the language change takes effect, and
Home loads normally.

## What was done (through the real UI, not by hand-editing .i18n)

The task proves the *user-visible* restart path leaves nothing behind, so the change was driven
through Sugar's actual Language control panel:

1. Baseline: Home (English), person tile centred (640,400), `/home/olpc/.i18n` absent,
   jarabe `LANG=en_US.utf8`.
2. **Right-click** (XTEST button 3) the owner tile → BuddyMenu opens. Left-click does NOT open
   it: `EventIcon` emits `activate` on release-in-icon, which launches an `ActivityIcon`, but
   `OwnerIcon` has no activate handler and pops its menu on right-click / invoker toggle
   (read from sugar-toolkit-gtk3 `graphics/{icon,palette,palettewindow}.py`).
3. "My Settings" (688,571) → Control Panel.
4. Language section → language dropdown (chevron 133,205) → **Español** (142,333).
   - This wrote `/home/olpc/.i18n` immediately (`LANG="es_AR.utf8"`, `LANGUAGE="es_AR.utf8"`)
     and showed the inline alert "Changes require restart" (`needs_restart=True`).
   - The palette shows native names ("Español"), not English ("Spanish"): `find "Span"` →
     NO-MATCH, `find "Espa"` → hit. Español resolves to es_AR.utf8 (Argentina).
5. Header Ok (1198,81) → Warning banner with "Cancel changes" / "Restart now".
6. **"Restart now"** (1140,138) clicked at 01:23:59 PST → `get_session_manager().logout()`
   cycle (`jarabe/controlpanel/gui.py:418`, `model/session.py`).

## Post-restart checks — all PASS

| Check | Result |
|---|---|
| Old session PIDs (2423, 2427, 2435, 2478, 2482, 2498) | **all gone** |
| New session | exactly one fresh set: zygote 3189, dbus-run-session 3198, jarabe 3201, mission-control 3239, salut 3244, datastore 3260 |
| MemAvailable | 286716 kB (was 263268 kB pre-restart) |
| `grep -c "Failed to open index"` (recursive, all logs) | **0** — NO-INDEX-FAILS-ANYWHERE |
| New jarabe (3201) environ | `LANG=es_AR.utf8`, `LANGUAGE=es_AR.utf8` — **language change took effect** |
| `.i18n` | `LANG="es_AR.utf8"` / `LANGUAGE="es_AR.utf8"` (persists) |
| Home view | rendered; icons in the normal mixed grey/coloured state, **no spinners, no blanks** |

### Home-icon note

Grey icons are the *normal* appearance of those activities, not corruption: the known-good
baseline (d110b-00, before any change) already shows the same grey icons (calculator, maze,
grid, palette, turtle) beside coloured ones (chat, write). The failure mode D110 guards against
(index locked → rebuild → icons stuck grey with spinners) did not occur: no spinners, 0 index
failures. The ring re-sorting after the restart is consistent with the Calculate activity launched
during testing persisting in the Journal (most-recent ordering) — not data loss.

## Evidence

`workshop/reports/d110-evidence-20261229/`:

- `d110b-00-baseline-home.png` — baseline Home (English)
- `d110b-06-owner-rightclick.png` — BuddyMenu open (right-click)
- `d110b-07-mytsettings.png` — Control Panel
- `d110b-08-language-section.png` — Language section
- `d110b-09-lang-palette.png` — language palette (Español visible)
- `d110b-10-es-selected.png` — Español selected + "Changes require restart"
- `d110b-11-after-ok1.png` — Warning banner + "Restart now"
- `d110b-12-restart-clicked.png` — blank frame (screen darkens mid-logout)
- `d110b-14-home-settled.png` — Home after restart (icons normal)

Command outputs are recorded in the run's HERMES-STATUS.md entry.

## Method notes (for reuse)

- Guest SSH: `ssh -p 2246 -i ~/.ssh/id_ed25519 root@127.0.0.1` (from smarty; root works, `olpc` denied).
- Guest `/tmp` UI tools survive the restart cycle: `atspi.py` (self-discovers the session X/DBus
  env from /proc each run), `xo-xtest.py` (XTEST move/click/key; button 3 = right-click),
  `/tmp/d110b.sh` (runs tools as `olpc` under `DISPLAY=:0`).
- Click pattern: resolve coordinates with `atspi.py find`/`dump` in a fresh process, then fire a
  pure XTEST click in a separate process (a live AT-SPI client can swallow session-wide XTEST).
- Screenshots: QEMU monitor `screendump` via `D74_WORK=~/n46-vm-a ~/d74-vm-harness.sh shot <name>`
  — never send `quit` (it kills the guest).