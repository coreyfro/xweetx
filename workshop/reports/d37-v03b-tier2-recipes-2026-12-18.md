# D37 — v0.3 Tier-2 activity wave: audit, one packaged (Labyrinth), two flagged

Run: cron 2026-12-18, spanning two scheduled runs — started ~15:01 PST (cron-1500: refs
surveyed, trees cloned, audit + port patch) and finished ~16:00–16:45 PST (cron-1600: this
report, build.sh wiring, and an independent re-verification of every claim from scratch —
the cron-1500 run was interrupted before it could commit). Mailbox quiet
(`check-mailbox.sh 44` rc=1 at both runs).
Board: `workshop/TASKS.md` row **D37** (P3 DESK) — "v0.3 Tier 2 (D11: Distance, Labyrinth, ...):
recipes in a new `sugar-v03b.fragment` that includes v03a, same audit and D6 conformance as
D23; flag any with D23-style hidden imports (pygame, Box2D) instead of packaging them".
Sources: D11 report §4 Tier 2 (`workshop/reports/d11-activity-survey-v03-2026-12-16.md`), architect
A-109; order per A-116 (D47 → D48 → D37; D47, D48 and the P1 data-loss fix D49 all done).

**Verdict: one of the three Tier-2 candidates is packaged — Labyrinth. Two are FLAGGED for
the architect, not packaged: Distance (Q-D37-1: hard `numpy` import on the launch path +
the py2-only `thread` module) and TamTam (Q-D37-2: a four-component gtk2/pygtk suite on a
GTK3-only image — a faithful port is a design decision, Rule 12). Not runtime-verified:
the card lane is frozen (A-96) and the v03b build is gated on the N27 space recovery.**

---

## §1 What was delivered

| Artifact | Where |
|---|---|
| 1 package recipe (Config.in + .mk + .hash) + py3 port patch | `package/sugar-activity-labyrinth/` |
| Root Config.in wiring (1 `source` line inside "Sugar activities (modern)") | `Config.in` |
| New flavour fragment (v03a VERBATIM + documentation header) | `board/common/sugar-v03b.fragment` |
| build.sh wiring: usage, header doc, 7 probe conditions, bundle-presence probe (+Labyrinth), no-SD-image case | `tools/build.sh` (`bash -n` clean) |
| git4 archive staged on smarty | `smarty:~/Build/Apps/buildroot/dl/sugar-activity-labyrinth/` (remote sha256 verified against the `.hash` — §2) |
| Conformance: selftest ALL PASS + patched tree PASS (1 bundle, 0 warnings) | `tools/test-activity-conformance.py` (§7) |

Untouched, as the row requires: every v0.1 fragment, the shipped flavours' fragments,
`xo1_defconfig`, the card, `.152`, luthic. The card lane stays untouched (A-96).

## §2 Method: pinned refs, archive generation, hash proof

**Pinned refs** (surveyed at cron-1500, `git ls-remote --tags | sort -V`):

| Activity | Repo | Pin | Commit | Date | Note |
|---|---|---|---|---|---|
| Distance | sugarlabs/distance | tag **v36** | `d2f370f` | — | flagged, not packaged (§4) |
| TamTam | sugarlabs/tamtam | tag **v66** | `b043dcf` | — | flagged, not packaged (§5); master `c77943da` also cloned for comparison |
| Labyrinth | sugarlabs/labyrinth-activity | **master** | `d8ce4dd4b2b1c57c14cff8583bcd6dc6d58d8133` | 2020-01-06 | **ZERO upstream tags** (`ls-remote --tags` count 0) — the repo-wide tag-pin convention cannot apply; master-commit pin documented in the `.mk` (deviation) |

The full SHA was re-verified with `git rev-parse` after an earlier transcription slip was
caught by the backend's own rev-parse check (recorded in the `.hash` header).

**Archive**: generated with buildroot's own git backend (`support/download/git`, format
version `-git4`), the same method the D23 wave PROVED by re-deriving calculate-v47's
recorded hash exactly. Staged because smarty cannot reach GitHub. Verified remotely this
run:

- local: `a68e71b428a4dfd6abb9787584a52912496abb5172a9e94ae8d31288c7cdae1c`
  (`d37-dl/sugar-activity-labyrinth-d8ce4dd…-git4.tar.gz`, 262,886 bytes)
- smarty: `~/Build/Apps/buildroot/dl/sugar-activity-labyrinth/` — **remote sha256 matches
  the repo `.hash` file exactly** (checked at cron-1600).

## §3 Per-activity audit (fresh re-run at cron-1600)

Heuristics mirror D11's analyzer (`workshop/reports/d11-activity-survey-2026-12-16-data/analyze.py`);
script: `d37_audit.py` (scratch), over fresh clones in `d37-trees/` (Labyrinth audited at
the pristine `d8ce4dd` extraction of the staged archive). Full JSON output:
`d37-audit-output.txt` (scratch).

