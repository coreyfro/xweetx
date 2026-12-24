# D33 — mono-mode switch for the display palette (A-108)

Date: 2026-12-17 (cron-2030). Task: `workshop/TASKS.md` row D33 — "v0.2 candidate: a
mono-mode switch (D27 F4) in the Frame's display palette, writing
`/sys/devices/platform/dcon/monochrome` (S12 makes it group video), shown only when
that node exists; patch under `patches/ask/`, headless test against a fake sysfs
tree, no image change before v0.1."

## Verdict

**D33 DONE — ask patch delivered and headless-tested.**
`patches/ask/sugar3-0011-mono-mode-switch-in-the-display-palette.patch` (targets
sugar3 0.122 `extensions/deviceicon/display.py`, the "My Display" palette of the
Frame's display icon — D27 link 7). 9/9 headless cases pass against a fake sysfs
tree; the pristine v0.122 file fails the rig (T0), so the tests are meaningful.
No image change: `patches/ask/` is not in `BR2_GLOBAL_PATCH_DIR` (xo1/xo4 defconfigs
point at `patches/global`; the v02zy fragment adds `patches/perf` — neither names
`ask/`).

## What the patch does

- A "Mono mode" row (icon + label + `Gtk.Switch`) in `DisplayPalette`, added only
  when `/sys/devices/platform/dcon/monochrome` exists — same exists-gate pattern as
  the touchpad device icon (`extensions/deviceicon/touchpad.py`) and the brightness
  slider ("only add this widget if device available"). XO-4 (no DCON mono node) and
  any board without the node never see the row.
- Toggling writes `1`/`0` to the node (the driver's store is `kstrtobool`, show is
  `%d` — `package/olpc-dcon/src/olpc_dcon.c` lines 325–348). A failed write logs a
  warning and re-syncs the switch from the node instead of raising or lying about
  the state (same spirit as brightness patch 0002's no-pkexec fallback).
- The palette re-syncs the switch on every popup (`__popup_cb`), so a change made
  over serial/SSH — the D27 F4 manual procedure — is reflected the next time the
  owner opens the palette.
- `XO_SYSFS` overrides the sysfs root — the convention `S12dcon-access` already
  uses (`SYS=${XO_SYSFS:-/sys}`) — which is what makes the fake-tree headless test
  possible. Production behaviour is unchanged (variable unset → `/sys`).

## Design decisions (Hermes's per §5 step 3; rationale inline)

1. **Pattern: touchpad.py, not a new model class.** The touchpad device icon is
   the in-tree precedent for a sysfs-backed device-palette control: module-level
   node path, `os.path.exists` gate, small read/write helpers that log instead of
   raising. A `jarabe/model/` class (brightness-style GObject + GSettings) would
   be more structure than a single-palette control needs; if mono ever grows other
   consumers (keys, automation), promoting it to a model is then easy.
2. **No persistence across reboots.** Brightness persists via GSettings
   `org.sugarlabs.screen`; mono does not in this draft — the driver preserves
   firmware register state at probe, and persistence is a v0.2 design call
   (Q-D33-1 below). Minimal diff for an ask patch.
3. **Icon: `brightness-100`.** sugar3-artwork 0.122's device icon set has no
   mono/contrast/sun icon (verified against the built tree on smarty);
   `brightness-100` is the display icon the palette already ships and uses.
4. **Label: "Mono mode"** (translatable via `_()`); SPEC §5 calls the feature
   "sunlight mono mode" — wording is a one-line change if the architect prefers.
5. **Numbering: 0011.** Next free number after the global series 0001–0010 (no
   `0011` reference exists anywhere in the repo); if accepted, the patch moves to
   `patches/global/sugar3/` exactly like 0010 did under A-106.
6. **Upstream-Status: Pending.** The switch is generic Sugar value (any XO-1 with
   the node); a candidate for sugarlabs/sugar. Per the D31 convention the owner
   sends upstream drafts; nothing is sent by Hermes.

## Verification (evidence: `workshop/reports/d33-evidence/`)

| Check | Result |
|---|---|
| Source pin | v0.122 tarball sha256 `f3128a5b…e0fc24` = `package/sugar3/sugar3.hash` pin |
| Applies to pristine v0.122 | `patch -p1` clean on a fresh extraction; result **byte-identical** (`cmp`) to the tested file. (`git apply --check` also clean inside a git repo; note the D19 pitfall — plain `git apply` outside a repo under `/home/skorpin` silently no-ops with rc=0 because `~` holds a `.git`; use `patch -p1` there.) |
| Headless suite (fake sysfs tree, stubbed sugar3/jarabe, Xvfb + python3-gi/GTK3 on the Pi) | **9/9 PASS** — T1 no node + no backlight: builds, no switch; T8 no node + backlight: brightness only; T2 node `0`: switch added after brightness, starts off, construction writes nothing; T3 toggle on → node `1`; T4 toggle off → node `0`; T5 node `1`: starts on, no write-back; T6 external change + popup: reflected, no write; T7 unwritable node: warning logged, switch reverts, no raise; T9 `XO_SYSFS` unset: default `/sys` root, graceful absence |
| Rig sanity | Same harness on the pristine v0.122 file: no `MonoSwitchWidget` (T0) — a green suite cannot be an artefact of the stubs |
| Syntax | `py_compile` clean |
| Image impact | None — `patches/ask/` wired into no build (see Verdict) |

Re-run: `xvfb-run -a python3 workshop/reports/d33-evidence/test-d33-mono.py <display.py>`
(point at a patched or pristine `extensions/deviceicon/display.py`).

## Questions for the architect

- **Q-D33-1 — persistence:** should mono mode survive a reboot (GSettings like
  brightness, or driver-side default)? The draft does not persist; the switch
  always mirrors hardware state. v0.2 call; does not block the ask patch.
- Wording: "Mono mode" vs "Sunlight mono" (SPEC §5) — one line either way.

Standing: Q-X8-2 (record only); Q-D23-1 (Physics packaging — A-108 did not
address it; options in `workshop/reports/d23-v03a-tier1-recipes-2026-12-17.md` §5).

## Notes for later runs

- If the architect accepts the patch, move it to `patches/global/sugar3/` and
  renumber to the series convention (`0011-Add-a-mono-mode-switch-…`), then it
  rides the next build via `BR2_GLOBAL_PATCH_DIR` — never a respin by itself
  (A-106 §2 rule for 0010 applies).
- On-card verification (when a card lane is open): the D27 F4 procedure still
  works alongside the new switch; the switch should reflect a serial toggle after
  the next palette popup.