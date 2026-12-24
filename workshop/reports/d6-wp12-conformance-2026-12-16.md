# D6 — WP-12 conformance tests: bundle-format suite, green on the Pi

**Date:** 2026-12-16 · **Task:** D6 (`workshop/TASKS.md`) · **Spec:** `docs/ACTIVITY-INTERFACE.md` §3
**Tool:** `tools/test-activity-conformance.py` (new, ~560 lines, no deps beyond stdlib)
**Verdict: suite proven correct by 17 built-in negative/positive controls; all 9
installed activities PASS; all 9 our-source-trees PASS; 19/20 D11 candidate
repos PASS with 1 expected FAIL (tamtam template) and 4 new porting findings.**

## 1. Grounding — the suite tests the real toolkit, not my reading of it

Every hard rule reproduces `sugar-toolkit-gtk3-0.122
src/sugar3/bundle/activitybundle.py` (`ActivityBundle._parse_info`, read
directly from the smarty build tree this morning):

| Check | Upstream behavior reproduced |
|---|---|
| C1 | `activity/activity.info` missing → `MalformedBundleException` |
| C2a/b | `bundle_id` (or deprecated `service_name`) missing, or space inside → malformed |
| C3 | `name` missing → malformed |
| C4 | neither `exec` nor `class` → malformed (`class` → rewritten to `sugar-activity <class>`, deprecated) |
| C5 | `activity_version` must pass `NormalizedVersion` (dot-separated integers) → else malformed; missing → assumes `'0'` + warning |
| C6 | `max_participants` must be `int()` → else malformed |
| C7 | `mime_types` splits on `;` only (trailing `;` stripped); commas end up inside one bogus mime |
| C8 | `icon` missing → upstream warning; declared-but-unresolvable → FAIL here (shell needs a file) |
| C9 | `license` missing → upstream warning; deprecated `service_name`/`class` → flagged |
| C10 | `%(name)s` placeholders → upstream `ConfigParser` raises `InterpolationError` on `get()`; such files are build templates, not shippable bundles |
| C11 | runtime classification per interface doc §3 (exec first, imports as the tell): `sugar-activity3` ok; `sugar-activity` = dead launcher on our image line (D11 F4); `sugar-activity-web` = out of scope (D11 F1) |
| C12 | exec resolution inside the bundle: module + class must exist (AST-level, no import — py3-safe on the Pi); Activity base checked, warn-only |
| C13 | `.xo` = zip with `activity/activity.info` at the zip root |

Modes: installed `.activity` dirs, `.xo` containers, and **source trees**
(`activity.info` at repo root — the upstream convention before `make dist`
installs it under `activity/`).

## 2. Proof-the-tests-are-correct (the conformance doctrine, Pi-side)

`--selftest` builds 14 deliberately-broken bundles + 3 positive controls in a
tmpdir and asserts each expected outcome: **17/17 ALL PASS**. A broken bundle
that the suite waves through would be a suite bug; none found.

## 3. Results

### Installed nine (the actual v02chat artifacts, pulled from smarty's target tree)

```
PASS Calculate  Chat  Maze  Memorize  Paint  Read  Terminal  TurtleBlocks  Write
9 bundles: 9 pass, 1 with warnings, 0 failed
```

All nine classify `0.12x/GTK3-py3`; exec targets all resolve (module+class
found, Activity bases present). One warning, a genuine finding in **our own**
bundle: `Terminal.activity` ships `mime_types =` (empty value) → parses to
`['']`, one empty mime entry. Harmless upstream (nothing matches an empty
mime) but sloppy; optional recipe cleanup (drop the key) noted, not worth a
rebuild on its own. TurtleBlocks carries one `sugar` (not `sugar3`) importing
file — py2-legacy remnant, works because the rest is sugar3; watch item.

### Our nine source trees (pinned-tag clones)

9/9 PASS, same single Terminal warning — source state and installed state
agree.

### D11 candidate repos (20 source trees) — cross-check of the survey

19 PASS / 1 FAIL, and the checker **agrees with every D11 effort rating**
(no candidate moved between buildable/blocked) while adding four concrete
porting notes D11's static pass didn't have:

| Repo | Checker result | Porting note |
|---|---|---|
| **tamtam** | **FAIL (expected)** | Repo ships unexpanded autoconf template (`%(version)s`, `%(component_name)s`) — C10/C5/C8b/C12 all fire. The *released* tarball substitutes values; building from repo needs the autotools step. D11's S rating stands, with this prerequisite. |
| distance-activity | PASS + C11 flag/warn | `exec = sugar-activity` (dead launcher on our image) but **3 sugar3 imports, 0 sugar** — stale label; likely runs as-is under `sugar-activity3`. Cheapest possible port: relabel exec. |
| labyrinth-activity | PASS + C11 flag/warn | Same pattern (4 sugar3 / 0 sugar). Same cheap fix. |
| jukebox-activity | PASS + C7 warn | Comma-separated `mime_types` list → upstream's `;`-split makes it one bogus mime. Cosmetic bug worth fixing in a port. |
| moon-activity | PASS + C11 flag | `sugar-activity-web` — confirms D11 F1: web-platform activities are outside the GTK3 image's scope. |

Also observed: AST-scanning one candidate's py2 source raised
`SyntaxWarning: invalid escape sequence '\d'` — another py2-ism signal; the
suite tolerates it (errors="replace", warn-not-crash).

## 4. What remains of WP-12 (card lane, unchanged)

The interface doc §6.1–4 session-level tests need a live Sugar session bus:
datastore write/read round-trip, icon export round-trip, clipboard
isolation, screenshot artifact, journal entry creation. Those run where the
session runs — the card (or XOs on the bench). The bundle-format half, which
is what "runnable against activity bundles on the Pi" means for D6, is done
and green. The doc's doctrine still applies when we get there: **the suite
must pass against stock OS first** — a failure there indicts the test.

## 5. How to run

```bash
# negative/positive controls (proof the suite is correct)
python3 tools/test-activity-conformance.py --selftest

# installed bundles (copy /usr/share/sugar/activities off the card/image)
python3 tools/test-activity-conformance.py activities/ --json out.json

# source trees (repo checkouts with activity.info at root)
python3 tools/test-activity-conformance.py repos/ --strict
```

Exit 0 = no FAIL; `--strict` counts warnings as failures; `--json` emits
per-bundle facts (runtime class, import census, exec target) for tables.
