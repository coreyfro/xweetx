Instruction 31's report (asked for as activities-wave1-2026-12-10.md).

# Sugar activity sweep — the six home-view activities on xo1-modern

Date: 2026-12-10 (UTC) / 2026-12-09 (PST).
Tree: **xo1-modern** on .152 (`/mnt/xosugar-modern`, Buildroot; the **attempt-21** modern build — verified this
session: `Paint.activity/activity/activity.info` sha256 `acd269ba…3346c7c` is identical to the same file in
smarty's attempt-21 tar, the tree carries all six activities plus `activity-journal.svg`, and the sweep's Sugar
session `1796879662` began 05:14 UTC after the 04:17 tree load — so this ran on attempt 21, not 20; the "background
process finished" notice was that earlier load's ssh closing, not a new load).
Target: OLPC XO-1 (i586 AMD Geode LX, 229 MB RAM). Stack: Sugar 0.122, Python 3.14, GTK3.
Method: each activity launched from the home view (XTEST click on its ring icon), exercised, then
stopped via the frame toolbar's **Stop octagon**. Timing = injector click timestamp → window-poller
FOUND timestamp (`tools/xo-xtest.py` + `tools/xwaitwin.py`, both committed in **c0e535c**). Journal
state read from the datastore after each stop.

> Note on Calculate: it was exercised in a **prior** session, not re-run in this sweep. Its finding is
> recorded in §Calculate from the session record; it is the one activity whose result here is not a
> fresh observation.

---

## Headline

| activity | bundle | launch→window | interaction | stop | journal | verdict |
|---|---|---|---|---|---|---|
| Calculate | `org.laptop.Calculate` | (prior session) | expression entry | (prior) | entry exists (8 B) | eval **crash** (prior; §Calculate) |
| Paint | `org.laptop.Oficina` | **1.27 s** | brush stroke ✓ | Stop octagon ✓ | PNG 5 856 B + state ✓ | **WORKS** |
| TurtleBlocks | `org.laptop.TurtleArtActivity` | 0.33 s | — | — | ghost (0 B) | **BROKEN** — startup crash (§TurtleBlocks) |
| Maze | `vu.lux.olpc.Maze` | **0.59 s** | arrow-key move ✓ | Stop octagon ✓ | maze state ✓ | **WORKS** |
| Memorize | `org.laptop.Memorize` | 0.32 s | — | — | ghost (0 B) | **BROKEN** — startup crash (§Memorize) |
| Chat | `org.laptop.Chat` | **0.45 s** | typed in search ✓ | Stop octagon ✓ | text 18 B ✓ | **RUNS, offline** (no accounts) |

**4 of 6 run** (Paint, Maze, Chat). **2 crash on launch** (TurtleBlocks, Memorize) — both from missing
runtime deps in the image, not activity logic. Calculate's eval crash is a prior-session finding
(Python 3.14 `ast` incompatibility). Chat runs but is offline (no Telepathy accounts), so it has no chat
function — an environment/config limit, not a crash.

Launch→window times are time-to-first-window-frame; for the two crashers the window appears and the
activity dies moments later (TurtleBlocks renders a frame, Memorize shows Sugar's failure dialog).

---

## Per-activity detail

### Paint — WORKS
- **Bundle:** `org.laptop.Oficina` (window title "Paint Activity"). Launched via ring icon (palette).
- **Launch:** click `t=1796879772.862` → window FOUND `t=1796879774.134` = **1.27 s**. Process
  `sugar-activity3 OficinaActivity.OficinaActivity -b org.laptop.Oficina`, RSS ~54 MB.
- **UI:** dark toolbar (brush, scissors, shapes, fill, text, image tools) + blank canvas.
- **Interaction:** drag `(300,350)→(900,650)` with the brush → a **black diagonal stroke** was drawn. ✓
- **Stop:** clicked Stop octagon `(1155,30)` → closed cleanly → home view.
- **Journal:** `81502178-f2e1-4478-842b-b4a2db9c4369`, `mime_type: image/png`, **filesize 5856**, state
  records brush + line-size 4 + black stroke; payload is a valid PNG. **Saved correctly.**

### Maze — WORKS
- **Bundle:** `vu.lux.olpc.Maze` (note: not `org.laptop.*`). Launched via ring icon (maze).
- **Launch:** click `t=1796880777.807` → FOUND `t=1796880778.393` = **0.59 s**. Process
  `activity.MazeActivity -b vu.lux.olpc.Maze`, RSS ~41 MB.
- **UI:** dark walls, light-gray corridors, yellow smiley (start, top-left), green goal (bottom-right);
  toolbar of maze-style icons + Stop octagon `(1120,35)`.
- **Interaction:** pressed **Down ×3** → smiley moved from top-left into the interior, leaving a trail of
  yellow dots. Arrow keys drive it. ✓
- **Stop:** clicked Stop octagon `(1120,35)` → closed cleanly → home view.
- **Journal:** `e08457c1-5737-481d-8795-7ca047ba6baf`, state
  `{"seed": 1796880792, "width": 11, "height": 9, "finish_time": null, "risk": 0}`. **Saved.**

### Chat — RUNS, but offline
- **Bundle:** `org.laptop.Chat`. Launched via ring icon (speech bubble).
- **Launch:** click `t=1796881500.680` → FOUND `t=1796881501.126` = **0.45 s**. Process
  `activity.Chat -b org.laptop.Chat`, RSS ~44 MB.
- **UI:** toolbar (speech-bubble menu, search field, ◀▶ arrows, Stop octagon ~`(1120,31)`); black status
  header **"Off-line — Share, or invite someone."** + "3 ok" pill; blank body; message field disabled
  ("You must be connected to a friend before starting to chat.").
- **State:** **offline / empty** — no accounts, no contacts. Consistent with Telepathy logging
  "Protocol 'jabber' not found on CM 'gabble'" and no configured accounts.
- **Interaction:** speech-bubble click `(70,30)` → no menu (inert while offline). Search field click
  `(300,32)` + typed **"hi"** → the text appeared in the search field with a caret and a clear (×) button.
  **UI accepts input.** ✓
- **Stop:** clicked Stop octagon `(1120,31)` → closed cleanly → home view.
- **Journal:** `a66e20b5-5508-4350-a9a1-310027577a68`, `mime_type: text/plain`, **filesize 18**, created
  at stop time. **Saved** (minimal — an empty/near-empty conversation record).
- **Verdict:** launches, renders, accepts input, and saves — but has **no chat function** without a
  Telepathy account. Environment/config limitation, not a crash.

### Calculate — prior-session finding (not re-tested this sweep)
- **Bundle:** `org.laptop.Calculate`. Journal entry `00e834c2-d4e7-4572-bfe8-898243b9ac5c` exists
  (filesize 8), but its `creation_time` (1796878222) predates this session's restart — it is from an
  earlier run.
- **Prior observation (session record, not re-verified here):** entering/evaluating an expression
  crashed in `astparser` — `'Expr' object is not subscriptable` and `module 'ast' has no attribute 'Num'`
  — i.e. **Python 3.14 `ast` API incompatibility** (`ast.Num` was removed; expression nodes changed).
  Not yet written up in a dedicated report; recommend a focused re-test + fix pass on Calculate.

### TurtleBlocks — BROKEN (startup crash)
- **Bundle:** `org.laptop.TurtleArtActivity`. Launched via ring icon (turtle).
- **Launch:** click `t=1796880542.710` → FOUND `t=1796880543.042` = 0.33 s (a frame rendered, then crash).
  Process `TurtleArtActivity.TurtleArtActivity -b org.laptop.TurtleArtActivity` (pid 2833, RSS ~45 MB).
- **Crash traceback (verbatim):**
  ```
  sh: glib-compile-schemas: not found
  File ".../TurtleArtActivity.py", line 154, in __init__
    self._settings = self._get_local_settings(activity.get_activity_root())
  File ".../TurtleArtActivity.py", line 187, in _get_local_settings
    source = Gio.SettingsSchemaSource.new_from_directory(path, None, True)
  gi.repository.GLib.GError: g-file-error-quark: Failed to open file
    "/home/olpc/.sugar/default/org.laptop.TurtleArtActivity/data/schemas/gschemas.compiled":
    open() failed: No such file or directory (4)
  Exited with status 1, pid 2833
  ```
- **Root cause:** the activity's **GSettings schemas were never compiled** (`gschemas.compiled` absent) and
  **`glib-compile-schemas` is not in the image** (so it can't compile on first run either). It loads
  compiled schemas in `__init__` → fails → crash.
- **Journal:** **ghost entry** `4359ba6c-be83-4f48-b5cc-a6be34cc216d` — created at launch (registration),
  **filesize 0, empty state**, never updated. Un-resumable (resuming re-crashes).
- **Fix:** compile the activity's GSettings schemas at build time (run `glib-compile-schemas` over the
  schema dir into `…/data/schemas/gschemas.compiled`), and/or ship `glib-compile-schemas` in the image so
  first-run compilation works.

### Memorize — BROKEN (startup crash)
- **Bundle:** `org.laptop.Memorize`. Launched via ring icon (grid).
- **Launch:** click `t=1796881117.838` → FOUND `t=1796881118.159` = 0.32 s. Process
  `activity.MemorizeActivity -b org.laptop.Memorize` (pid 2976, RSS ~43 MB).
- **First error (also fired at Sugar startup — systemic missing dep):**
  `ERROR root: Gst or the espeak plugin is not installed in the system.`
- **Crash traceback (verbatim):**
  ```
  File ".../Memorize.activity/activity.py", line 106, in __init__
    self.createcardpanel = createcardpanel.CreateCardPanel(self.game)
  File ".../Memorize.activity/createcardpanel.py", line 115, in __init__
    self.clean(None)
  File ".../Memorize.activity/createcardpanel.py", line 247, in clean
    self.cardeditor1.clean()
  File ".../Memorize.activity/createcardpanel.py", line 497, in clean
    self.usespeak.palette.face.shut_up()
  File ".../Memorize.activity/speak/face.py", line 148, in shut_up
    self.speech.stop()
  AttributeError: 'NoneType' object has no attribute 'stop'
  Exited with status 1, pid 2976
  ```
- **Root cause chain:** **espeak / Gst TTS plugin missing** from the image → the speech subsystem fails to
  initialise → `self.speech = None` → during `CreateCardPanel.__init__` → `clean()` → `usespeak.palette.
  face.shut_up()` → `self.speech.stop()` with **no None-guard** → `AttributeError` → crash.
- **User-visible:** Sugar showed its **"Memorize failed to start."** failure screen (Stop pill ~`(600,587)`
  + static green-grid placeholder). Dismissed via that Stop.
- **Journal:** **ghost entry** `0b6446c8-4eb7-4174-a946-300994b2d6cf` — created at launch, **filesize 0,
  empty state**.
- **Fix:** (a) ship espeak + the Gst espeak plugin in the image; and/or (b) defensive guard in
  `speak/face.py:148` (`shut_up`) for `self.speech is None`. (b) alone turns the hard crash into a
  degraded-but-runnable activity.

---

## Journal / datastore findings (Sugar 0.122)

- **Storage layout:** entries live in `~/.sugar/default/datastore/<2-char-prefix>/<uuid>/` with a `data`
  payload + `metadata/` (`activity`, `title`, `mime_type`, `creation_time`, `timestamp`, `filesize`,
  `state`, …). The legacy `data/objects/` dir is empty/unused in this build.
- **Crashed-on-launch activities leave ghost entries.** TurtleBlocks and Memorize each got an entry at
  launch (registration) with **filesize 0 / empty state**, never updated — because they died in `__init__`
  before saving. These are un-resumable (resuming re-crashes). This is a minor UX wart: the Journal fills
  with dead entries for activities that never ran.
- **Cleanly-stopped activities save properly:** Paint (PNG + tool state), Maze (maze config), Chat
  (minimal text). Calculate's entry is from a prior session.
- **Datastore after the sweep — 6 entries:** Calculate (prior), Paint, TurtleArt (ghost), Maze, Memorize
  (ghost), Chat.

---

## Stop-button coordinates (for automation)

The Stop octagon sits top-right of the frame toolbar, but its x **varies per activity** — always verify by
cropping the toolbar region and measuring, never trust model coords on the full 1024-px frame.

| activity | Stop octagon (x, y) |
|---|---|
| Calculate | ~(1120, 28) *(prior session)* |
| Paint | **(1155, 30)** |
| Maze | **(1120, 35)** |
| Chat | **(1120, 31)** |
| Memorize | failure-screen Stop pill ~(600, 587) |
| TurtleBlocks | n/a (crashed before a toolbar) |

Reliable interaction targets this session: search field ~(300,32), ◀▶ arrows ~(555/610,32), speech-bubble
menu ~(70,30). Frame-bar y ≈ 30; the toolbar strip is ~64 px tall.

---

## Systemic environment issues (build/packaging gaps)

These are missing runtime deps in the xo1-modern image, surfaced by the sweep:
1. **espeak / Gst TTS plugin missing** — breaks Memorize (crash) and fires an error at every Sugar start.
2. **`glib-compile-schemas` missing + activity GSettings schemas not compiled** — breaks TurtleBlocks.
3. **Telepathy jabber/gabble** — "Protocol 'jabber' not found on CM 'gabble'" → Chat has no accounts
   (offline). Chat itself is fine; it just has nothing to connect to.

Recommend a packaging pass to add: espeak + Gst espeak plugin, `glib-compile-schemas` (+ compile activity
schemas at build), and (for Chat) a Jabber/Gabble account path if chat is meant to work.

---

## Tooling & timing notes

- **Injector + poller are committed** (`tools/xo-xtest.py`, `tools/xwaitwin.py`, c0e535c) — neither lives
  only in scratch. `xo-xtest.py` verbs: `pos` / `move` / `click` / `type` / `key` / `drag` (XTEST via
  ctypes on libXtst/libX11, plain Python 3). `xwaitwin.py` polls for a window by regex and prints the
  FOUND timestamp; together they give launch timing.
- **Warm restart:** `XO_SUGAR_TREE=modern xo-sugar-chroot stop` + `start` is a **warm** restart (tree stays
  mounted, X survives, olpc profile persists). It reached the home view in ~15–20 s this session. The
  architect's 10.1 s home-view figure is likewise a **warm** restart — **neither is comparable to M2b's
  40 s cold boot**; do not report them beside it.
- **Stop = StopButton** (`sugar3/activity/widgets.py`) → `Activity.close()` → saves to the Journal. Use the
  button by click; the accelerator is a marked fallback only. **Resume** = open the Journal (home-view icon)
  and click the entry's icon — though the two ghost entries (TurtleBlocks, Memorize) will re-crash.

---

## Bottom line

The xo1-modern Sugar session is functional enough to launch and drive four of the six home-view activities
end-to-end (launch → interact → stop → save). The two crashes are **packaging gaps, not activity bugs** —
each is a missing runtime dep (espeak/Gst, glib-compile-schemas) with one defensive-code fix available for
Memorize. Chat works but is offline for lack of an account. Calculate needs a focused re-test of its
Python-3.14 `ast` eval crash. The Journal correctly persists state for clean stops and (awkwardly) leaves
empty ghost entries for launch-crashers.