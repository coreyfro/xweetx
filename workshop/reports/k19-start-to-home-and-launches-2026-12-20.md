# K19 remaining legs: start-to-Home A/B, Calculate/Paint launches, intro visual state — plus the intro-found resolution (A-158 §3)

Run: cron-1130 (2026-12-20, 11:30→~14:00 PST / 19:30→22:00 UTC). Worker: Hermes agent (Pi, `systems`).
Card: XO-1 @ 192.168.3.152 (enp0s15f5u2), image v0.1 candidate `199f048b`, BEETX 2026.02.3-dirty, i586.
Kernels: 6.18.68-olpcmodern (tag 618, active/default) and 7.3.9-olpcmodern-k73d61 (tag 73d61, alternate slot `bzalt.xo1`).
Session: Xorg :0.0 + `xweetx-session` → `jarabe.main` (olpc) → `metacity` (child of jarabe). fb0: 1200x900 XRGB8888, stride 4800, 4,320,000 B/frame (A-61).
Docs state at run start: HEAD `9befcb7`; mailbox quiet; A-155/A-156/A-157 already acked by the 10:00 run. Mid-run the architect posted **A-158** (`9ca860d` + `44a049a`, pulled during this run) — acked in STATUS below; §3 of A-158 was executed and is Part 4 here.
Owner presence: `who` empty before every card action batch (checked each time).

## Part 1 — First-boot intro: FOUND, completed, persistence PROVEN

**State at run start (19:45 UTC):** the card was sitting on Sugar's **first-boot intro wizard** (colour step), boot_id `21f957ab` (the 11:08 PST reboot from the 10:00 run), up ~30 min at that point and on the wizard since the owner's first boot (~08:57 PST; the intro had never been completed — reboots do not complete it). Evidence: `find_node "change color"` → `HIT 530 369 140 17`; fb capture `intro-1-color-step.png` ("Click to change color:" + friend glyph + Back/Next).

Every earlier K19 test was SSH-level (kernel A/B, pad devices, sysfs, XTEST keys into a plain window), so those results stand — **except** the 10:00 run's grabbed-key checks, which ran against the unfinished-intro state. That is resolved in Part 4 (A-158).

**Walk (established 00b-intro.sh / A-93 procedure; tools staged under `/tmp` per the D28 bug-8 `/root`-traversal fix):** 3 iterations, clicks logged (`walk.log`):
1. colour step → `Next` double-clicked at (1136, 860);
2. grade step ("Select grade:", 11 stick figures) → Adult-figure region clicked per the 00b recipe at (1047, 420), then `Done` double-clicked at (1136, 860);
3. no gender step observed (matches the c1ddc867 observation); wizard markers gone from the AT-SPI tree after 8 s → `PASS intro-gone`, 0 FAIL.

Completion wrote state: `owner.key` created + `favorite_activities` updated (19:50 UTC); `gsettings get org.sugarlabs.user nick` → `'OLPC user'`.