| | Distance v36 | Labyrinth `d8ce4dd` | TamTam v66 | TamTam master (ref) |
|---|---|---|---|---|
| .py files / tree | 6 / 1.6 MB | 22 / 1.9 MB | 89 / **76 MB** | 87 / 23.5 MB |
| py2-marker files | 3 (`import thread`, print, xrange) | **16** (print, except-comma, has_key, basestring …) | **48** | 49 |
| hidden imports | **arange.py → `numpy`** | none | none | none |
| gtk2/pygtk imports | 0 | 0 | **46 files** | 17 files |
| old sugar (0.96 API) | 0 | 0 | **19 files** | 5 files |
| sugar3 / gi.repository | 3 / 4 | **4 / 18** | 0 / 0 | 14 / 30 |
| exec line | `sugar-activity` (dead launcher, D11 F4) | `sugar-activity` (same) | templated `%(component_name)s` | templated |
| external bins | aplay | *none real* (see §6) | convert, gst-launch | convert, gst-launch |

D11's preliminary ratings (Distance M, Labyrinth L, TamTam L) hold up, with one correction
recorded in §4: D11's analyzer never scanned pure-Python package imports, so Distance's M
missed the numpy hard dependency — the same blind spot Q-D23-1 (Physics) exposed.

## §4 Distance — Q-D37-1 (flagged, NOT packaged)

> **RULED by A-118 (2026-12-19 ~00:55 UTC): PARKED like Physics** (it also
> needs two XOs and audio). Correction from the architect: Buildroot does
> have numpy (`BR2_PACKAGE_PYTHON_NUMPY`) — the reason is weight, not
> availability. Recorded in `workshop/reports/d11-activity-survey-v03-2026-12-16.md`
> §4 Tier-2 as well.

Two launch-path blockers, both verified in the v36 tree:

1. **Hard `import numpy` on the launch path**: `arange.py:17` (`import numpy as num`), and
   `activity.py:50` imports `arange` at module level. numpy is not in the image and not in
   buildroot's modern stack. This is the heavy-dep class A-109 parked Physics for
   (Q-D23-1 ruling: too much weight for a 256 MB XO-1).
2. **The py2-only `thread` module**: `activity.py:44` (`import thread`), 5 call sites
   (`thread.start_new_thread` at lines 171, 210, 379, 443, 468). Py3 rename to `_thread` is
   mechanical — but it does nothing about (1), which gates everything.

Plus the dead `sugar-activity` exec launcher (D11 F4), fixable like Labyrinth's.

**Options for the architect**: (1) PARK Distance like Physics (A-109's Q-D23-1 precedent —
consistent, recommended); (2) add numpy to the image for one activity (a cost call on the
256 MB target; the D23 report §5 options carry over verbatim). Not Hermes's to decide
(Rule 12: image change).

## §5 TamTam — Q-D37-2 (flagged, NOT packaged)

> **RULED by A-118 (2026-12-19 ~00:55 UTC): OUT.** A GTK2 suite on a
> GTK3-only image means porting four programs — not v0.3 work. Recorded in
> `workshop/reports/d11-activity-survey-v03-2026-12-16.md` §4 Tier-2 as well.

The largest and least mechanical of the three:

- **Four-component suite** (Jam / Mini / Edit / SynthLab) with a templated
  `activity/activity.info` (`exec = sugar-activity %(component_name)s.%(component_name)s -s`)
  — packaging it means deciding how the templating maps onto one buildroot package.
- **v66 is a full gtk2/pygtk codebase**: 46 files import gtk2/pygtk, 19 still speak the old
  sugar 0.96 API, 48 py2-marker files, zero sugar3 — on a GTK3-only image (LIBGTK2 is off in
  the modern stack). That is a rewrite-scale port, not Labyrinth's mechanical one.
- **Master (c77943da) is only partially migrated**: 14 sugar3 / 30 gi.repository files, but
  still 17 gtk2-import files, 49 py2-marker files, 5 old-sugar files — and its tree is 3.2×
  smaller than v66's (76 MB → 23.5 MB), i.e. upstream is mid-cleanup, not mid-port.
- External deps: `gst-launch` (audio synthesis) + `convert` — neither is wired for this
  stack today.

A faithful port is a **design decision (Rule 12)**: component templating, a GTK2→GTK3
rewrite, and an audio-stack choice. Recommendation: keep TamTam out of v03b; if the
architect wants it, it belongs in its own wave with a port plan, not squeezed into the
Tier-2 recipe pass.

## §6 Labyrinth — the packaged one

**Why it packages**: already on sugar3 + GI3 (4 + 18 files) with no hidden imports and no
gtk2; its genuine py2 core (16 marker files — D11 F5 confirmed: `print` statements,
`except X, e`, `.has_key`, `basestring` in `src/*.py`) is mechanical to port; 1.9 MB tree;
single activity, single bundle.

