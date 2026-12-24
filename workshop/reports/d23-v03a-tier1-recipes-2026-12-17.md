# D23 — v0.3 Tier-1 activity wave: recipes, fragment, conformance

Run: cron 2026-12-17 ~19:00 PST (Instruction 44; mailbox quiet, `check-mailbox.sh 44` rc=1).
Board: `workshop/TASKS.md` row **D23** (P3 DESK) — "package recipes for the 11 (Speak core-only)
in a new `board/common/sugar-v03a.fragment` that includes v02chat; v0.1 fragments untouched;
D6's conformance suite on each source tree". Sources: D11 report §4 Tier 1
(`workshop/reports/d11-activity-survey-v03-2026-12-16.md`), architect A-85 Q1/Q2 + A-87.

**Verdict: ten of the eleven Tier-1 activities are packaged, audited and staged. Physics is
deliberately NOT packaged — Q-D23-1 (§5): its tree hard-imports pygame and Box2D, neither of
which is in the image or in buildroot; D11's S-rating missed pure-Python-package imports.
~~The architect's ruling decides whether Physics joins the wave or stays out.~~
**RULED by A-109 (2026-12-18): Physics is PARKED, not packaged** — pygame + Box2D for one
activity is too much weight for a 256 MB XO-1; option (1) below stands as the outcome, and
the D11 report now reads "Tier 1 minus Physics" (amendment note at its top).**

---

## §1 What was delivered

| Artifact | Where |
|---|---|
| 10 package recipes (Config.in + .mk + .hash each) | `package/sugar-activity-{speak,record,log,measure,imageviewer,portfolio,abacus,pippy,chart,clock}/` |
| Root Config.in wiring (10 `source` lines inside "Sugar activities (modern)") | `Config.in` |
| New flavour fragment (v02chat VERBATIM + 10-symbol delta) | `board/common/sugar-v03a.fragment` (283 lines) |
| build.sh wiring: usage, header doc, 7 probe conditions, bundle-presence probe, no-SD-image case | `tools/build.sh` (`bash -n` clean) |
| 10 git4 archives staged on smarty | `smarty:~/Build/Apps/buildroot/dl/sugar-activity-*/` (full sha256 verified against the .hash files — §2) |
| Conformance: selftest ALL PASS + 12/12 bundles PASS | `tools/test-activity-conformance.py` (§7) |

Untouched, as the row requires: every v0.1 fragment, every shipped flavour's fragment,
`xo1_defconfig`, the card, `.152`, luthic.

## §2 Method: pinned refs, archive generation, hash proof

**Pinned refs = the latest upstream tag per repo** (the repo-wide convention: all nine
existing activity recipes pin tags; `sugar-activity-read.mk` documents why — the bundle's
`activity_version` must match a release). D11 measured master (2026-06); **every tag tree was
re-audited here** (§3) — all clean. Tag dates come from `git ls-remote --tags` sorted with
`sort -V` (lexicographic `tail` mis-orders v64/v65/v7-style tags — first-pass error corrected).

**Archives were generated with buildroot's own git backend** (`support/download/git`, format
version `-git4`, invoked with the wrapper's exact option set), not a hand-rolled tarball:

- **Method proof**: re-deriving `sugar-activity-calculate-v47` from scratch on the Pi
  reproduces its recorded hash **exactly** — `bb6361f96c01493350584ae166df950f27c9baea76643d150f3d25bead79b738`
  (the same cross-check `sugar-activity-terminal.hash` documents). The Pi and smarty tar
  pipelines are bit-compatible, as the write/terminal hash comments established.
- Each `.hash` records: generator, tag, tag commit + date, the method proof, and the staging
  location — following the `sugar-activity-write.hash` precedent.
- **Staging**: smarty cannot reach GitHub, so all ten archives are staged in
  `$(DL_DIR)/sugar-activity-<name>/` (same layout read/write/calculate use). Verified remotely:
  **all 10 remote sha256 sums match the repo `.hash` files exactly** (script:
  `d23_verify_hashes.py`, scratch copy; total staged ≈ 5.3 MB).

