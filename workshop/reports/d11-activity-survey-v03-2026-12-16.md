# D11 — Activity survey for v0.3 (2026-12-16)

Task: D11 (A-49): "the 30 most-used Sugar Labs activities. For each: Python 3/GTK3
status, its non-Python dependencies, whether our image has them, size, and an
estimated cost to add. Rank by value per MiB." Board row D11, P3 DESK, 2 h budget.
Run: cron-0700 (2026-12-16). Evidence + raw data: `workshop/reports/d11-activity-survey-2026-12-16-data/`.

> **Amendment (A-109, 2026-12-18):** D23's audit found this survey's S-rating for
> **Physics** wrong — its tree hard-imports `pygame` + `Box2D` at top level (pure-Python
> package imports, outside this survey's scan method). The architect ruled Physics
> **PARKED, not packaged** (too much weight for a 256 MB XO-1). Wherever this report says
> "Tier 1", read **"Tier 1 minus Physics"** for the v0.3 wave; the wave that shipped
> (`sugar-v03a.fragment`, D23) carries the other ten. Row 17 and the lists below are left
> as recorded; this note is the ruling. See `workshop/reports/d23-v03a-tier1-recipes-2026-12-17.md` §5.

## 1. Method — how "most used" was chosen, and its limits

There is **no live usage telemetry** for Sugar activities. The old store
(activities.sugarlabs.org) is gone with its download counts; the current store
(sugarlabs.org, v4.activities.sugarlabs.org) publishes no counts or public API
(probed 2026-12-16: home page only, `/api/activities` and `/activities.json`
both 404)[3][5]. What exists, and what this survey uses instead:

1. **The OLPC-AU 13.2.0 primary bundle list** (wiki.sugarlabs.org)[1] — the
   activities that actually shipped to real XO laptops (26 activities). This is
   the strongest available "used" signal: deployment on the fleet.
2. **The OLPC OS 13.2.11 update note** (blog.laptop.org, 2020-01-31)[2] — the
   last official activity update round; activities named there were still
   maintained and shipped (Browse, Calculate, Chat, Maze, Moon, Pippy, Read,
   Terminal, Write).
3. **The sugarlabs GitHub org** (api.github.com/orgs/sugarlabs/repos,
   2026-12-16: 381 repos, 314 non-fork non-archived)[4] — stars/forks as a weak
   popularity signal, last-push dates as a maintenance signal, and repo
   presence/absence as a maintainability signal.
4. **Our own image** — the nine v02chat activities (WP-12 reference set).

Selection: the 9 ours + the 19 OLPC-AU bundle activities not already ours +
Pippy + Words + TamTam + Scratch (in the 13.2.0 primary bundle[1]) = **30**.
TurtleBlocks and TurtleArt are one row: upstream `turtleart-activity` v220
installs itself as `TurtleBlocks.activity` (name=TurtleBlocks,
bundle_id=org.laptop.TurtleArtActivity — verified on the built target tree),
so the classic pair converged upstream and our image already carries it.

Per-activity facts were **measured, not recalled**: every candidate repo was
shallow-cloned at its default branch (ours at the pinned buildroot tag); the
analysis recorded tree size, file census, `activity.info` fields, Python 2/3
marker hits (`print` statement, `.has_key`, `.iteritems` vs f-strings/`print()`),
GI usage (`gi.repository` + `require_version` typelibs vs `import gtk`), sugar3
vs old-sugar imports, C-extension sources, and referenced external binaries.
Marker scans are heuristics; every load-bearing claim was spot-checked by hand
(the two places where a heuristic could mislead are called out in §5).

Image facts come from the v02chat fragment (`board/common/sugar-v02chat.fragment`)
and the **built target tree on smarty**
(`output/xo1-v02chat/target/`, read-only listing 2026-12-16) — the definitive
installed typelib list, launchers, and binaries (§2).

Size column = git working-tree size at the measured ref (KB), a consistent
proxy for bundle size across activities. Installed bundles differ (bytecode
vs source, pruned assets); the N6 record quantified one such delta (compiled
sugar3: +10.2 MB rootfs vs source). Treat sizes as ±, rankings as robust.

## 2. Image baseline (v02chat, the v0.1 candidate line)

From the fragment + the built target tree:

- **Runtime**: Python 3.14 only (`python`, `python3`, `python3.14` in
  `/usr/bin`; **no python2**), GTK 3.24 X11-only without OpenGL (gl-none),
  sugar3 0.122 + sugar-toolkit-gtk3, metacity-gtk3, libwnck3.
- **Launchers**: `sugar`, `sugar-activity3`, `sugar-activity-web` — and a
  `sugar-activity` whose shebang is `#!/usr/bin/env python2` while the image
  has no python2 (§5, finding F4: it is a dead launcher).
- **Activities installed (9)**: Calculate, Chat, Maze, Memorize, Paint, Read,
  Terminal, TurtleBlocks (from turtleart-activity), Write.
- **Typelibs present** (full list in the evidence dir): Gtk/Gdk/GdkPixbuf/Gio/
  GLib-3.x, Pango + PangoCairo, **Rsvg-2.0** (from our librsvg-legacy recipe,
  introspection enabled), **Soup-3.0**, **Vte-2.91**, **GtkSource-3.0**,
  EvinceDocument/EvinceView-3.0 + Poppler-0.18, Abi-3.0, Gsf-1, Handy-1,
  full **Gst-1.0** stack (base/alsa/ogg/vorbis + plugins-good autodetect),
  TelepathyGLib-0.12 (+ gabble/salut/MC), NM-1.0, Xkl-1.0, Wnck-3.0, Atspi-2.0,
  **SugarExt-1.0 + libsugarext** (ships with sugar-toolkit-gtk3 via our 0002
  patch), SugarGestures-1.0.
- **Binaries present**: espeak + espeak-ng (+ gst-plugins-espeak), aplay
  (alsa), gst-inspect-1.0, openssh-keygen. **Absent**: ImageMagick
  (`convert`/`identify`), lame, dictd, ffmpeg/mplayer.
- **Absent by design**: **WebKit2** — WebKitGTK needs SSE2, never on the XO-1
  (fragment note, 2026-12-08; independently confirmed by N6's webactivity
  finding: the plain `.pyc` fails identically without SSE2).

Consequence for the survey: an activity needs only (a) py3+GTK3-clean code,
(b) typelibs/binaries from the list above, and (c) a recipe in the
`olpc-sugar-activity.mk` shape. Anything needing WebKit2, python2, or a new
heavy library is costed accordingly.

## 3. The survey (30 activities)

Effort legend — **S**: recipe only (clone the existing activity-recipe shape;
all deps already in the image; py3/GTK3 clean). **M**: S plus a small fix
(exec/shebang change, tiny port, one small new dep). **L**: real port work
(py2 core, multi-component packaging) or a new medium dep. **X**: blocked on
XO-1 hardware/platform, or unmaintainable — do not add to the XO-1 line.
Value (1–5) = curriculum/communication utility + deployment history[1][2] +
community health[4] + fit for the XO-1, judged from the data in §3/§5; it is a
heuristic for ranking, not a measurement. Val/MiB = value ÷ tree-MiB
(optional fat excluded where noted).

| # | Activity | Upstream (ref) | Last commit | py3/GTK3 status | Non-python deps / notes | In image | Tree KB | Effort | Value | Val/MiB |
|---|----------|----------------|-------------|-----------------|-------------------------|----------|--------|--------|-------|---------|
| 1 | Calculate | calculate-activity v47 | 2021-02-03 | yes (sugar-activity3, Gtk 3.0) | TelepathyGLib (share); `convert` optional-absent | **yes** | 1,696 | — | 5 | — |
| 2 | Chat | chat v86 | 2019-09-16 | yes | Gst, TelepathyGLib+gabble (all present) | **yes** | 1,950 | — | 5 | — |
| 3 | Maze | maze-activity v32 | 2024-02-12 | yes | TelepathyGLib; `identify`/`lame` optional-absent | **yes** | 259 | — | 4 | — |
| 4 | Memorize | memorize-activity v59 | 2023-08-21 | yes | espeak (present); PangoCairo | **yes** | 1,592 | — | 5 | — |
| 5 | Paint | paint-activity v72 | 2025-08-06 | yes; ships one C ext (`fill/_fill.so`, built by our recipe) | Gst, PangoCairo | **yes** | 1,377 | — | 4 | — |
| 6 | Read | read-activity v124 | 2024-03-16 | yes | EvinceDocument/View+Poppler (present); WebKit2 path lazy (patch 0001); shared-mime-info (N17) | **yes** | 808 | — | 5 | — |
| 7 | Terminal | terminal-activity v47 | 2019-09-09 | yes | Vte-2.91 (present) | **yes** | 769 | — | 5 | — |
| 8 | TurtleBlocks (=TurtleArt) | turtleart-activity v220 | 2019-09-28 | yes core; 18 py2-marker files are dead legacy (gnome_plugins/, odf export — not imported at startup; smoke-proven) | Gst, PangoCairo, Rsvg; espeak; `convert`/`identify`/`aplay` optional | **yes** | 12,121 | — | 5 | — |
| 9 | Write | write-activity v101 | 2019-09-12 | yes | Abi-3.0 (abiword present), Gsf | **yes** | 603 | — | 5 | — |
| 10 | Speak | speak (master) | 2026-06-29 | yes (py3 markers 11, gi 18, sugar3 12) | espeak/espeak-ng + Gst (ALL present — B2 shipped the voice "for Memorize and Speak"); optional AIML bot brains +17 MB | no | 1,867 (core 1.9k; bot 17 MB separate) | **S** | 4 | 2.2 |
| 11 | Record | record-activity (master) | 2026-06-30 | yes (gi 13, sugar3 9; Gst via plain imports) | Gst stack + aplay (present); `convert` optional-absent | no | 693 | **S** | 4 | 5.9 |
| 12 | Log | log-activity (master) | 2026-06-29 | yes (gi/sugar3, small tree) | none beyond baseline | no | 623 | **S** | 3 | 4.9 |
| 13 | Measure | Measure (master) | 2026-06-29 | yes (gi 7, sugar3 7) | none beyond baseline | no | 1,280 | **S** | 4 | 3.2 |
| 14 | ImageViewer | imageviewer-activity (master) | 2026-06-30 | yes | none beyond baseline | no | 639 | **S** | 3 | 4.8 |
| 15 | Portfolio | portfolio-activity (master) | 2026-06-15 | yes (py3 2, gi 8) | Gst, PangoCairo; `aplay`/`convert` optional | no | 740 | **S** | 3 | 4.2 |
| 16 | Abacus | activity-abacus (master) | 2026-06-15 | yes (gi 5, sugar3 4) | PangoCairo; `convert` optional | no | 1,006 | **S** | 3 | 3.1 |
| 17 | Physics | physics (master) | 2026-06-15 | yes (py3 6, gi 5) | none beyond baseline | no | 1,522 | **S** | 4 | 2.7 |
| 18 | Pippy | Pippy (master) | 2026-06-15 | yes — already py3/GTK3-ported (py3 25, gi 28) | GtkSource-3.0 + Vte-2.91 (both present) | no | 1,423 | **S** | 4 | 2.9 |
| 19 | Chart | chart (master) | 2025-03-11 | yes (gi 4) | none beyond baseline | no | 768 | **S** | 2 | 2.7 |
| 20 | Clock | clock-activity (master) | 2025-06-29 | yes (gi 2, sugar3 4) | Rsvg-2.0 (present), Gst; `convert` optional | no | 1,646 | **S** | 3 | 1.9 |
| 21 | Jukebox | jukebox-activity (master) | 2026-06-29 | yes (gi 6, sugar3 6) | **SugarExt-1.0 (present — ships with sugar-toolkit-gtk3)**, Gst+GstVideo | no | 442 | **S** (card-verify SugarExt first) | 3 | 7.0 |
| 22 | Implode | implode-activity (master) | 2026-05-19 | yes (gi 8, sugar3 4) | Rsvg-2.0 (present) | no | 648 | **S** | 2 | 3.2 |
| 23 | Distance | distance-activity (master) | 2026-06-30 | MIXED — exec=`sugar-activity` (dead launcher, F4); 1 py2-marker file | aplay (present); acoustic measure needs mic hw | no | 757 | **M** (exec→3 + py3 fix) | 2 | 2.7 |
| 24 | Labyrinth | labyrinth-activity (master) | 2020-01-06 | NO — genuine py2 core (`print "…"`, `.has_key` in labyrinth.py/Links.py/Browser.py), exec=`sugar-activity` | `convert` optional | no | 1,501 | **L** (py2→py3 port + exec) | 3 | 2.0 |
| 25 | TamTam | tamtam (master) | 2026-06-29 | MIXED — suite (tamtam-chat/edit/min/synth…), templated activity.info (`%(component_name)s`), 25 py2-marker files, 87 py | Gst (`gst-launch`), `convert` | no | 20,446 | **L** (multi-component packaging + port) | 3 | 0.15 |
| 26 | MusicKeyboard | music-keyboard-activity (org fork only) | 2026-06-29 | looks py3 (py3 6, gi 8) but **upstream is outside the org**; the org copy is a fork (provenance question) | 2 C files; Gst; 6.0 MB of the 8.8 MB tree is sound assets | no | 8,109 (core ~2.8k) | **M+provenance** | 2 | 0.7 (core) |
| 27 | Words | words-activity (master) | 2025-06-28 | py3-ish but **WebKit2 4.0** required | 55 MB dictd dictionary data (en-advanced + de); dictd absent | no | 75,369 | **X** on XO-1 (WebKit2/SSE2 + 55 MB) | 2 | 0.03 |
| 28 | Browse | browse-activity (master) | 2026-03-25 | yes py3/GTK3 (gi 14, sugar3 15) | **WebKit2 4.1 (SSE2 — never on XO-1)**, Evince (present), Soup-3.0 (present) | no | 1,847 | **X** on XO-1; XO-4 candidate | 5 util, 2 here | — |
| 29 | Moon | moon-activity (master) | 2026-06-29 | **repo moved to the web platform**: exec=`sugar-activity-web`, 1 py file left | the 13.2.11 py version[2] is gone from the repo | no | 1,922 | **X** (platform mismatch; py target no longer exists upstream) | 1 | — |
| 30 | Scratch | — (absent from the org)[4] | — | n/a — was a Scratch 1.4/Squeak fork; no repo in the 381-repo org listing | Squeak VM era; huge | no | — | **X** (unmaintainable on our track; recommend dropping) | 1 | — |

Rows 1–9 are already in the image (measured at the pinned buildroot tags).
Rows 10–30 are the survey's answer to "what should v0.3 consider".

## 4. Ranking and recommendation

Ranking the 21 not-in-image activities by value per MiB, with effort beside
(it flatters tiny things, so effort matters — a 0.4 MB L-port can cost more
than a 2 MB S-add):

| Rank | Activity | Val/MiB | Effort | One-line |
|------|----------|---------|--------|----------|
| 1 | Jukebox | 7.0 | S* | smallest tree; SugarExt already ships — verify on card first (*) |
| 2 | Record | 5.9 | S | audio/video capture, v201, maintained; Gst+aplay present |
| 3 | Log | 4.9 | S | science journaling; 0.6 MB |
| 4 | ImageViewer | 4.8 | S | 0.6 MB |
| 5 | Portfolio | 4.2 | S | student portfolios |
| 6 | Measure | 3.2 | S | ruler/measurement — core classroom tool |
| 6= | Implode | 3.2 | S | game; low value |
| 8 | Abacus | 3.1 | S | math drill; in the 13.2.0 bundle[1] |
| 9 | Pippy | 2.9 | S | **Python programming for kids** — meta-value for an education OS; GtkSource+Vte present |
| 10= | Physics | 2.7 | S | simulations; in the bundle[1] |
| 10= | Chart | 2.7 | S | niche |
| 10= | Distance | 2.7 | M | needs exec+py3 fix |
| 13 | Speak | 2.2 | S | **text-to-speech reading support**; the image already ships its voice (espeak-ng, B2: "a voice for Memorize and Speak") — the activity is the last missing piece |
| 14 | Labyrinth | 2.0 | L | py2 core port |
| 15 | Clock | 1.9 | S | teaches time; Rsvg present |
| 16 | TamTam | 0.15 | L | 20 MB suite |
| 17 | MusicKeyboard | 0.7 | M+prov | fork-only provenance; 6 MB sounds |
| 18 | Words | 0.03 | X | WebKit2 + 55 MB dictd |
| — | Browse | — | X on XO-1 | WebKit2/SSE2; **XO-4 candidate** (highest utility of the blocked set) |
| — | Moon | — | X | repo is now sugar-web |
| — | Scratch | — | X | gone from the org; Squeak era |

**Recommendation for v0.3 (architect's call — Q-D11-1 below):**

- **Tier 1 — add as one wave (all S, zero new heavy deps, trees total ≈ 13 MB,
  est. image delta +8–12 MB pyc+assets):** Speak, Record, Log, Measure,
  ImageViewer, Portfolio, Abacus, Physics, Pippy, Chart, Clock. Speak and
  Pippy lead on value; the rest close out the classic classroom set cheaply.
  *(A-109: Physics excluded — PARKED; the shipped wave is Tier 1 minus Physics.
  See the amendment at the top of this report.)*
  Each is one `olpc-sugar-activity.mk`-shape recipe + one fragment line; the
  existing nine recipes are the template, and the v02chat build battery
  (import probe, check-elf, no-keys, smoke) extends naturally.
- **Tier 1b — Jukebox** after a one-boot card verification that SugarExt-1.0
  loads in the real image (typelib presence is proven; runtime is not).
- **Tier 2 — port when there is slack:** Distance (M), Labyrinth (L),
  TamTam (L). Not blocking for v0.3.
  *(A-118 rulings recorded here per the architect, 2026-12-19, after the D37
  audit: Labyrinth is PACKAGED (`package/sugar-activity-labyrinth/`).
  **Distance PARKED** like Physics — Q-D37-1 ruled: it also needs two XOs and
  audio; correction noted: Buildroot DOES have numpy (`BR2_PACKAGE_PYTHON_NUMPY`),
  the reason is weight, not availability. **TamTam OUT** — Q-D37-2 ruled: a
  GTK2 suite on a GTK3-only image means porting four programs, not v0.3 work.
  Detail: `workshop/reports/d37-v03b-tier2-recipes-2026-12-18.md` §4–§5.)*
- **Blocked on XO-1, keep as XO-4-track candidates:** Browse (top utility),
  Words (needs the dictd question answered too), Moon (only if upstream py
  target returns — it hasn't).
- **Drop:** Scratch (no upstream in the org, Squeak-era), MusicKeyboard unless
  the architect wants to adopt the org fork on provenance grounds (Q-D11-3).

## 5. Findings that change the picture (spot-checked)

- **F1 — WebKit2 is an XO-1 wall.** The fragment documents it (SSE2, never on
  the XO-1) and N6 proved it empirically (webactivity `.pyc` fails without
  SSE2; the target tree confirms no WebKit2 typelib). Browse and Words are the
  two survey activities behind it. They are XO-4 candidates, not XO-1 ones.
- **F2 — The image's dependency coverage is better than expected.** Of the 21
  not-in-image activities, 15 need nothing beyond what v02chat already ships
  (that is why Tier 1 is all-S). Rsvg-2.0, Vte-2.91, GtkSource-3.0, Evince,
  Abi, full Gst, espeak-ng and the Telepathy stack all ride in already.
- **F3 — SugarExt-1.0 ships with sugar-toolkit-gtk3** (our
  `0002-libsugarext-link-the-event-controller-library.patch`; verified in the
  target tree: `libsugarext.so*` + `SugarExt-1.0.typelib`). Jukebox's legacy
  dep is therefore satisfied in-package; only runtime verification remains.
- **F4 — `sugar-activity` in the image is a dead launcher**: shebang
  `#!/usr/bin/env python2`, image has no python2. Activities whose
  activity.info exec says `sugar-activity` (Distance, Labyrinth) cannot launch
  as-is; their port includes switching exec to `sugar-activity3`. (The
  launcher's presence also means a py2-syntax script would fail at exec —
  fail-closed, which is fine.)
- **F5 — The py2-marker heuristic was validated both ways**: TurtleArt's 18
  flagged files are dead legacy plugins (`gnome_plugins/*`, odf export) that
  the smoke test never imports — flagged, not broken; Labyrinth's 13 are real
  py2 in core files (`print "…"`, `.has_key`) — real port work. Sizes marked
  "core" exclude optional fat (Speak's 17 MB AIML brains, MusicKeyboard's
  6 MB sounds, Words' 55 MB dictionaries).
- **F6 — Upstream convergence/naming**: `turtleart-activity` installs as
  `TurtleBlocks.activity` (verified: installed activity.info matches upstream
  v220 exactly). Docs should say so once; the survey merges the two classic
  rows accordingly.
- **F7 — Maintenance signals split cleanly**[4]: the 2026-06 push wave covers
  most Tier 1/2 candidates (abacus, browse, chart-stale-2025, clock, distance,
  imageviewer, implode, jukebox, log, Measure, moon, physics, portfolio,
  record, speak, Pippy, tamtam, words-2025); Labyrinth (2020) and the dead
  launchers are the stale tail. Our own Calculate/Chat/Terminal/Write tags are
  2019–2021 — quiet upstream, but patched and card-proven in our line.

## 6. Questions for the architect

- **Q-D11-1**: Adopt Tier 1 (11 activities, one wave) for v0.3, or a subset /
  different order? Board rows would follow the architect's instruction.
- **Q-D11-2**: Speak's optional AIML bot brains (+17 MB): recommend core-only
  (bot off by absence), confirm?
- **Q-D11-3**: MusicKeyboard — the only in-org copy is a fork; upstream sits
  outside sugarlabs. Adopt the fork, or drop? (Recommend drop for v0.3.)
- **Q-D11-4**: Browse/Words/Moon — park as XO-4-track items or drop from the
  roadmap entirely?
- FYI (no action): F3–F7 above; the full typelib list and per-repo raw data
  are in the evidence dir; the marker-scan scripts are
  `~/.hermes/cache/scratch/d11/analyze.py` (copied into the evidence dir).

## Sources

[1] https://wiki.sugarlabs.org/go/Activities/Updater/OLPCAU/Primary/13.2.0
[2] http://blog.laptop.org/2020-01-31/updated-sugar-activities-in-olpc-os-13-2-11
[3] https://www.sugarlabs.org
[4] https://api.github.com/orgs/sugarlabs/repos