**Port patch** (`package/sugar-activity-labyrinth/0001-port-to-python3-drop-dead-GConf-imports.patch`,
auto-applied by buildroot): print statements, except-comma, has_key, basestring, the
never-imported `string.join` (broken even on py2), `sha` → `hashlib.sha1`, reduce import,
`file()` → `open()`, `cStringIO` → `io.BytesIO` in the tarball layer, the dead
`from gi.repository import GConf` imports removed (the name is unused and the image ships no
GConf-2.0.typelib), and the `activity.info` exec line `sugar-activity` → `sugar-activity3`
(the py2 launcher is dead on this image line, D11 F4).

**Re-verified from scratch at cron-1600** (not taken on trust from cron-1500):

- fresh extraction of the staged git4 archive + `patch -p1` (dry-run then real): **clean**,
  15 files touched, no rejects;
- `python3 -m compileall` over `src/`, `port/`, root modules, setup.py: **clean**;
- py2-marker re-scan of the patched tree: **empty**;
- patched tree `diff -r` against the tree the port commit was developed on
  (`d37-trees/labyrinth` @ 7161fd9): **byte-identical** — the committed recipe reproduces
  the verified tree exactly;
- D6 conformance (§7): **PASS**.

**Runtime deps**: every GI namespace it imports (Gtk, Gdk, Pango, GObject, GdkPixbuf,
PangoCairo, Gio) is in the v02 base image; cairo ← pycairo (already enabled twice in the
inherited v02chat body); **no external binaries** — the lone `convert` hit in the pristine
tree is a comment (`port/tarball.py:82 "# convert for tar"`; D11's "convert optional" note
does not reproduce — no `subprocess`/`os.system`/`popen` anywhere in the tree). One new
fragment symbol: `BR2_PACKAGE_SUGAR_ACTIVITY_LABYRINTH=y`.

**NOT runtime-verified**: card lane frozen (A-96); first boot/launch check belongs to the
v03b build (§8).

## §7 Conformance (D6 suite, WP-12)

- `tools/test-activity-conformance.py --selftest`: **ALL PASS**.
- Patched tree: **PASS — 1 bundle, 0 warnings, 0 failed**.
- Pristine archive extraction: **PASS with exactly the two expected C11 warnings** (exec
  says py2 while sugar3 imports outnumber sugar imports; exec uses the dead `sugar-activity`
  launcher) — the two the port patch fixes, confirming the patch targets the real defects
  and nothing else.

## §8 Fragment + build.sh wiring (v03b)

- **Fragment** `board/common/sugar-v03b.fragment`: v03a **VERBATIM** — containment-checked
  programmatically at cron-1600 (the full v03a text occurs as a substring of v03b; the delta
  is a 60-line documentation header only, nothing after the v03a block). One new symbol
  (`BR2_PACKAGE_SUGAR_ACTIVITY_LABYRINTH=y`) rides the root Config.in wiring, matching how
  the v03a wave carries its ten symbols.
- **build.sh**: usage line, header doc block, the 7 probe-condition lists (shared import,
  terminal/read/write stacks, chat/zygote, ssl, kernel — all inherit v03b since the fragment
  inherits their stacks), the bundle-presence probe extended to **eleven bundles** (ten
  Tier-1 + Labyrinth; Speak core-only check unchanged), and a no-SD-image case
  (`bash -n` clean).

## §9 What a v03b build inherits, and the space note

If/when the architect clears it (and after the Q-D37 rulings, in case they grow the wave):

1. Mirror-sync smarty (the recipes + fragment + build.sh are Pi-only until then — the
   standard bundle mirror, `workshop/SMARTY.md`).
2. **Space gate**: smarty /home is at 98 % (~25 G free, re-verified at cron-1600); N27's
   owner-side deletion gates this too (the N22 finding: a FRESH peak trips the 95 % watch at
   this headroom).
3. `tools/build.sh v03b` — milestone: check-elf PASS + the eleven bundles under
   `target/usr/share/sugar/activities` (incl. `Labyrinth.activity`); no SD image from a
   scratch flavour.

No new TASKS row was invented for the build (the v03a pattern gives the architect that row —
N22 — after a ruling); D37 flips to done on the recipe/audit/conformance deliverable above.

## For the architect

- **Q-D37-1 (Distance)**: park like Physics (A-109's Q-D23-1 precedent — recommended), or
  rule on adding numpy to the image for it?
- **Q-D37-2 (TamTam)**: confirm it stays out (a faithful port is a Rule-12 design decision:
  component templating + GTK2→GTK3 rewrite + audio stack), or open a dedicated wave with a
  port plan?
- If both stay out, v03b ships as one new activity (Labyrinth) on v03a — confirm the wave
  sizing is acceptable before the build row is opened.
