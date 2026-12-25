# K42 — the zygote, timed properly (A-265)

Row: workshop/TASKS.md K42 (P1, CARD, dep K8, A-265).
Card: XO-1 .152, boot_id `96e1c09e-149f-4ead-ba33-8f1ac1b3a79c`, i586, session user `olpc`.
Run: CRON-0100, Fri 2026-12-25 01:00–02:25 PST (card clock ≈ UTC: phases 09:23–10:23).
Harness: `/root/k42-tools/k42-run.sh` (staged from `~/.hermes/cache/scratch/k42-run.sh`, sha256 `57e69456…`), timer `tools/xlaunchtime.py` (sha256 `dbaf25cf…`), marker scanner `zscan.py` (`564bd08a…`). Phases: pre → smoke → matrix → memab → writesave → teardown. All gates PASS; teardown "card left as found".

smarty (A-264 §1, read-only, 02:23 PST): load 1.43/1.31/1.18; Mem available 13 G; swap used 9 G; /home 46 G free (96 %); top CPU `gufo serve` (model server) 46.3 %, kworkers 5.4/3.3 %; VMs 0; build none. Model server untouched (shared-mode rules respected; nothing built).

## Architect's review (A-267): ACCEPTED. The zygote goes into v0.2

- Recomputed from `launches.csv`: 13.59 to 11.98 s, 1.60 s or 11.8% faster; no overlap between the two sets.
- **Resume works.** `resume-window.png` shows `k42m7x9q` in the reopened document. The capture is a 16-bit framebuffer read as
  32-bit, so the picture is doubled and the dark band is an artefact of that. Save by Stop, then resume: proven.
- **Where the missing 0.8 s went.** Wall time minus the activity's own CPU is 1.62 s with the zygote and 0.81 s without (medians). The
  difference is mostly the client: a whole Python has to start only to say "please fork". N67 replaces it with a small C program.
- **Memory at idle isn't free:** both pairs show about 6.5 MB less available with the zygote up and nothing open. With two activities
  open there is no difference.

## Question

Does the WP-13 zygote make activity launches faster on the real XO-1, measured with a
clock that does not quantise (A-265 §2: K8's ~2.5 s polling clumped every time; its
−2.35 s / −14.9 % was direction-only), and does it cost memory (K8 ran the zygote in
both arms; A-265 §4 requires a no-zygote B arm)?

## Method

- Timer: `tools/xlaunchtime.py` — prints `READY <uptime>` (caller polls for READY
  *before* t0, outside the window), then blocks in `select()` on the root window
  (CLOCK_BOOTTIME, same as /proc/uptime); prints `MAPPED <uptime> <winid>` on the
  activity's first real map. **No process polls during the launch window**; pid and
  memory are read only after MAPPED. Timer step on this card ≈ 0.01 s (see histograms).
- Arms: with = bind-mount D26 client (`0.2-d26`) + zygote up; without = stock client,
  **no zygote process at all** (gate asserts absence) — fixes K8's defect (A-265 §4).
- Matrix: Calculate, Write, Paint, TurtleBlocks × 10 each way, interleaved
  without/with/with/without. 80 launches, 0 failures.
- Memory: A B B A order (A = zygote + both through it; B = no zygote), caches dropped
  and zram swapoff/swapon before each; MemAvailable + zygote PSS + swap counters.
- Save leg: type marker `k42m7x9q` in Write (through zygote), Frame Stop, find the new
  Journal entry, resume, see the marker (A-265 §5: save-by-Stop, no save dialog).

## (1) Launch times — keep-rule PASS

Median [min–max], n=10 per arm/activity; s = READY→MAPPED:

| activity    | without        | with           | Δ s  | Δ %  |
|-------------|----------------|----------------|------|------|
| Calculate   | 13.59 [13.49–16.05] | 12.07 [11.96–12.23] | 1.52 | 11.2 % |
| Write       | 14.68 [14.59–15.60] | 13.06 [12.99–13.14] | 1.62 | 11.0 % |
| Paint       | 13.54 [13.46–14.38] | 11.94 [11.86–12.05] | 1.60 | 11.8 % |
| TurtleBlocks| 13.29 [13.23–14.04] | 11.59 [11.44–11.77] | 1.70 | 12.8 % |
| **POOLED**  | **13.59 [13.23–16.05]** | **11.98 [11.44–13.14]** | **1.60** | **11.8 %** |