| Activity | Repo | Tag | Commit | Tag date | Tree | Archive |
|---|---|---|---|---|---|---|
| Speak | sugarlabs/speak | v59 | d804dcb | 2020-02-21 | 19M raw / **1.6M core** (bot/ dropped) | 2.8M |
| Record | sugarlabs/record-activity | v201 | 0eb3684 | 2020-02-08 | 764K | 88K |
| Log | sugarlabs/log-activity | v42 | 0c45118 | 2020-03-19 | 628K | 248K |
| Measure | sugarlabs/Measure | v103 | 2788130 | 2020-02-13 | 1.2M | 280K |
| ImageViewer | sugarlabs/imageviewer-activity | v65 | fcd919b | 2019-09-18 | 716K | 288K |
| Portfolio | sugarlabs/portfolio-activity | v52 | 97fb543 | 2020-02-11 | 736K | 200K |
| Abacus | sugarlabs/activity-abacus | v62 | 64ae19e | 2022-11-30 | 1.1M | 464K |
| Pippy | sugarlabs/Pippy | v76 | d172c91 | 2023-07-05 | 1.6M | 240K |
| Chart | sugarlabs/chart | v13 | ad24e24 | 2019-10-24 | 1.2M | 348K |
| Clock | sugarlabs/clock-activity | v22.1 | 277b237 | 2020-02-17 | 1.6M | 328K |
| *(Physics — held, §5)* | sugarlabs/physics | v36 | bd7378b | 2025-09-25 | 1.9M | *not staged* |

Speak's 1.6M core matches D11's independent measurement (1,867 KB working tree) — the
core-only split is confirmed, not assumed.

## §3 Per-activity audit (tag trees, re-run of D11's checks)

Every tree: `exec = sugar-activity3` (the only live launcher class — conformance C11),
**0 py2-marker files** (print-statement / has_key / iteritems / itervalues / old-style-except
scan across all *.py), 0 C files, 0 prebuilt .so, no submodules, no git-LFS pointers, D6
conformance PASS (§7). Dependency coverage against the built v02chat target tree (D11 §2):

