# D42 — Where Sugar's ~7 s from session exec to first jarabe window goes (VM)

**Status:** done — report only, no fix (per the row; any design change is the architect's, rule 12).
**Lane:** DESK, WP-19 profile-first. **All numbers VM** (TCG i586, 256 MB, seeded D40 copy, `-snapshot` boots). Card numbers are cited from D1 for comparison only.
**Date:** 2026-12-18 (cron-0400 run). Board: A-112 order D42 → D43 → D44 → D37; `tools/next-task.py` agreed (D42 top ready).

## 1. The question

D35 measured cost #1 of the boot chain: ~7 s from session exec (`SESSION-EXEC` marker) to the
first jarabe window (`main.pyc` WNEW). D39 showed it is CPU, not disk. This task decomposes
that ~7 s: imports (top 20 modules by cumulative time), GTK/GI init, and jarabe's own init
before the first window — captured with `python3 -X importtime` in the real session env, as
the session user, on the D40-seeded VM copy. Compare against D1's card bucket list.

## 2. Method (harness)

Harness: `workshop/reports/d42-evidence/harness/` — `d42-pywrap`, `d42-vxo-session`, `d42-run.sh`,
`d42-parse.py`. Copy: `~/vxo-d40/` on smarty (D40-seeded + D35-instrumented; re-copied only
on source sha mismatch; all injections behind the `run/injected` marker, so hand-injection
persists across `start`).

- **Wrapper** (`d42-pywrap`): `exec /usr/bin/python3 -X importtime "$@"`. Injected into the
  copy via `/sbin/debugfs` (image/recipe/source untouched), plus a PATH shim in the copy's
  `/usr/bin/vxo-session` (`/tmp/d42-bin/python3` symlink, session user olpc). The session's
  final `exec python3 -m jarabe.main` (from `/usr/bin/sugar`, sugar 0.122, sha256-verified
  against `package/sugar3/sugar3.hash`) therefore lands under importtime with the full
  session environment. Markers unchanged: `SESSION-EXEC` still lands at the exec handover.
- **Boots:** 3 (run 1 capture smoke, run 2 fd forensics, run 3 measured). Evidence:
  smarty `~/d42-results/run-*`; driver log `~/d42/d42-driver.log`; key files committed under
  `workshop/reports/d42-evidence/`.
- **Sanity (run 3):** wrapper marker ×1, guest Python 3.14.5, zero session failures/fallbacks,
  first-window + Home-burst pattern matches D35/D40 bands. Side effect, benign: the PATH shim
  also wraps `datastore-service` (dbus-launched; its importtime goes to its own stderr, not
  into any collected file — noted in the ledger).

### 2.1 The capture-split discovery (why the table is in two pieces)

`sugar3.logger.start()` — called at `jarabe/main.py:20`, **before** the `gi`/`Gtk` imports
(`main.py:50+`) — opens `~/.sugar/default/logs/shell.log` and `os.dup2`s it onto **fd 1 and
fd 2** (sugar-toolkit-gtk3-0.122 `src/sugar3/logger.py:153-165`, verified in source). Every
stderr write after that point — including the rest of the importtime table — goes to
`shell.log`, not the session log.

- Run 1 proved the split empirically: `~/.xweetx-session.log` ends **exactly** at the
  `sugar3.logger` line (87 import rows, self-sum 0.35 s), mid-tree.
- Run 2 confirmed the mechanism from inside the guest: `/proc/<jarabe-pid>/fd/` shows
  fd 1 **and** fd 2 → `/home/olpc/.sugar/default/logs/shell.log`.
- Run 3 collected both halves: **473 rows = 87 head (session log) + 386 tail (shell.log)**,
  460 unique module names. Head/tail are disjoint by construction (the dup2 boundary).

Consequence worth keeping: on this build, **all post-startup shell stderr lands in
`~/.sugar/default/logs/shell.log`** — useful for future guest-side debugging.

### 2.2 Harness lessons (ledger)

1. **Run 2 evidence was destroyed by my own probe**: an unquoted
   `echo FD$n -> $(readlink ...)` in the collect phase was parsed by the remote shell as
   `-` + `>` + *redirect-to-readlink-target*; the `n=2` pass truncated `shell.log` (which
   held the capture) and left the 6-byte string `FD2 -`. The command was removed; the
   `ls -l /proc/<pid>/fd/` listing alone is sufficient proof. Never echo-probe inside the
   guest with bare `->`.
2. Repeated module names in the table (`nt`×7, `msvcrt`, `_winapi`, `_bz2`, `_lzma`, `_zstd`,
   `compression.zstd`) are **not** corruption: importtime also logs failed/optional import
   *attempts* (Windows-module probes from `subprocess`/`shutil` on Linux, archiver probes),
   each a separate event with its own cost. All rows kept; they sum to <20 ms.
3. Guest quirks carried from D40/D41 applied cleanly: umask 077 → `mkdir -m`/`chmod` in the
   shim; busybox `date +%s.%N` prints integer epoch only; no `timeout`/`stat` in guest.
4. `PYTHONUNBUFFERED=1` exported by the shim as buffering insurance (guest 3.14 stderr is
   line-buffered anyway; the dup2 target received every line as written).

## 3. Results (VM)

### 3.1 Timeline — the ~7 s is real and tight (guest uptime, s)

| anchor | run 1 | run 3 | band |
|---|---|---|---|
| RC-BEGIN → RC-DONE | 0.87 → 6.28 | 0.85 → 6.25 | rcS 5.40 s — this image still ships stock S40xorg (`sleep 3`); D38's patch is staged, not enabled |
| SESSION-EXEC | 7.38 | 7.34 | D35: 7.43 |
| first `main.pyc` window | 14.70 | 14.75 | D35: 14.53–14.64; D40: 14.46–14.80 |
| **T_total (exec → first window)** | **7.32 s** | **7.41 s** | **the row's "~7 s" confirmed, ±0.1** |
| Home burst (8 windows) | 17.47–17.87 | 17.42–17.48+ | D40: 16.84 s |
| DataStore activation / index-rebuild warning | — | ~16.9 s uptime (epoch 1797596596.5) | D41: 16.0–17.0 s — cross-check holds; feeds D43 |

First jarabe window identified as `cls='main.pycMain.pyc' name='main.pyc'` (A-110's
"window class reads as main.pyc" reproduced).

### 3.2 Phase split

| phase | seconds | share of T_total |
|---|---|---|
| **imports** (self-sum of 473 importtime rows) | **5.48 s** | **74 %** |
| **post-import → first window** | **1.93 s** | **26 %** |

The post-import remainder covers jarabe's own body init up to first map, C-level GTK/GI init
beyond typelib loading (`gtk_init` proper is not attributed to any module row), X connect +
map latency, and watcher granularity (±0.2 s). Note: `jarabe.main`'s own importtime row never
prints — its module body ends in `main()`, which doesn't return — so its non-import cost sits
inside this 1.93 s bucket, not in the 5.48 s.

### 3.3 Buckets vs D1 (card)

D1 method re-used verbatim (`workshop/reports/d1-bucket-analysis-2026-12-16/buckets.py`): GI / REG /
BODY / STDLIB / OTHER, with REG detection re-run against the v0.122 sources fetched for this
task (sugar + sugar-toolkit-gtk3 tags, sha256-pinned lineage). Only `jarabe.config` stayed
unresolved (0.005 s — same gap D1 had).

| bucket | VM self | VM % | card % (D1 shell, 23.55 s / 432 mods) |
|---|---|---|---|
| GI (GTK/GI library load) | 1.163 s | 21.2 % | 23.0 % |
| REG (GObject registration modules) | 1.940 s | 35.4 % | 36.6 % |
| BODY (sugar/jarabe non-registering) | 0.494 s | 9.0 % | 8.3 % |
| STDLIB | 1.399 s | 25.5 % | 25.4 % |
| OTHER (dbus bindings, xapian, cairo, dateutil, deviceicon…) | 0.478 s | 8.7 % | 6.7 % |
| **Σ self** | **5.478 s** | | 23.55 s |

**The shape matches within ~2 pp per bucket on a different CPU.** Absolute times are not
comparable (VM TCG imports ~4.3× faster than the card here), but the VM lane is valid for
import-structure questions — the same profile the card pays, in proportion.

GI detail: `gi.repository.Gtk` 0.683 s self (card: 2.86 s), `gi.repository.Gio` 0.290 s
(card: 1.76 s), `gi.repository.Atspi` 0.034 s. Since typelib loading happens inside those
imports, **the "GTK/GI init" bucket ≈ the GI bucket: 1.16 s**, of which Gtk+Gio alone are
0.97 s self.

P2 chain reproduced in-session (D1's finding): `logging` → `traceback` → `_colorize` —
`_colorize` self 0.086 s (card: 0.577 s), `logging` cum 0.316 s, `traceback` cum 0.233 s.
Same chain, ~7× cheaper in the VM.

### 3.4 Top 20 modules by cumulative time (the row's table)

Full table with self column in `workshop/reports/d42-evidence/run3-20261218T122254Z/d42-analysis.txt`.
Cumulative seconds (VM):

| # | module | cum | self | bucket |
|---|---|---|---|---|
| 1 | jarabe.view.keyhandler | 1.975 | 0.017 | BODY |
| 2 | jarabe.journal.journalactivity | 1.823 | 0.014 | BODY |
| 3 | jarabe.journal.journaltoolbox | 0.715 | 0.058 | REG |
| 4 | gi.repository.Gtk | 0.688 | 0.683 | GI |
| 5 | jarabe.journal.volumestoolbar | 0.390 | 0.021 | REG |
| 6 | jarabe.model.session | 0.390 | 0.003 | REG |
| 7 | jarabe.model.shell | 0.376 | 0.012 | REG |
| 8 | gi.repository.Gio | 0.375 | 0.290 | GI |
| 9 | sugar3.logger | 0.344 | 0.002 | BODY |
| 10 | logging | 0.316 | 0.024 | STDLIB |
| 11 | jarabe.desktop.homewindow | 0.307 | 0.005 | REG |
| 12 | jarabe.journal.projectview | 0.262 | 0.009 | REG |
| 13 | deviceicon.speech | 0.258 | 0.011 | OTHER |
| 14 | jarabe.model.speech | 0.248 | 0.002 | BODY |
| 15 | globalkey.viewsource | 0.247 | 0.002 | OTHER |
| 16 | sugar3.speech | 0.246 | 0.246 | REG |
| 17 | jarabe.view.viewsource | 0.245 | 0.012 | REG |
| 18 | sugar3.graphics.alert | 0.243 | 0.050 | REG |
| 19 | traceback | 0.233 | 0.009 | STDLIB |
| 20 | jarabe.view.customizebundle | 0.231 | 0.003 | BODY |

Top by **self** (VM): Gtk 0.683, Gio 0.290, sugar3.speech 0.246, sugar3.graphics.icon 0.164
(D1's card #1 REG module — same module, VM-cheaper), _colorize 0.086,
jarabe.journal.listmodel 0.085 (D1's card #3 REG), xapian 0.068 + xapian._xapian 0.060
(D1's card #1 OTHER — reproduced).

## 4. What the ~7 s is made of (answer)

1. **Imports ≈ 5.5 s (74 %)**, of which:
   - **GTK/GI library load ≈ 1.2 s** (GI bucket; Gtk + Gio alone 0.97 s self) — this is the
     "GTK/GI init" half of the row's split, as far as importtime can attribute it;
   - **sugar/jarabe registration + bodies ≈ 2.4 s** (REG 1.94 + BODY 0.49 across 166
     modules) — GObject class registration dominates, matching the card's profile
     (36.6 % REG there);
   - **stdlib ≈ 1.4 s (25.5 %)**, including the P2 chain (~0.35 s cumulative around
     logging/traceback/_colorize);
   - **third-party/other ≈ 0.5 s** (dbus bindings, xapian, cairo, dateutil, deviceicon…).
2. **Post-import init ≈ 1.9 s (26 %)** — jarabe's own startup body to first map + C-level
   GTK init + X connect/map latency.

### Observations (candidates only — no fix proposed; design is the architect's, rule 12)

- The **journal subsystem's import subtree** hangs off `journalactivity` (1.82 s cum) and is
  imported at shell start even though D41 showed the shell opens the Journal itself at every
  boot anyway — the import cost is paid regardless of user intent, and F5 is already cheap.
- The **speech stack** (`sugar3.speech` 0.246 self + `deviceicon.speech` 0.258 cum +
  `globalkey.viewsource` 0.247 + `jarabe.model.speech` 0.248 + `jarabe.view.viewsource`
  0.245) ≈ 1.2 s cumulative at startup.
- `jarabe.view.keyhandler` is the single largest cumulative root (1.975 s) — it pulls in the
  model + journal chain.
- Whether any of these is worth deferring is a design question with card-behaviour
  implications (the card pays ~4.3× these absolute numbers); report-only per the row.

## 5. Caveats

- VM TCG numbers: absolute seconds are not card-comparable; bucket **shape** is (within
  ~2 pp of D1). One measured boot (run 3) + one anchor cross-check (run 1); both agree with
  the D35/D40 window bands.
- importtime self-time excludes C-level init not attributed to a module row (`gtk_init`
  proper) — that sits in the 1.93 s remainder.
- Watcher granularity ±0.2 s on WNEW timestamps.
- Failed/optional import probes are kept as real rows (<20 ms total; see §2.2.2).

## 6. Evidence & reproducibility

- Repo: `workshop/reports/d42-evidence/harness/` (4 files) + `run3-20261218T122254Z/` (analysis,
  both capture halves, timeline markers, window log, fd listing, sanity, screenshot) +
  `run1-key/`, `run2-key/` (anchor cross-check, fd forensics).
- smarty: `~/d42-results/run-{20261218T121213Z,20261218T121747Z,20261218T122254Z}/` (full
  raw sets incl. console.log), driver `~/d42/d42-run.sh`, log `~/d42/d42-driver.log`,
  pre-D42 shim backup `~/d42/vxo-session.pre-d42`. Seeded copy still at `~/vxo-d40/`
  (D42-injected; D43 can boot it as-is — the wrapper is harmless to D43's measurements and
  can be left in place or stripped via `~/d42/vxo-session.pre-d42`).
- Repro: `bash ~/d42/d42-run.sh inject` (idempotent, VM stopped) → `bash ~/d42/d42-run.sh
  run` → parse with `d42-parse.py <evidence-dir>` (needs the v0.122 source trees for REG
  detection; paths at the top of the script).

**Next (A-112 order):** D43 — 2000-entry datastore rebuild in the boot chain. This run's
evidence already anchors DS activation at ~16.9 s uptime on a 200-entry boot.