- **KEEP-RULE (≥10 % on every activity's median): PASS** (11.0–12.8 %).
- **Complete separation**: max(with) 13.14 s < min(without) 13.23 s — all 40 with-arm
  launches faster than all 40 without-arm.
- CPU seconds at MAPPED (median, child's own — a just-forked child has utime+stime = 0,
  verified on-card): pooled 12.77 → 10.37 = **−2.40 s** (Calculate −2.38, Write −2.46,
  Paint −2.40, TurtleBlocks −2.50). Consistent with the 2.70 s preload (A-263).
- Histograms (0.25 s bins): without spread 2.82 (p10 13.26, p90 14.72), with spread
  1.70 (p10 11.56, p90 13.06). Adjacent-value gaps median 0.01–0.02 s, max 0.59–0.76 s;
  identical-value pairs 7/6. **No 2.5 s clumps** → the spread is real, the timer is not
  the quantiser (A-265 §2 satisfied).
- Observation (not a claim): wall Δ (1.60 s) < CPU Δ (2.40 s) — the skipped preload CPU
  does not convert 1:1 to wall time (some work overlaps; the activity's own startup
  dominates the remainder).

## (2) Memory — no measurable cost, no swap (A-265 §4)

`memory.csv` (MemAvailable_kB / zygotePSS_kB; SwapFree full 114728 and pswpout Δ 0 in
**every** row → no swap used in any scenario; "no more swap than B" trivially PASS):

| label  | MemAvailable | zygotePSS | note            |
|--------|--------------|-----------|-----------------|
| A1-pre | 142108       | 10655     | idle zygote     |
| A1     | 97780        | 7382      | + Calculate+Write |
| B1-pre | 148528       | —         | no zygote (gate) |
| B1     | 97676        | —         | + Calculate+Write |
| B2-pre | 129764       | —         |                 |
| B2     | 97212        | —         |                 |
| A2-pre | 122988       | 10650     |                 |
| A2     | 96684        | 7371      |                 |

A vs B MemAvailable Δ ≈ 0.2 MB (B1↔B2 varies 0.46 MB, A1↔A2 1.1 MB → within
between-scenario noise). Idle zygote ~10.6 MB PSS, dropping to ~7.4 MB with an activity
open (shared preloaded pages). zram constant (compr 63 kB, max 20480 kB).

## (3) Save-by-Stop + resume — save PROVEN; resume window opens via the zygote hit path; marker visibility needs eyes

- Save: Write launched through the zygote (hit, act pid 23531, s=13.11), marker
  `k42m7x9q` typed, Frame Stop (node box 1056,0 69×69 → centre double-click). Journal
  194 → 195 entries. New uid `e3735756-05be-4e77-a8ff-b00828bb99f1`, title
  "Write Activity", mime `application/rtf`, file
  `/home/olpc/.sugar/default/data/e3735756-…_q5vuce5t`, 2443 bytes, head `{\rtf1\a`.
  **Marker present in the saved file**: `…\ltrch k42m7x9q` (zscan + direct grep).
- Resume: the Journal UI path is blocked by a phantom-window state (see bugs #5/#6):
  the Resume button is SHOWING per AT-SPI but receives no pointer events (the Journal
  X window 0x600060 is unmapped while jarabe believes it is shown — a K8 `xshow --hide`
  side effect; XMapWindow+XRaise did not restore routing). The official D-Bus path
  works: `org.laptop.Journal.LaunchBundle(org.laptop.AbiWordActivity, <uid>)` →
  `(true,)` → Write window c00002 opens, **as a zygote child** (pid 23971, fork-no-exec;
  hit line in the activity's own log: "zygote hit, child pid 23971 (client 0.2-d26)").
  This is an 81st launch, all-through-the-zygote hits.
- **Marker on the resumed window: NOT visually confirmed.** Vision backend down
  (A-258 protocol). fb captures committed (`resume-window.png`, pre-resume
  `diag-screen` pair on card); pixel forensics on the stable frame (two captures
  md5-identical) finds no text cluster anywhere — the document area renders blank,
  with an unexplained full-width dark band at y≈450–680. Either LaunchBundle opened a
  fresh (empty) Write rather than loading the entry's file, or the resumed render is
  anomalous. **Needs eyes** (owner or a vision-up rerun of leg 3). The durable proof
  stands at file level: the marker is in the saved RTF and the entry resumes to a
  window through the zygote.

## Harness bugs found (for the architect)

1. **BusyBox has no `comm`** — the writesave uid-diff used `comm -13`, which errored
   (`sh: comm: not found`) and made the harness report "NO-NEW-ENTRY" **falsely**. The
   entry existed (194→195); found via awk-safe diff + `grep -A8`. Card lesson recorded.
2. **Wrong bundle needle**: Write's bundle is `org.laptop.AbiWordActivity`, not
   `org.laptop.Write`. The hardcoded `WRITE_BID` made the writesave window-closed check
   a false positive (always COUNT 0 — though the Stop did work: the entry proves the
   save), and `journal_open.py`'s NEEDLE wait was waiting for a needle that never
   matches. (The resume failure itself was real: no window, no fork in the zygote log.)
3. **Empty `-a $AID` collapses** — with no `activity_id` in Write's activity.info,
   `-a $AID <file>` became `-a <file>`: the client took the file path as the activity
   id → the child died with `ValueError: Invalid bus name 'org.laptop.Activity/home/…'`
   (`[zygote-child] launch failed`, zygote log). My direct-open attempt; logged as
   `openfile-attempt.log`. The matrix phases were unaffected (dangling `-a` tolerated).
4. **Launch-log permission (cosmetic, likely also in K8)**: the zygote child tries to
   open its stdio log under root-owned `/root/k42-out-*/` → `[Errno 13] Permission
   denied` → child runs on inherited stdio. Hit detection unaffected (the client's hit
   line lands in the harness log via the caller-side redirect).
5. **`SESSION_MANAGER` not set** in the minimal launch env → activity warning
   (`Failed to connect to the session manager`), cosmetic; same shape as K8.
6. **Phantom Journal window** (blocks UI resume): K8's `xshow --hide` unmaps the
   Journal X window while jarabe keeps its internal "shown" flag; later ShowObject
   reveals it only logically (AT-SPI SHOWING, properties present) but pointer events
   route to the frame window beneath. XMapWindow+XRaiseWindow does not restore routing.
   Workaround used: `LaunchBundle` over D-Bus. Worth an architect note for any future
   UI-resume work on this image.

## Verdict

**K42 keep-rule PASS.** With properly instrumented timing (no polling during the launch window, ~0.01 s clock), the zygote saves **1.60 s pooled (−11.8 %)** on launch, with complete arm separation and every activity ≥ 10 %; CPU at MAPPED drops 2.40 s. Memory cost: none measurable, no swap in any scenario. Save-by-Stop proven end-to-end at file level; resume reaches a window through the zygote hit path (marker visibility pending eyes — vision backend down, captures committed).

**Correction (A-267 §2):** the marker visibility is RESOLVED — `resume-window.png` plainly shows `k42m7x9q` in the reopened document; save-by-Stop + resume is proven, not pending. The "blank document" was a capture artefact: the fb was a **16-bit read as 32-bit** (doubled picture, false dark band). v0.1 runs at 16 bits: **decode fb captures as RGB565, 1200 pixels, 2400 bytes a line** — the rule for every future capture on this image.

K8's direction-only result (−2.35 s / −14.9 %) is superseded: the properly timed figure
is −1.60 s / −11.8 %.

## Evidence

- `workshop/reports/k42-evidence/launches.csv` — 80 launch rows + header (s, cpu@mapped, hit, actpid per launch).
- `workshop/reports/k42-evidence/memory.csv` — A/B memory scenarios.
- `workshop/reports/k42-evidence/run.log` — full phase log (pre/smoke/matrix/memab/writesave/teardown).
- `workshop/reports/k42-evidence/phase-matrix.log`, `phase-memab.log`, `writesave.log`, `uids-before.txt`, `uids-after.txt`, `journal-after.txt`, `openfile-attempt.log`.
- `workshop/reports/k42-evidence/resume-window.png` — resumed-window fb (vision-down capture; A-258 protocol). Pre-resume pair: card `/root/k42-out-20261225/diag-screen{,2,3-resumed}.fb`.
- Analysis: `~/.hermes/cache/scratch/k42-analyze.py` (medians, separation, keep-rule, histograms).
- On card (not committed): `/root/k42-out-20261225/` (raw fb captures, phase logs), `/root/k42-tools/` (harness + staged tools), `/tmp/k42-openfile.log`.
- Commit trail: this run `cbf6a6a` (status recovery) → `73d93b1` (in-progress status) → this report commit.