| Activity | bundle_id | License | Runtime deps → image coverage |
|---|---|---|---|
| Speak | vu.lux.olpc.Speak | GPL-3.0+ | espeak-ng binary (BR2_PACKAGE_ESPEAK_NG, B2 voice) ✓, Gst ✓, dbus ✓, aiml/ engine vendored ✓ |
| Record | org.laptop.RecordActivity | MIT; GPLv2+ | Gst ✓ (aplay ✓; convert optional-absent) |
| Log | org.laptop.Log | MIT; GPLv2+ | baseline Gtk/Gdk/Gio/GLib/Pango ✓ |
| Measure | org.laptop.MeasureActivity | GPL-2.0+ | Gst mic capture ✓ (ALSA plugin in v02chat fragment ✓) |
| ImageViewer | org.laptop.ImageViewerActivity | GPL-2.0+; GPLv3+ | baseline ✓; SugarGestures ships with sugar-toolkit-gtk3 (src/sugar3/event-controller/, verified in the built tree) ✓; TelepathyGLib via v02 stack ✓ |
| Portfolio | org.sugarlabs.PortfolioActivity | GPL-3.0+; MIT; LGPL-2.1+; GPLv2+ | Gst ✓, PangoCairo via pycairo ✓ (aplay/arecord/convert optional) |
| Abacus | org.sugarlabs.AbacusActivity | GPL-3.0+ | Gdk/Gtk/GdkPixbuf/Pango/PangoCairo ✓ (convert optional) |
| Pippy | org.laptop.Pippy | GPL-2.0+; GPLv3+; LGPL-2.1+ | **Vte** (activity.py:33 top-level) ✓ BR2_PACKAGE_VTE; **GtkSource** ✓ BR2_PACKAGE_GTKSOURCEVIEW3 — both declared in the recipe |
| Chart | org.sugarlabs.SimpleGraph | GPL-3.0+; GPLv2+ | Gdk/Gio/GObject/Gtk + bundled sugarpycha ✓ |
| Clock | tv.alterna.Clock | Public Domain; GPL-3.0+ | Gst ✓; Rsvg via librsvg-legacy (selected by sugar-toolkit-gtk3's Config.in) ✓; convert optional |

Recipe DEPENDENCIES follow the turtleart precedent (hard runtime deps declared: `gstreamer1
gst1-plugins-base` for the five Gst users, `espeak-ng` for Speak, `gtksourceview3 vte` for
Pippy — note **gtksourceview3**, our external package, not buildroot's `gtksourceview`;
caught and fixed before commit). Telepathy/collab deps stay fragment-level, as for Calculate.
One naming detail: ImageViewer's `activity.info` name is "Image Viewer" (a space);
`olpc-install-activity.sh` strips spaces → `ImageViewer.activity` (the build.sh bundle probe
uses exactly these names).

## §4 Speak core-only (A-85 Q2) — implementation and residual

`bot/` holds the optional AIML chatterbot brains: alice.brn 6.6M + alice/ 5.6M +
alisochka.brn 1.9M + alisochka/ 1.9M + sara.brn ~0.4M + sara/ ≈ **17 MB of the 19 MB tree**.
The Speak recipe overrides `SUGAR_ACTIVITY_SPEAK_INSTALL_TARGET_CMDS` (paint precedent):
`rm -rf $(@D)/bot` before `$(OLPC_ACTIVITY_INSTALL_TARGET_CMDS)`. The shipped bundle is the
TTS face (~1.6M source tree; smaller after the installer drops po/tests/screenshots).
`brain.py` + `aiml/` (220K) stay — `activity.py:80` imports brain at top level, and brain.py
imports `aiml.Kernel` + `voice` at top level; neither touches bot/ at import time, so the
activity launches cleanly without it.

**Residual, recorded for the architect**: activity.py keeps the robot-mode toolbar button and
`brain.BOTS` still names the removed brains; selecting a voice makes `brain.load()` fail on
the missing file — an exception inside the activity's own process (PyGObject prints it; the
main loop and the TTS face survive). On an XO-1 under memory pressure brain.py already sets
the English brain to None gracefully. If the architect wants robot mode actually live, the
options are: ship the two small brains (sara.brn + alisochka.brn, 2.3 MB total), or patch the
UI to hide the mode (a Sugar-source change — rule 12). **Not decided here; the ruling as
given (core-only) is what ships.** The build.sh v03a probe fails the build if `bot/` ever
reappears in the installed tree (core-only violation check).

## §5 Physics — Q-D23-1 (the one Tier-1 activity that is not S-effort)

D11 §3 rated Physics **S** ("nothing beyond baseline"). That rating is wrong, and the miss is
methodological: D11's scan looked at GI typelibs and external binaries, not
third-party *Python-package* imports. At the pinned tag (v36) — and still at master (checked
`git show origin/master:physics.py`) — `physics.py` does at top level:

```python
import pygame
from pygame.locals import MOUSEBUTTONUP
import Box2D as box2d
```

