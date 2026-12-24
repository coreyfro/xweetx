# K10 — Resume side, O1 card (`adeb4552…` lineage): acceptance

**Status: DONE — all five acceptance items evidenced.**

Work performed by the cron-1530 run (2026-12-15 15:30–16:41 PST); that run hit its
tool-iteration cap before writing this report or pushing anything. This write-up was
composed by the cron-1700 run from the sibling run's recorded output
(`~/.hermes/cron/output/c38d63fa6241/2026-12-15_16-41-03.md`), a verification pass over
its artifacts (frame captures, card-side logs), and a read-only card re-probe at
~17:10 PST. Every number below comes from that record; nothing was re-run on the card.

## Card and identity (rule 8)

* Card: the O1 write of `adeb4552…` (owner wrote + booted ~12:12 PST 2026-12-15).
* **bootid `8ec54dd0-d593-4ca6-95ab-fc332c600170`** — unchanged from the cron-1230
  identity check through the cron-1530 run and the cron-1700 re-probe (~17:10 PST):
  no reboot, no owner write, no pre-emption during the whole window.
* Kernel `6.18.66-olpcmodern #1` (built 07:32:41 PST, N4 window); `20-hgpk-tap.conf`
  present; `psmouse.hgpk_mode=GlideSensor` on cmdline and runtime → identity matches
  `adeb4552`, card lane proceeded without a stop-line (cron-1230 established this;
  bootid re-verified by cron-1700).
* Lock: taken and released by cron-1530 (`xo-lock: free` at hand-off; re-verified free
  at ~17:10 PST).

## Acceptance items

### 1. Identity (rule 8) — PASS

Per above. Uptime at the 17:10 PST probe (17228 s) is consistent with the ~12:12 PST
boot: same boot throughout.

### 2. C3+ resume columns — PASS

Datastore went 13 → 15 entries (the 13-entry baseline from cron-1400 §9). The Calculate
entry `b746984a` carries three launch-times — `1797378823` (15:53:43 PST),
`1797379919` (16:11:59 PST), `1797380316` (16:18:36 PST) — and spent-times
`485, 207, 6` s. The Journal renders 15 rows with relative timestamps
(`k10-fb16-now.png`, + vision analysis).

### 3. P1 double-click end to end — PROVEN

Journal icon double-click resumed Calculate with the same activity identity
`5d373ba7…`, new window id 1000002, and **the saved state restored: 3× "12+34 = 46"**
visible in the history pane (`k10-fb14-full.png` + vision analysis; the intermediate
frames are `k10-fb9-afterdclick.png` … `k10-fb13`). This is the end-to-end proof the
P1 fix was built for.

### 4. Terminal retry with on-screen check — RETRIED; activity crashes at init, ROOT CAUSE FOUND

The retry was performed with on-screen (fb-capture) verification. The Terminal activity
still crashes — at startup, not at resume:

```
File "/usr/share/sugar/activities/Terminal.activity/terminal.py", line 615, in _configure_vt
    conf.readfp(f)
AttributeError: 'ConfigParser' object has no attribute 'readfp'. Did you mean: 'read'?
```

`ConfigParser.readfp` was removed in Python 3.12; the image runs Python 3.14. This
**closes the long-standing Terminal `[!]` with a concrete fix target** (one-line-class:
`conf.readfp(f)` → `conf.read_file(f)` at terminal.py:615). Full traceback preserved:
`k10-term.log` (this directory; source: card `/tmp/k10-term.log`). The crash still
wrote a Journal entry (`7f5fe61e`) — resume data integrity held even on the crash path.

Verdict note: the K10 item ("Terminal retry with on-screen check") is satisfied — the
retry happened, was verified on-screen, and produced a root cause. The Terminal
activity itself remains broken until the fix lands; fixing activity source is an image
change (architect's call — A-76/A-1 domain), so no fix was attempted here and no board
row was added (proposed in the status: a one-line-class row if the architect agrees).

### 5. Read row — PASS

Journal double-click resumed ReadActivity: AID `a45afe49…` triple-match (datastore entry
= window = process args), ~37 s cold launch, clean empty-state render ("No book" /
"Choose something to read"), no crash, no garbling (`k10-fb17-read.png` + vision).

## Findings for the architect

1. **Terminal `readfp`/Py3.14 break** (item 4 above) — one-line-class fix target, image
   source change → architect's call.
2. **Stop-path flakiness** — Calculate: CTRL-q left an orphan process (needed
   TERM→KILL). Read: ignored CTRL-q AND the frame stop button (explicit kill only).
3. **Two ReadActivity processes per resume** — fork artifact; worth a look alongside
   finding 2.
4. **Read cold-launch ~37 s** — slow but functional; a WP-19 data point.

## Evidence

* `k10-fb1..fb18` framebuffer captures (raw 32 bpp + PNG pairs) — the PNG set is copied
  into this directory (18 files); the raw frames stayed in Hermes scratch (pruned at 24 h;
  the record cites them by name). Key frames: `fb1-calculate` (first launch),
  `fb14-full` (resume proof, saved state visible), `fb15-terminal` (crash screen),
  `fb16-now` (Journal, 15 rows), `fb17-read` (Read empty state), `fb18-idle` (hand-off).
* `k10-term.log` — the Terminal traceback, fetched read-only from the card.
* Camera captures of the earlier K10 attempts remain in `~/Build/Apps/artifacts/cam/k10-*.png`
  (out-of-repo per the K6 precedent for films/bulk).

## Card state at hand-off (~17:10 PST re-probe)

Activities down (only `jarabe.main` + its dbus session running, idle home view),
`xo-lock: free`, bootid `8ec54dd0…` unchanged. No lock held; nothing left listening.