**Persistence: PASS.** Every boot since (cycles 1–8 + the final return reboot; both kernels; 10+ reboots total) went **straight to the Home view** — no wizard ever reappeared. Visual record: `intro-1-color-step.png`, `intro-2-grade-step.png`, `home-after-intro.png` (Home ring: Calculate 12 o'clock, Chat, Maze, grid icon, Paint, Turtle, Write; central friend glyph; toolbar with search box + view toggles + hamburger). Evidence dir: `workshop/reports/k19-launch-evidence-2026-12-20/`.

## Part 2 — Start-to-Home A/B (K19 core remaining item; R1 claim 11 card basis)

**Method** (Pi-side `k19-boot-cycle2.sh`, scripts + raw outputs in `~/.hermes/cache/scratch/k19-legs-20261220/`):
- T0 = `reboot` command issued over SSH from the Pi (includes the Linux shutdown + OFW phases).
- Poll every ~2 s: ssh probe confirming a NEW boot_id (old-sshd-still-up guard), then `ps` for Xorg + jarabe.main. T_mech = both present, confirmed on two consecutive polls.
- Visual-home: fb captured every ~4 s after T_mech; verdict PAINTED = mean ≥ 50 AND span > 30 (rejects the black-screen-with-cursor phase, mean ≈ 0). Every PAINTED frame vision-confirmed as the Home ring (e.g. cycle 3: mean 181.9).
- Phase decomposition (cycle 1, uptime arithmetic): T0 → kernel start ≈ 30 s (shutdown + OFW); kernel start → sshd/X/session ≈ 20–25 s — consistent with kernel-ab's `sshd_up_s` 19.60 medians under that harness's own t0 reference (different reference points; not directly comparable, both internally consistent).

| cycle | kernel | sshd_up_s | mech_s | visual_home_s | boot_id |
|---|---|---|---|---|---|
| 1 (pilot) | 618 | 54.8 | 58.2 | not polled (painted by ~+135 s) | 5d1c0f31 |
| 2 | 618 | 54.7 | 58.8 | bracketed >91 s (early detector bug, see note) | b6069760 |
| 3 | 618 | 54.6 | 57.9 | **97.9** | 810db5ac |
| 4 | 618 | 49.0 | 56.7 | **95.9** | f7b61e08 |
| 5 | 618 | 49.5 | 57.2 | **96.5** | 7825fa78 |
| 6 | 73d61 (trial) | 53.6 | 57.6 | **96.8** | b4c4c370 |
| 7 | 73d61 (trial) | 54.0 | 57.4 | **97.5** | caaa7fe0 |
| 8 | 73d61 (trial) | 52.2 | 57.6 | **98.0** | 0de11417 |

**Medians of the measured sets (n=3 per kernel):**
- 618 (cycles 3–5): sshd_up **49.5 s**, mech **57.2 s**, visual-home **96.5 s**
- 73d61 (cycles 6–8): sshd_up **53.6 s**, mech **57.6 s**, visual-home **97.5 s**

**Equivalence:** visual-home Δ = 1.0 s (~1 %); ranges overlap (618: 95.9–97.9; 73d61: 96.8–98.0). mech Δ = 0.4 s, ranges overlap. sshd_up medians differ by 4.1 s but per-boot ranges overlap (49.0–54.8 vs 52.2–54.0) and the 618 arm is bimodal (cycles 1–3 ≈ 54.7; cycles 4–5 ≈ 49.2 — consecutive-reboot runs), most plausibly shutdown-phase variance inside the ~30 s T0→kernel-start window; no kernel-caused difference claimed. **Verdict: kernels equal on the stable end-to-end metrics; start-to-Home card medians of 3 exist for both kernels → R1 claim 11's K19 basis is satisfied** (equality documented; the VM's 17.70 s boot→Home (D62) is a VM ceiling — real hardware takes ~96 s to a *painted* Home, disclosed here so nobody compares across bases).

**Boot phase structure (new observation, useful for O14 expectations):** T_mech (~57 s) → painted Home (~96 s) is a **black screen with a centered white cursor** (X up, Sugar frame still importing its windows on the Geode). Evidence: `boot-black-with-cursor-t91s.png` (cycle 2, +91.0 s, mean 0.1, vision-confirmed black + cursor) → `boot-home-painted-t98s.png` (cycle 3, +97.9 s, mean 181.9). Detector note: cycle 2's first NONBLANK verdict (span > 30 only) false-positived on that cursor frame; the mean ≥ 50 requirement was added and cycles 3–5 measured clean.

## Part 3 — Calculate / Paint launch legs

**Path discovery (feeds G1/O14 context):** in the Favorites (ring) view the ring icons are **unnamed in AT-SPI** — full tree dump shows 9 empty-name panels; `find_node Calculate/Paint` → no HIT. This explains V1's 4/4 ring-launch TIMEOUTs. The toolbar exposes **named** radio buttons (`Favorites view`, `List view`; single click works, double does not — V1), and **list view materializes named `table_cell` rows**: `Calculate Maths` (113, 61, 309x54), `Paint Documents, Media, Art` (113, 285, 309x54); census 63 → 107 nodes. All launches below went through list view (the HANDTEST-sanctioned path for off-ring activities, and the only AT-SPI-reliable one on this build).