The repo even ships an `install-pybox2d` helper (upstream expects pybox2d installed
separately). Neither dependency exists anywhere reachable: **no pygame package and no
Box2D package in buildroot mainline or in our external tree** (verified: `package/` listing
+ grep), and the v02chat image has neither. Packaging them means a new C/C++ dependency
chain (Box2D library + SWIG-generated python bindings + pygame's SDL stack) — M/L effort and
an image change, i.e. rule 12 territory, not a P3 desk wave.

**Options for the architect** (question queued in HERMES-STATUS.md):
1. **Drop Physics from the v0.3 wave** (this run's default; the wave ships ten activities,
   and the evidence base for "eleven" is corrected here).
2. Approve a new workpackage for the pygame+Box2D chain (real build work; estimate M/L,
   several runs, new packages in the image).
3. Something else (e.g. an upstream port that drops the pygame dependency — no evidence one
   exists).

Until ruled, `board/common/sugar-v03a.fragment` and the recipes carry Physics as deliberately
absent (comments in Config.in, build.sh header, and the fragment header all say why). No
archive was staged for it. Jukebox (Tier 1b) also stays out, per D11's gate (one-boot card
verification; card lane frozen per A-96).

## §6 Fragment + build.sh wiring (v03a)

`board/common/sugar-v03a.fragment` follows the v02chate16 lineage pattern: a delta header
(what/why/provenance + the "# BR2_" prose warning) then **sugar-v02chat.fragment verbatim**
(diff-verified byte-identical below the marker; the fragment itself passes build.sh's
survival-gate formatting rules; no delta symbol collides with v02chat — script-checked).
Delta: the ten `BR2_PACKAGE_SUGAR_ACTIVITY_*=y` lines. `BR2_PACKAGE_SUGAR_TOOLKIT_GTK3=y`
(the shared `depends on`) rides v02chat line 59.

`tools/build.sh` (`bash -n` clean):
- usage line + header doc block gain `v03a`;
- the import/sqlite, terminal-stack, read-stack, write-stack, gabble/chat-stack, ssl and
  kernel-config conditions all gain `v03a` (v03a carries the full v02chat stack incl.
  Terminal/Read/Write activities — every inherited probe must run);
- **new v03a-only probe**: all ten `*.activity` directories present under
  `target/usr/share/sugar/activities/` + `Speak.activity/bot` absent (exit 6 on violation);
- sdimage case: `v03a) echo "no SD image ..."` (scratch flavour, like v02chate16/v02zy —
  N22's milestone is check-elf PASS + the bundles, not a card image).

The zygote-static probe (v02zy-only) correctly does NOT run for v03a.

## §7 Conformance (D6 suite, WP-12)

- `--selftest`: **ALL PASS** (17/17 controls, unchanged tool).
- All 12 trees (the 11 Tier-1 + calculate as control) at their pinned refs:
  **12 pass, 0 with warnings, 0 failed** (`--json` artifact in scratch:
  `d23/conformance.json`). This satisfies the row's "D6's conformance suite on each source
  tree" for all eleven, including held Physics (its bundle format is fine; it's the runtime
  deps that fail — §5).

## §8 What N22 inherits, and the space note

N22 (build v03a on smarty) is unblocked by this row, with two gates before it starts:
1. **Mirror sync** — smarty's mirror (`~/Build/Apps/xweetx`) does not have these files yet;
   the standard pre-build bundle-mirror step brings them over (and retires the benign
   `fd120dd` divergence, per the N27/N28 record).
2. **Space** — smarty `/home` is at **98% (25G avail), re-verified this run** (28 sdimage
   dirs still present; the owner's N27 deletion has not run yet). A FRESH build's mid-build
   peak trips the 95%-full watch at this headroom (the N28 finding), so **N27's owner-side
   deletion now gates both N28 and N22**. After it: verify exactly 7 sdimage dirs remain
   (A-107's list incl. `sdimage-v02cy-fd404f6c`), record df, then build.

Build command when gated open: `tools/build.sh v03a` on smarty (tmux, DEDICATED rules per
workshop/SMARTY.md as usual). Milestone: check-elf PASS + the ten bundles + all probes green.
No SD image, no card, no shipped-flavour change.

---
*Artifacts: recipes/fragment/wiring committed with this report; archives on smarty (§2);
scratch tooling (generator, probers, hash verifier) under ~/.hermes/cache/scratch/d23*
*(pruned with scratch after 24h — the committed .hash files are the durable record).*
