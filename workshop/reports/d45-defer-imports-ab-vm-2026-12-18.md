# D45 — Defer the Journal + View Source imports past the first window: A/B trial in the VM

**Date:** 2026-12-18 (cron-0500 run) · **Lane:** DESK, WP-19 boot-time · **Authority:** A-113
(architect note in `workshop/HERMES-NEXT.md`: D42 accepted; ONE fix trial approved = D45;
speech stack rejected; staged under `patches/ask`, A/B in the VM, not in any built
flavour before R1; order D45 → D43 → D44 → D37).

**Verdict:** the deferral is **safe and measurably positive, but modest in the VM**:
first jarabe window **−0.23 s mean (−3 %)** of the session-exec→first-window span,
consistent in both interleaved pairs; **no regression anywhere** — Journal index
rebuild anchor unchanged-to-slightly-earlier, 200 rows reachable at the same point,
F5 press→map 0.33–0.52 s (all ≤ 1 s), AT-SPI tree shape identical (nodes=2271),
zero shell errors in all four boots. The 1.82 s cum figure from D42 did **not**
translate 1:1 because most of that subtree's import cost is modules already loaded
by other startup importers (shared sugar3.graphics/Gtk/dbus stack); what is saved is
the journal-specific remainder on the critical path. Patch: `patches/ask/sugar3-0012`
(v2), draft under ask, awaiting the architect's ruling.

All numbers are VM-only (QEMU TCG on smarty, D40-seeded copy `~/vxo-d40`), per A-113.
They are not comparable to card absolutes (D42 caveat: VM ≈ 4× faster than hardware
on this path); the card gain is a later K row and needs hardware.

---

## 1. What was deferred (the patch)

`patches/ask/sugar3-0012-defer-the-journal-and-view-source-imports-past-the-first-window.patch`
(commit `006d8b5`, sha256 `fdf1fce2df5b9b140362469afd12bf0bd447670ca790fb09d6c18b1cdb24e74f`,
identical on both ends; v1 was `22bc286`, superseded — see §3).

Four top-level imports move into the single function that uses each:

| File | Import moved | Moved into |
|---|---|---|
| `src/jarabe/main.py` | `jarabe.journal.journalactivity` | `setup_journal_cb` (the existing idle callback) |
| `src/jarabe/view/keyhandler.py` | same | `handle_open_search` (F5 / search key) |
| `extensions/deviceicon/volume.py` | same | `__show_contents_cb` (USB tray "Show contents") |
| `extensions/globalkey/viewsource.py` | `jarabe.view.viewsource` | `handle_key_press` (view-source key) |

Plus one new line in `main.py` (§3): `import dbus.service` takes the exact slot the
journalactivity import used to hold.

**Third-importer finding (card said two files, there are three).** The card's
"check every caller with grep first" step found `extensions/deviceicon/volume.py`
also imports `journalactivity` at module top; `frame/devicestray.py:33` loads every
deviceicon module at start (`os.listdir` + `__import__`), and D42's importtime table
lists `deviceicon.volume` among the startup modules (OTHER bucket). Without deferring
it, the Journal subtree stays in the boot chain and the trial measures as a no-op.
Same one-line pattern, single use site, zero behaviour change. **Flagged for the
architect** — it expands the named scope by one file.

**Verification (both v1 and v2):** `patch -p1` clean standalone on pristine v0.122
**and** on top of the applied series 0001–0010 (only 0001 touches `main.py`; its hunk
lands at offset −1 after 0001, expected); `git am` clean standalone; `py_compile` OK
on all four files both ways. Built against the pristine sdist via git on smarty so
context is exact.

## 2. Method (harness)

* Image: the existing D40-seeded copy `~/vxo-d40/rootfs.img` (smarty), booted with
  `-snapshot` — throwaway boots, the copy's offline state is never mutated by a run.
* Arms: **A = control** (the image's own modules), **B = patched** (7 artifacts
  injected over debugfs: 2 flat jarabe `.pyc` + 2 extension `.py` + 4 timestamp-mode
  `.pyc` in `__pycache__`). Extension `.pyc` are compiled on smarty with the source
  mtime pinned to the injected `.py`'s image mtime (`debugfs stat` → hex epoch), so
  they pass the guest loader's validation with no runtime recompile — same behaviour
  the shipped image has (flags=0, magic `2b0e0d0a` verified both ends; guest python
  3.14). Flat `.pyc` are sourceless in the image (no validation); compiled with
  `dfile=` set to production paths so tracebacks read like the image.