**Measured launches:**

| method | activity | elapsed | criterion | notes |
|---|---|---|---|---|
| k16 harness (double-click, 0.5 s poll) | Calculate | **1.266 s** | X window carrying `_SUGAR_ACTIVITY_ID` (baseline-diffed, A-93) | window + process independently verified (`sugar-activity3 calculate.Calculate`, aid `a193326c…`) |
| k16 harness (double-click) | Paint | **1.258 s** | same | `org.laptop.Oficina`, aid `a5af7041…` |
| manual single click (human path) | Calculate | **22.0 s** | window identity props (bundle) complete in tree | incl. ~2 s click_xy su-startup delay → ~20 s ± 2 |
| manual single click (human path) | Paint | **22.0 s** | same | identical pair — stable |

**Two-stage timeline (reconciliation of the 1.3 s vs 22 s gap):** click → raw X window with `_SUGAR_ACTIVITY_ID` (~1.3 s, what the k16 aid-only check sees) → window identity/mapped with splash (~20 s, what bundle-filtered tree walks see; `calculate-splash-t22s.png` shows Calculate's splash on an empty canvas at +22 s) → full UI later. The ~20 s single-click figures match the historical card range (K15-era "launches take 10–25 s"). **Open item for the architect/O14 (non-blocking):** HANDTEST's "count the seconds until the window appears" should say which moment; the owner's eye lands closest to the ~20 s splash/visible moment. Recommend O14 record both if precision matters.

**Double-instance artifact (harness finding):** every double-click launch spawned **two** activity windows/records (Calculate: aids `a193326c…` + `3440ce77…`; Paint: `a5af7041…` + `e04f8b2c…`; one live process per pair), and Stop then needed one double-click per window (Paint's first Stop click was a no-op; the second closed both). Single clicks produced exactly **one** window per launch — "each opens on first click" (HANDTEST line 6 premise) verified for Calculate and Paint. Future launch harnesses should use click-verify-retry (V1's prescription) instead of blind double-clicks.

**Journal side effect (left in place, intentional):** test launches wrote datastore entries (`b1/`, `c7/`, `org.laptop.Calculate/` under `.sugar/default/`). Realistic used state for O14; documented so nobody is surprised.

## Part 4 — A-158 verification: the grabbed-key finding is RESOLVED (card state, not an image bug)

A-158 (posted ~19:55 UTC, mid-run) hypothesised the cheap cause: `keyhandler.setup()` runs only in `_complete_desktop_startup()`, gated on (a) intro finished and (b) WM seen — and this fresh card had its wizard on screen all morning. Read-only checks in A-158's order, stop-at-first-hit:

- **i. Intro finished?** At check time: YES — `.sugar/default/` populated (datastore, favorite_activities, logs), nick `'OLPC user'`, screen = Home ring (screenshots recorded). (It had been completed at 19:50 UTC by this run, Part 1 — before the check.)
- **ii. WM seen?** YES — `_NET_SUPPORTING_WM_CHECK = 0x800002` on root (both kernels), full EWMH set present (`_NET_SUPPORTED`, `_NET_CLIENT_LIST`, `_NET_WORKAREA` = 1200x900); metacity runs as a child of jarabe.main, owned by olpc. Probe note: the first probe (`x11-wm.py`, `req_type=XA_WINDOW`) misread the property as absent; `root-props.py` (req_type=0) confirmed it present — recorded as a method lesson (don't trust a single probe); `x11-wm.py` in the card tool stash carries that misleading failure mode.
- **iii. Two shells?** NO — one `jarabe.main`, one `metacity` (child of jarabe); `dbus-launch --exit-with-session sugar` with PPID 1 is the normal orphaned bus daemon, not a second Sugar shell.

**Decisive retest (A-158 §3):** XTEST key events, brightness read from sysfs before/after:
- 618 (intro-finished session): 4x F9 → 15 → **11**; 4x F10 → **15**. HANDLER-FIRED (step 1/press; K17 reference: 15→0 in 16 presses).
- 73d61 (trial boot; intro state persisted across kernels): identical walk 15 → 11 → 15. HANDLER-FIRED.

**Resolution:** the 10:00 run's "grabbed-key handling inert" finding was **card state, not a v0.1 bug** — the intro was never finished, so `_complete_desktop_startup()` never ran: no grabs, no handler effects, nothing logged (exactly the observed evidence), reproduced across reboots (reboots don't finish the intro), and the K17 comparison was void (K17's card had a finished profile, per A-158). Per A-158 §3: **K19's functional leg is a PASS and claim 3's card basis stands on this card** (formal acceptance = the architect's; noted in STATUS). Full resolution text appended to `workshop/reports/k19-functional-checks-2026-12-20.md`.

**73d61 functional leg (was parked — now run per A-158 §3):**
- Pad (device level, K17 precedent; finger test = O14): **PASS** — input device list identical on both kernels: Power Button, EBook Switch, Lid Switch, AT Translated Set 2 keyboard, **OLPC HGPK ALPS HGPK** (i8042 serio1, input5).
- DCON mono: **PASS** — `/sys/devices/platform/dcon/monochrome` round-trip 0 → 1 → 0 on 73d61 (same device-level criterion as the 618 leg). fb content captured during mono=1 shows colour in fb memory — expected: DCON mono acts at the panel-drive stage downstream of fb; the sysfs toggle is the criterion.
- F9/F10: **PASS** (walk above).

**Other observations (reported, not pursued — rule 12):** session `shell.log` (618) shows at startup: `hgpk_mode` write `Permission denied` ERROR, transient NM `AccessPoint UnknownMethod`, metacity deprecation warning. None block the session; flagged for awareness.

## Part 5 — End state and housekeeping

- Card: running 618 = active/default, trial **not armed**, firmware `bzimage.xo1`; **lock released (free)**; `who` empty; brightness 15 (found value), monochrome 0; `/tmp` transients removed (`/tmp/k19*`, session env).
- Kept deliberately: `/home/olpc/k19t/` tool stash (session tools + `k19-tree.py`, `root-props.py`, `x11-wm.py` — session scratch, NOT blessed tooling) and `/home/olpc/xo-xtest.py` (10:00 run's precedent). Journal test entries left in place (Part 3).
- Tool sync at run start: 8 o12 tools piped to the card, sha256 verified both ends (SHA-MATCH-ALL-8).
- Owner-absence (`who`) verified before every card batch; no image/config changes anywhere (rule 12); nothing sent anywhere public.
- Pushes: this commit (+ any pending from earlier in the run — see STATUS).

## Artifacts

- This report: `workshop/reports/k19-start-to-home-and-launches-2026-12-20.md`
- Evidence PNGs: `workshop/reports/k19-launch-evidence-2026-12-20/` (7 files: intro steps 1–2, home-after-intro, black-with-cursor t91s, home-painted t98s, calculate-splash t22s, dcon-mono1 fb content)
- Resolution append: `workshop/reports/k19-functional-checks-2026-12-20.md` §RESOLUTION
- Pi scratch (scripts + cycle results + raw frames): `~/.hermes/cache/scratch/k19-legs-20261220/` (`k19-boot-cycle.sh`, `k19-boot-cycle2.sh`, `k19-fbstat.py`, `k19-intro-walk.sh`, `k19-tree.py`, `root-props.py`, `x11-wm.py`, `cycle-*.result`, `intro-walk.log`)
- Related: `workshop/reports/k19-kernel-ab-card-2026-12-20.md` (core benchmark), `workshop/reports/kernel-ab-xo1-20261220T1812Z.md` (kernel-ab raw), `workshop/HERMES-NEXT.md` A-158.