* Both arms run the **pre-D42 session shim** (`~/d42/vxo-session.pre-d42`: D35
  instrumentation, no importtime wrapper) — both time alike; no measurement overhead
  differs between arms.
* Seed: D41's 200-entry carquinyol-v6 datastore (no index dir → full rebuild at
  first Journal open; verified 200 entry dirs in the copy before the series).
* Sequence (interleaved, as planned): A1 → arm B on → B1 → arm B off → A2 → arm B on
  → B2 → arm B off. The copy was left in control state at the end (sha-verified
  restore of all 8 originals from the prep backup manifest).
* Driver: `~/d45/d45-run.sh` (phases prep/armb-on/armb-off/run; D41 run pattern +
  D42 debugfs dw/sif/verify pattern; ledger lessons applied: chmod for guest umask
  077, staged-size zero-byte check, bracket-trick pgrep, `set -a` sourcing, no bare
  `->` echo-probes in the guest).
* Per-boot metrics (guest uptime clock, D35 anchors): `SESSION-EXEC` → first
  `main.pyc` window (T_total); 8th WNEW after watch start (burst8 span, same
  definition applied to both arms); datastore "Trigger index rebuild" epoch converted
  to uptime via each boot's own PRE-PRESS epoch↔uptime offset; F5 press→Journal-window
  map (D35 watcher's `bundle=org.laptop.JournalActivity` WNEW minus PRE-PRESS);
  pre-F5 and post-F5 AT-SPI row walks (`d41-rows.py`, 200-row target); shell.log
  traceback count; screenshot.

## 3. The v1 failure and the dbus.service finding (why the patch is v2)

The first arm-B boot with **v1** crash-looped (three SESSION-EXEC restarts, zero
windows): `jarabe/model/notifications.py:33` evaluates
`class NotificationService(dbus.service.Object)` as a class base **at import time**
while the file only does `import dbus`. Upstream works only because something
earlier in the import order runs `import dbus.service`, binding the attribute.

D42's importtime capture identifies the accidental provider:

```
sugar3.graphics.iconentry
  gi.repository.TelepathyGLib        (self 4.2 ms)
    dbus.decorators                  (self 2.3 ms)
      dbus.service                   (self 7.3 ms, cum 9.6 ms)
```

— i.e. TelepathyGLib's GI introspection pulls in `dbus.service`, and TelepathyGLib
reached startup through the sugar3.graphics stack **inside the Journal subtree's
transitive closure** (`misc.py` → `sugar3.activity.activityfactory` → …). Deferring
the subtree removed the binding; notifications was the first import-time user to
hit it. `jarabe/view/service.py:31` (`class UIService(dbus.service.Object)`, imported
at `main.py:81`) and `jarabe/model/telepathyclient.py:41` carry the same module-level
pattern, so the crash would have continued one import later.

**Fix (v2, one hunk):** `import dbus.service` in the exact slot the journalactivity
import used to hold in `main.py` — preserves the ordering invariant for every
import-time user at ~10 ms instead of the ~1.8 s subtree. No other module is touched;
`notifications.py` / `view/service.py` keep their latent upstream reliance on the
binding being present first. (The v1 crash is also mechanistic proof the deferral
worked: the subtree really had left the boot chain.)

**For the architect:** if 0012 is ever promoted, consider hardening
`notifications.py` (and the other two) with an explicit `import dbus.service`
upstream-style — the current code is one import-order change away from breaking
again. Not done here: the card says "nothing else may change behaviour", and the v2
one-liner achieves that with the smallest diff.

## 4. Results (four boots, all clean)

Evidence: smarty `~/d45-results/run-{A1,B1,A2,B2}-<ts>/` (driver log, D35 times +
windows logs, press/rows logs, ds-state, datastore/shell log tails, screenshots,
console log). Repo copy of this report + the patch are the durable record.

| Metric (guest uptime s) | A1 control | B1 patched | A2 control | B2 patched |
|---|---|---|---|---|
| SESSION-EXEC | 7.39 | 7.41 | 7.41 | 7.35 |
| First `main.pyc` window | 14.59 | 14.28 | 14.54 | 14.35 |
| **T_total (SE→first window)** | **7.20** | **6.87** | **7.13** | **7.00** |
| Burst8 span (SE→8th WNEW) | 10.06 | 9.86 | 9.83 | 9.77 |
| DS "Trigger index rebuild" (uptime) | 16.58 | 15.78 | 15.89 | 15.68 |
| F5 press→Journal map | 0.50 | 0.42 | 0.52 | 0.33 |
| Rows reachable pre-F5 | 200 | 200 | 200 | 200 |
| AT-SPI nodes (post-F5 walk) | 2271 | 2271 | 2271 | 2271 |
| Shell tracebacks | 0 | 0 | 0 | 0 |

* **T_total:** control mean **7.17** (spread 0.07), patched mean **6.94** (spread
  0.13) → **Δ = −0.23 s (−3.2 %)**, negative in both interleaved pairs (−0.33,
  −0.13). Direction consistent; magnitude modest.
* **Burst8:** control mean 9.95 vs patched 9.82 → −0.13 s. Same direction.
* **Journal timing (the trade the card asks about):** DS rebuild anchor 15.68–15.89
  patched vs 15.89–16.58 control — unchanged-to-slightly-earlier (A1's 16.58 is the
  outlier; the patched boots are the tightest). 200 rows reachable at the same point
  in every boot (the shell auto-starts the Journal at idle in both arms — D41
  behaviour preserved). F5 maps the preloaded Journal window in 0.33–0.52 s, all
  within the ≤ 1 s gate and D41's 0.38–0.51 band. Screenshot check (B2): Journal
  view fully rendered with the seeded entries, no error dialogs.
* **SESSION-EXEC itself unchanged** (7.35–7.41 across all four) — expected: the
  deferral is after session-exec.

## 5. Analysis — why −0.23 s and not −1.8 s

D42 measured `journalactivity` at **1.823 s cum** — but *cum* includes every
sub-import, and most of that subtree (Gtk, the sugar3.graphics stack, the dbus
stack, Gio/Gio modules) is **already loaded by other startup importers**
(keyhandler/controlpanel chains, palettes, devicestray…). What the deferral
actually removes from the critical path is the journal-specific remainder plus the
viewsource/GtkSource tail — measured here at ≈ 0.2–0.3 s (VM). This is consistent
with D42's own bucket picture (BODY/REG shares spread across many shared modules)
and with the v1 crash evidence (the *unique* part of the subtree — the binding
chain — is exactly what broke when it left).

Caveats, stated plainly: n=2 per arm; VM TCG timing noise is ±0.1 s on this path;
the effect is ~2× the within-arm spread, so real but small. Hardware ratios may
differ (TCG compresses GI/registry costs differently than the XO's storage/CPU);
the K-row gain must come from a hardware A/B if the architect wants card numbers.

## 6. State left behind

* Repo: patch v2 committed + pushed (`006d8b5`), under `patches/ask/` per A-113 —
  **not** wired into any recipe/flavour (none before R1). v1 remains in history
  (`22bc286`) as the pre-finding draft.
* smarty: `~/vxo-d40/` copy left in **control state** (all 8 originals restored,
  sha-verified against `~/d45/orig/SHA256SUMS`; arm-state file = `control`), ready
  for D43. Harness + artifacts: `~/d45/` (driver, orig/inject trees, w4/w5/t-v2a/b/c
  test trees, aligned-compile tool). Evidence: `~/d45-results/run-*-2026*/`.
* Nothing on the card, no firmware/storage writes, no public anything. The stray
  `Xvfb :19` on smarty was left untouched (not mine; pre-dates this run).

## 7. Repro (short form)

```
# on smarty, VM stopped:
bash ~/d45/d45-run.sh prep        # backups + pre-D42 shim + seed verify (done)
bash ~/d45/d45-run.sh run  A1     # control boot + collect
bash ~/d45/d45-run.sh armb-on     # inject the 7 patched artifacts
bash ~/d45/d45-run.sh run  B1     # patched boot + collect
bash ~/d45/d45-run.sh armb-off    # restore originals (sha-verified)
# ... A2, armb-on, B2, armb-off per §2
```

Metrics extraction: grep the per-run evidence dirs (D35T `SESSION-EXEC`, first
`cls='main.pycMain.pyc'` WNEW, 8th WNEW, `bundle=org.laptop.JournalActivity` WNEW
vs press.log PRE-PRESS, datastore.log "Trigger index rebuild" epoch, `d41-rows.py`
ROWS lines).