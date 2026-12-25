# Bench camera report — Instruction 40 (f7a6cb2)

Started 2026-12-12 ~01:35 UTC-labeled (Pi local PST evening). Owner: bench camera
(USB webcam on the Pi = agent.local) measures every OS identically from outside —
power-on → home view (incl. firmware/boot loader), hangs, black screens, real panel
state. M2a needs exactly this: no tools run on that boot at all.

## Privacy rules honored (from the instruction — RULES THAT BITE)

- Capture ONLY during runs and framing checks. No always-on recording, streaming,
  HTTP endpoints, or audio. (Probes so far: 2 framing probes + the 02:42
  reference-run burst + ~25 single stills during the 2026-12-12 03:40-03:53 UTC
  camera-lock calibration (A-6 step 2 / A-7 directed): all one frame per call,
  nothing recorded/looped.)
- Frames → `~/Build/Apps/artifacts/cam/` (or the USB drive) — NEVER the repo.
- Cropped stills in reports only AFTER owner approval via `workshop/reports/HERMES-STATUS.md`
  ("For the owner" — confirmation requested ~01:50, pending).
- Frame shows anything beyond the bench → STOP + ask owner to re-aim. (Probe check:
  PASS — only the XO and its bezel visible.)
- v4l-utils + ffmpeg: **already installed** on the Pi (no apt needed — noted here
  per the instruction's record-keeping clause). Python helper: stdlib + ffmpeg only
  (no venv deps).

## Findings so far

### Camera identity + settings (item 1 — done; framing since accepted, A-2)

- **H264 USB Camera**, USB `05a3:9422` (Sonix Technology / "ARC International
  Camera" per udevadm ID_MODEL), UVC 1.00. Enumerates as `/dev/video0` (+ video1/2
  metadata nodes) — **node number is NOT stable across replugs**, so cam_grab.sh
  re-resolves it by USB id (udevadm ID_VENDOR_ID/ID_MODEL_ID) every run.
- dmesg history explained the earlier "missing camera": owner unplugged it to focus
  on the laptop, then switched it back (owner note ~01:47) — stable now.
- Formats: **MJPG** 1920x1080 / 1280x720 / 800x600 / 640x480 @ 30/25/15 fps, plus
  YUYV. Despite the product name there is NO H264 stream — plain MJPG/YUYV, simplest
  possible pipeline.
- **Locked settings (recorded):** MJPG **1920x1080 @ 15 fps** — 1080p resolves the
  1200x900 panel best in a 16:9 frame; 15 fps ≥ the 5 fps the reboot-timing
  verification needs. Applied via `v4l2-ctl --set-parm=15`; re-applied by
  cam_grab.sh after every node resolution (cameras reset parm on replug).
  Override knobs: CAM_SIZE / CAM_FMT / CAM_FPS env vars.
  **Amended ~03:55 UTC (A-6's point):** the original "settings locked" claim
  covered the PARMA only — AE/AWB/gain were still automatic
  (`auto_exposure`=3 Aperture Priority, `white_balance_automatic`=1), which is
  what let the camera view drift during the 02:42 cycle (the "white glass"
  incident, retracted by A-7). The FULL AE/AWB/gain/plf lock is recorded in
  "Camera lock recipe" below; that checklist item is re-ticked there.
- Test grabs: 720p probe OK (946 KB PNG); 1080p OK (2.3 MB PNG). Both in
  `~/Build/Apps/artifacts/cam/` (probe-171837.png, probe-1080p.png) — frames stay
  out of the repo per privacy rules.

### Framing (item 2 — ACCEPTED by architect, note A-2; ticked ~02:10 UTC)

- Probe (720p, resting wizard on screen): XO dominates the frame; **privacy PASS**
  (nothing beyond the XO/bezel); lit panel does NOT fill edge-to-edge (bezel margin
  left/top/bottom, right nearly flush); slightly soft focus + LCD pixel-grid moiré;
  pale wizard background near bright end, no blown highlights; dust/smudges on panel
  (cosmetic). Moiré/softness are acceptable for MAD frame-matching (content changes
  are the signal, not fine detail).
- Asked owner (status file): accept current framing vs adjust so the panel fills the
  frame; + permission for a cropped still in this report once approved.
- **Architect note A-2 (ce49b1e): framing ACCEPTED — the bezel margin is what we
  want (keeps LEDs + panel edges in shot). Item 2 ticked on that basis.** Crop-for-
  report stays the owner's call; until they answer, no camera image goes in the repo.
- **Post-mount-trip re-check (cron run, ~02:06 UTC):** one still
  (`cam/20261212T020612Z-video0.png`, framing check — allowed capture) vs the 01:23
  UTC frame: **MAD 3.1 → MATCH** (noise floor ~7.5) — the hardware-store trip did
  NOT shift the aim. Vision check: privacy PASS, no glare, screen fully in view,
  resting wizard on screen; top/bottom body edges crop at the frame edge (LED area
  may sit at the very edge — flagged for the A-2 re-check with one still AFTER the
  owner re-bolts the mount; if same-scene MAD then drifts above threshold, re-take
  the reference frames).

### Tools (item 3 — committed with this report)

- `tools/cam_grab.sh` — one still per invocation (privacy by construction), node
  re-resolution by USB id, parm re-application, timestamped output path in
  `~/Build/Apps/artifacts/cam/`, prints the path. 25 s timeout guard.
- `tools/cam_match.py` — crop/downscale/MAD vs a labeled reference frame; ffmpeg
  decode + stdlib only; `--json` mode; MATCH/DIFFERS verdict at a configurable
  threshold (default MAD 12); calibration note: record same-state and
  different-state MADs per reference pair when labeling.

### Item 3 verification + first calibration data (~01:25 UTC-labeled)

- `cam_grab.sh` end-to-end: node resolved by USB id (05a3:9422 → video0), parm
  re-applied, single 1920x1080 PNG written to cam/ with timestamped name
  (`20261212T012352Z-video0.png`, 1.8 MB), path printed. One frame per call.
- `cam_match.py`: self-compare MAD=0.0 (deterministic ✓); **same scene, same
  res, two grabs minutes apart: MAD=7.46 → MATCH** (threshold 12 sits cleanly
  above this noise floor — auto-exposure/moiré jitter); **vs the pre-re-aim 720p
  probe: MAD=37.1 → DIFFERS** — correct! The owner re-aimed the camera between
  the two grabs, so the framing genuinely changed and the matcher caught it.
  Unintentional-but-real validation of state-change detection.
- Calibration notes for item 4/5: (1) same-state noise floor ≈ 7.5 MAD at
  160x90 downscale — keep default threshold 12 unless refs show otherwise;
  (2) never compare across resolutions without `--crop` normalization;
  (3) consider locking exposure/white-balance if this camera supports manual
  controls (`v4l2-ctl --list-ctrls`) — would tighten the noise floor;
  (4) per-reference-pair thresholds recorded when labeling refs.
  -> note (3) DONE ~03:53 UTC: see "Camera lock recipe" below.

## Camera lock recipe (A-6 step 2 / A-7 — 2026-12-12 ~03:40-03:53 UTC) — RE-TICKS "settings locked"

The owner unplugged the camera to adjust exposure and replugged it 03:29:24 UTC
— now on USB port **1-1** (was 3-1); cam_grab.sh re-resolved the node by USB id
(still /dev/video0). ALL controls had reset to defaults (auto_exposure=3,
white_balance_automatic=1, plf=50 Hz) — they reset on replug, as A-6/A-7 say,
so the lock is re-applied on EVERY grab.

**Locked values (05a3:9422):**

| control | value | why |
|---|---|---|
| parm | MJPG 1920x1080 @ 15 fps | as before (`--set-parm=15`) |
| `auto_exposure` | 1 (Manual Mode) | A-6 step 2 |
| `exposure_time_absolute` | **232** | largest value with ZERO clipped px over the screen region — A-6's criterion "no channel at 255 over the screen" |
| `gain` | 0 | fixed; exposure alone suffices (panel is self-lit) |
| `white_balance_automatic` | 0 | A-6 step 2 |
| `white_balance_temperature` | **4600** | renders the (neutral) bezel most neutrally under current bench light; vision: no orange/blue cast. A color-distance probe vs the old AE-era frames favored 6200 K, but that chased their warm cast — an artifact of their era/lighting, and those frames clipped; 4600 K is the defensible fixed point. Architect/owner may override. |
| `power_line_frequency` | 2 (60 Hz) | A-6; the camera default was 50 Hz |

Exposure sweep evidence (screen region x400-1690, y60-1030): 220 clean (max ch
251), **232 clean (max ch 250)**, 235/238/245 clip 1-3 px, 270 clips 13, 320
clips 118. Locked still photometry: screen RGB [82.5, 166.8, 170.7], mean
140.0. (The wizard's pale background sits near the top of the range by design;
"unclipped" here means the panel shows content with highlight detail, per the
vision check — not a dark image.)

**cam_grab.sh behavior now:** after node resolution it applies parm + the full
lock above (env overrides CAM_EXPOSURE / CAM_WBTEMP), retries once, and REFUSES
to grab an unlocked frame (exit 2) — a drifted frame is worse than a missing one.
Dogfooded 03:53:04 UTC (20261212T035304Z-video0.png): identical photometry.

**Stability (the point of the lock):** ~~5 consecutive grabs 03:47-03:49 UTC —
screen RGB identical to 0.1 ... noise floor drops from ~7.5 MAD (AE era) to
~0-1 MAD~~ **CORRECTED ~04:05 UTC:** the "identical to 0.1 / 0-1 MAD floor"
figure does NOT reproduce (likely a same-stream or measurement artifact).
Re-measured over 3 separate grabs + 5 frames of one stream: **~5 MAD between
grabs AND within a stream**; means identical (140.0 exactly), variance sits over
the emissive screen (bezel ~1 MAD) — MJPG codec noise or panel-backlight beat;
both harmless at this level. What the lock GUARANTEES is the part that matters:
no drift (AE era moved 30 -> 208 -> 21 -> 224 within one boot) and no clipping.
cam_match.py's default threshold 12 still stands above the floor with ~2x
headroom; do not read a 5 MAD same-scene difference as a state change.
**Do NOT MAD-compare locked-era
frames with AE-era frames** (locked vs the 02:06 ref gives MAD ~27 BY DESIGN —
different exposure/WB era); all NEW references come from this lock (A-6 step 3).

**A-7 update (4991cbb, "~04:00 UTC") ACKNOWLEDGED + VERIFIED ~04:05 UTC.** The
update: camera back on the agent with the exposure lowered by the owner; slight
underexposure wanted (contrast); lock at/near what it delivers now; the rule is
only "no channel clipped at 255 over the screen"; keep the reported values.
Facts established first: the owner's replug was 03:29:25 UTC (dmesg, usb 1-1);
controls reset as expected; the values the camera reports NOW (manual 232 /
gain 0 / WB 4600 / plf 60 Hz) are the recorded lock re-applied by cam_grab.sh
at the 03:49-03:53 calibration — the owner did not set UVC controls on the Pi
(no shell history). Verification (3 fresh grabs via cam_grab.sh): screen mean
140.0 exactly on all 3; pixels at 255: **0, 0, 1** — the lone 255 is an
isolated pixel (469,1056) on a bright wizard edge that flickers 255 -> 239 ->
248 across grabs (neighbours 239-248) = sensor noise, not exposure clipping;
bezel mean ~17.7 (deep blacks — the "slight underexposure" look the owner
wants, good contrast). **Verdict: reported values PASS the rule and are KEPT
as the lock** — no value changes. The recipe table above stands unchanged.

**Framing after the owner's replug: unchanged.** Vision check of the locked
still (cam/20261212T034915Z-calib-lock4600-4.png): screen fully in frame with
bezel margins (x≈385-1700, y≈45-1040 — same as the accepted aim), wizard
legible (resting on the COLOR step: "Click to change color:", glyph, Back/Done
buttons), no blow-out, colors natural, privacy PASS, subject properly exposed
(dark bezel = low ambient, expected). A-4's "fresh refs from this mount are
FINAL" stands — the mount has not moved since the re-bolt.

## Pending

- [x] Owner: framing — RESOLVED by architect (note A-2: accepted, bezel margin
      wanted); item ticked. Crop-for-report approval still OPEN with the owner
      (status file); no camera image goes in the repo until they answer.
- [x] Item 4: reference frames labeled — DONE ~04:20 UTC (refs in
      ~/Build/Apps/artifacts/cam/refs/ + README; report §"Reference status").
      Locked-camera warm-restart burst (tools/refburst.sh, 103 grabs, 0 fail):
      console-shutdown / blankfield / static / dark / wizard-resting filed +
      vision-verified (3 passes) + pairwise MAD matrix recorded. Mapped to the
      done-when list: dark ✓, boot splash/firmware-bootloader -> NO logo splash
      on this path; the transition stages (blank field, resync static) filed
      instead — the 02:42 AE-era "splash" was that static misread (A-7
      support); desktop = resting wizard (home view unreachable, wizard
      incomplete); hang/error — none (clean boot). Matcher caveats (console~=dark
      MAD 5.7; blankfield~=wizard MAD 7.6 -> region-restricted diff) in the
      refs README for item 5. Framing re-check after the owner's replug: DONE
      via the locked still (unchanged, vision-verified).
- [x] Item 5: warm-reboot verification at 5 fps vs software log (±1 s) — DONE
      ~05:17 UTC (cron run; filmed run 2 after run-1 tooling fixes): every
      event observable from both sides agrees within ±1 s; NEW finding — a
      firmware-stage glyph (corrects item 4's "no logo splash on this path");
      02:42-cycle labels corrected via persistent syslog; the old "command->SSH
      ~107 s" figure = probe latency, not card readiness (dropbear up ~T0+44 s).
      Full detail: §"Item 5 — filmed warm-reboot validation (run 2)" below +
      the refs addendum (workshop/reports/cam-refs-2026-12-12.md / artifacts README).
- [ ] Item 6: ~~M2-STOCK-CHECKLIST.md camera-first amendment~~ DONE — commit
      d2df591 ("Camera-first flow" section + per-step pointers).
- [ ] (A-2, queued after item 5): re-measure ours via sugar-launch (3 boots, 618
      + the driver 38 used); film those boots too so camera validation gets three
      samples. Unblocked by A-3 (never depended on the camera); still runs after
      item 5 per A-3's order.
- [x] A-2 tool item: xo-sugar-chroot stop fix (TERM → 5 s → KILL leftovers →
      report survivors) — commit b42dd78, stub-harness tested (3 paths, rc=0);
      deployed to the card /usr/sbin (sha256-verified) — see status.

## Reference-frame run — A-3 step 1 (cron run ~02:42-03:00 UTC)

A-3 (377e06f) removed the re-bolt gate: references first, then the filmed
validation, then the sugar-launch re-measure. Pre-run framing check passed
(MAD 0.466 vs the 02:06 frame — camera rock-stable), then a warm restart of
.152 was filmed (still-per-call captures) for the boot-stage references.

### The restart cycle (all times UTC, Pi clock = card clock)

- 02:42:56.6 the card's `reboot` command issued over SSH (card idle beforehand:
  lock free, 0 chroot procs).
- 02:42:57 first still: panel DARK (good dark-screen reference candidate).
- 02:42:59-02:43:02 kernel console on the panel: shutdown messages ending
  "reboot: machine restart" (printk takes over the fb from X).
- ~02:43:03 reset; 02:43:05-07 white flash; 02:43:09-19 boot splash — XO
  "person" glyph fading in on white (vision-labelled contact sheets).
- 02:43:22-35 the RESTING WIZARD is back and matches the pre-restart reference
  at MAD 0.8-11 (pixel-identical at 160x90) — boot-to-Sugar ≈ 25-30 s.
- 02:43:27 new kernel start (card `uptime -s`; single clean boot, new boot_id
  759b4dad-5af4-4388-9273-dd3c41a295a3). 02:44:43 SSH back (~107 s from the
  command; Xorg + sugar-session(olpc) up). No hang, no error screen — so no
  hang/error reference from this cycle.
- 27 burst stills + 3 calibration stills in cam/; contact sheets labelled via
  vision (permitted: labelling reference frames). Frames stay out of the repo.

### Finding: the CAMERA view was NOT photometrically stable — the screen was fine all along (A-7)

After the boot the X CONTENT stayed the wizard the whole time — proven by xwd
over SSH at 02:53 (ground truth: wizard, vivid, unchanged; xwd reads X, not the
glass) — but what the CAMERA saw drifted:

- 02:50:43 still: wizard rendered "faint", MAD 84 vs the pre-restart reference.
- ~02:54:08 a step change (MAD 110 vs the prior state), then stable (consecutive
  stills MAD 0.87). Current view: wizard, dull/grayish — "backlight dimmed
  after idle".
- ~~Mechanism: the resting X has **DPMS enabled** ... so an untouched panel
  dims/blanks on idle~~ **RETRACTED ~03:05 UTC:** `xset q` shows Standby/Suspend/
  Off timeouts all **0** — DPMS never fires; the dimming/white drift was NOT DPMS.
  See the RETRACTED "DISPLAY ANOMALY" section below (and the status file).
  What stands — and turned out to be the WHOLE story (A-7): the camera's
  **AE/AWB are unlocked** (`auto_exposure` menu=3, `white_balance_automatic`=1;
  `exposure_time_absolute` inactive while AE on) — calibration note (3) applies.
  **LOCKED ~03:53 UTC — see "Camera lock recipe" above.**
- Consequences (procedural calls, §5 step 3):
  1. A-3's one-still-before-each-filmed-run check is mandatory, and refs may
     need re-taking between runs — A-3 already accepts that (~30 min).
  2. ~~`xset -dpms` before timed runs~~ moot (timeouts are 0; DPMS never fires).
     The display-path scare below is RETRACTED (A-7) — it was this camera gap,
     not the display path.
  3. Camera calibration gap: try locking exposure/white-balance (auto_exposure
     menu mode 0 may enable manual `exposure_time_absolute`; WB temperature
     2800-6500 once `white_balance_automatic`=0) and record the recipe +
     re-measure the same-scene noise floor afterwards.
     -> **DONE ~03:53 UTC: "Camera lock recipe" above; noise floor ~0-1 MAD.**

### ~~DISPLAY ANOMALY~~ RETRACTED ~03:55 UTC (architect note A-7) — it was the camera, not the glass

> **RETRACTION (A-7, 2026-12-12 ~03:55 UTC):** the owner looked at the XO
> directly — the screen showed the first-run wizard, NOT white. The "white
> glass" was the **camera's auto-exposure** drifting (AE/AWB were unlocked;
> the lock recipe above fixes it). The display anomaly and the olpc_dcon
> suspicion are WITHDRAWN; A-5's screen-saver theory is withdrawn for this
> event; the post-re-bolt MAD 107.6 (02:59:41) is exposure too (that frame's
> bezel measured 227 vs ~31 in the good era — the whole image was lifted).
> The original write-up is kept below struck-through-in-substance for history:

Full write-up + questions for the architect were in workshop/reports/HERMES-STATUS.md
("DISPLAY ANOMALY" bullet). Summary of what was observed (all real, the
INTERPRETATION was wrong): after the 02:42:56 restart the camera view was
correct for ~30 s, then degraded (faint -> dim -> pure blank white from ~02:59);
a DPMS force-off/on cycle did not "restore" it; X itself was provably fine (two
xwd grabs pixel-identical, MAD 0.0, still the wizard; session alive; single
clean boot). The out-of-tree **olpc_dcon** module (WP-05's port) was named prime
suspect — withdrawn: the module was never the problem, the panel was never
white.

**A-6 step 1 evidence (control-region analysis of the 02:43-03:05 series —
the numbers that settle it):** the bezel around the screen is NOT part of the
display; its brightness can only change via camera exposure (or room light).
Screen region x400-1690/y60-1030, bezel regions x150-370 + x1720-1910:

| frame (UTC) | state | screen mean | clipped px | bezel mean L/R |
|---|---|---|---|---|
| 02:43:24-32 | good (wizard, pre-drift) | 174.6-178.0 | 5-40 | 29.6-32.7 |
| 02:50:43 | "faint" (MAD 84) | 240.8 | 1087 | **161.8 / 165.4** |
| 02:54:08 | step to "dim" (MAD 110) | 146.9 | 2 | **22.2 / 23.1** |
| 02:59:41 | "pure white" (MAD 107.6) | 240.9 | 433 | **226.8 / 229.1** |

The dark plastic bezel rose ~5-7x WITH the screen (30 -> 162-229) and fell back
with it — while X's content stayed constant (xwd MAD 0.0). A panel fault would
have whitened the screen region and LEFT THE BEZEL at ~30. It didn't: exposure,
not panel. (Full series table: ~/.hermes/cache/scratch/a6_ctrl_region.json on
the Pi; the boot window 02:43:40-02:44:37 shows the same AE hunting — bezel
swept 35 -> 208 -> 21 -> 224 as the camera chased the boot stages.)

**A-7's retained check from A-5 (taken 03:34 UTC, resting stack):**
`DISPLAY=:0 xset q` -> Screen Saver: `prefer blanking: yes, allow exposures:
yes, timeout: 0, cycle: 600`; DPMS Standby/Suspend/Off all 0, Monitor is On.
With timeout 0 the X screen saver cannot fire on this stack — consistent with
the panel having been fine throughout. A-5's structural point STANDS though:
our olpc_dcon port has no fb-blank hook (its own header says the old blanking
integration is gone), so whether an idle XO ever blanks wrongly is worth one
look — for a later, locked-camera look (A-7). A-5's answers to my three
questions also stand for the record: olpc_dcon STAYS in the card build (WP-05,
v0.1 needs it); "an idle XO must not go white" is a v0.1-class concern whose
fix (driver fb-blank hook vs X/session setting) is the architect's call; the
controlled reproduction was dissolved by the owner's direct observation.

### Reference status — gate CLEARED ~03:55 UTC (A-7); refs come from the LOCKED camera now

There was never a lying glass — the anomaly is retracted (above). Per A-6 step
3, **all reference frames come from the locked camera** (recipe above): the
02:42-cycle frames are AE-era and photometrically contaminated (the bezel swept
35 -> 208 -> 21 -> 224 DURING that very boot — control-region table above) —
they stay as HISTORY/candidates only and cannot serve as references. A-4's
"fresh references from this mount are FINAL" stands (mount unmoved; framing
verified on the locked still after the owner's replug).

**Item 4 DONE ~04:20 UTC — references taken from the LOCKED camera.** Warm-restart
burst `tools/refburst.sh` (new, committed): trigger 04:09:15.9 UTC, 103 grabs
@ 2.04 s, 0 failures; card back to the wizard ~62 s after trigger (post-burst
still 04:13 MAD 5.9 vs the burst's wizard frame). Stages observed (vision-
verified, 3 passes): shutdown console (t 0-4 s) -> blank teal field (6-8 s) ->
display-resync static, horizontal scan lines (10-37 s, ~8k px clip even
locked) -> dark/backlight-off (39-60 s) -> wizard-restored (62 s+, stable).
NO logo splash on this path — the 02:42 AE-era "splash" was almost certainly
this static stage misread under drifting exposure (more support for A-7); no
hang/error frame (clean boot). Five refs filed to cam/refs/ with a full
README (photometry, pairwise MAD matrix, matcher caveats): console-shutdown /
blankfield / static / dark / wizard-resting. Two caveats item 5 must respect:
console~=dark (MAD 5.7, one class) and blankfield~=wizard (MAD 7.6 — sparse
content; use region-restricted diff on glyph+buttons or content-px count).
The 03:34 xset q reading (timeout 0) means the resting X will not blank
mid-run; A-5's measurement-run practice (`xset s off -dpms` at run start, ours
and stock alike) stays as standing method — harmless and already effectively
the card's state. Next per A-3's order: item 5 (filmed validation).
- [x] Item 7: card as found; camera idle; final push; then Instruction 36 — DONE
      (cron ~02:30-02:50 UTC, commit 0322240): card verified as found 02:34 UTC
      (lock free, 0 chroot procs, bootid unchanged at the time); camera idle
      (no capture processes); report + status pushed. Instruction 36 then ran its
      step 0 -> STOP condition (Pi uplink = wlan0, eth0 no link) -> one line to
      the owner; its fallback Instruction 33 is already done (kernel-73-vs-618-
      geode report). NOTE: A-3 (02:40 UTC) re-opened item 4 — the card was
      warm-restarted at 02:42:56 UTC for the reference capture and came back to
      the same resting state (wizard on screen; the later "idle-dimming"/white
      drift was the camera's unlocked AE, retracted per A-7 — not the card).

## Item 5 — filmed warm-reboot validation (run 2, ~04:45-04:56 UTC) — DONE, architect review pending

### Method

- Runner: `tools/cam_reboot_validation.sh` (new; commits d097aed + 674053b after
run-1 fixes): bounded 5-fps film via cam_film.sh (camera lock re-applied and
enforced, artifacts-only, no audio) + fine-grained network recovery probes
(TCP/22, ICMP, SSH per second, transition-logged) + software-side evidence
collection once the card answers (persistent syslog, dmesg, uptime/boot_id,
Xorg log, Sugar per-session log dirs).
- Run 1 (~04:39 UTC) failed on tooling, not on the card: cam_film.sh had lost
its exec bit (rc=126, fixed); the probe loop stalled on a hung SSH
confirmation with no timeout, masking the TCP/ping recovery transitions
(fixed: 4 s cap per confirmation attempt); wrong Xorg log path corrected
(/var/log/Xorg.0.0.log). Run 1's partial probe log stays in scratch; run 2
is the authoritative film.
- Run 2 sequence: pre-run still check passed (framing/photometry: screen mean
140.0, px-at-255 = 0) -> xo-lock taken -> film started (cam_film.sh prints
its start epoch: film_start = 04:45:07.284 UTC) -> 2 s settle -> `reboot`
issued over SSH (T0 = 04:45:14.609 UTC, Pi epoch at return; the card's
dropbear logged the connection at 04:45:15) -> 180 s film (900 frames @ 5
fps, 173 MB) -> probes until recovery -> evidence collection -> lock
released.
- Time mapping: frame n sits at film_start + INIT_EST + n/5 s with INIT_EST =
0.75 s (ffmpeg v4l2 init estimate). Absolute frame->wall mapping therefore
carries ~±1 s uncertainty (INIT_EST + dropbear's 1 s log resolution + printk
delays); inter-frame intervals are exact. All T0 offsets below are within
that tolerance unless stated otherwise. Card clock ~= Pi clock (±1 s, last
checked 04:09 cycle); the card's own logs are the timing authority.

### Timeline (T0 = reboot command; camera = film frames, software = card syslog)

| T0+s | side | event |
|---|---|---|
| +0.4 | camera f35 | panel leaves the resting wizard (console shutdown text starts) |
| +0.4..1.4 | software | rcK shutdown lines (04:45:15); old syslogd/klogd exit (04:45:16) |
| +6.0 | camera f63 | blank teal field begins (truly blank from ~f64: zero dark glyph px) |
| ~+7 | camera f72 | **firmware glyph appears** (hollow-outline person, screen-center) — stable unchanged to +40.6 |
| +28.7 | software | kernel start (uptime -s = 04:45:43; Xorg-log cross-check: banner 04:45:55 at kernel+11.7 -> t0 = 04:45:43.3) |
| +29.1 | software | fb0/console ready (kernel+0.36; loglevel 6 quiet boot draws nothing over the glyph phase) |
| +40.4 | software | Xorg starts |
| +40.6 | camera f236 | panel goes dark — within 0.2 s of the Xorg banner (fbdev handoff clears the panel) |
| +44.4 | software | dropbear listening (04:45:59); xweetx-session script starts |
| +48.2 | software | DHCP lease 192.168.3.152 (04:46:02.8) |
| +48.4 | software | Sugar session log dir created (04:46:03) |
| +49.4 | software | first SSH pubkey auth success (dropbear 04:46:04); Pi probe confirms ~04:46:05 |
| +52.4..53.4 | software | Sugar DataStore activation (04:46:07-08) |
| +64.6 | camera f356 | Sugar wizard drawn (filled glyph + caption); stable to film end (+173 s) |

Camera-only events (no software anchor exists or can exist): blank-field onset
+6.0, firmware-glyph onset ~+7, panel-dark +40.6 (software prediction: Xorg
start +40.4 — confirmed), wizard-drawn +64.6. These are exactly the timings
the M2a stock-OS flow needs and cannot get from tools on the card.

### Comparison verdict (done-when: ±1 s, or explained)

1. **reboot -> panel leaves rest:** camera +0.43 vs rcK +0.4..1.4 — agree ✓
2. **reboot -> first light of the new boot:** camera ~+6..7 s (blank field,
then firmware glyph) — no software anchor by design; reported, not matched ✓
3. **reboot -> kernel start:** software +28.7 ±0.5 — no visible panel change
at kernel start (quiet-boot console); consistent ✓
4. **reboot -> SSH:** software dropbear-ready +44.4, first auth +49.4; Pi
probes TCP/ICMP UP ~+47..48, SSH OK ~+49..51 — agree within ~1 s ✓.
(The earlier "~107 s" figure from the 02:42 cycle was probe latency, not
card readiness — see the refs addendum's 02:42 corrections.)
5. **reboot -> home view:** unreachable at rest, so the endpoint is the
restored wizard: camera +64.63; software chain session-start +44.4 -> log
dir +48.4 -> DataStore +52.4..53.4 -> first draw +64.6 (= session script
+20.2 s of Sugar shell init on the Geode) — explained ✓. Cross-cycle:
refburst ~62 s, 02:42 ~65 s (syslog-derived) — all three within ~3 s.
6. **no hang / error / unexpected splash:** 900/900 frames classified cleanly;
two bounded vision passes found no error screens; boot completed to the
resting state ✓. The one splash-like element is the firmware-stage glyph
(below) — now documented, with a candidate reference filed.

**Verdict: PASS.** Every both-sides-observable event agrees within ±1 s;
camera-only events are reported without software counterparts; the one prior
discrepancy (107 s) resolved as a measurement artifact.

### New finding: firmware-stage glyph (corrects item 4's "no logo splash")

During the blank phase a hollow-outline OLPC person glyph appears at screen
center at T0+~7 s — ~22 s BEFORE the Linux kernel starts, while OpenFirmware
is the only code running — and persists unchanged for 33 s until Xorg blanks
the panel. Same geometry/position/size as the wizard glyph, outline instead of
filled (thin dark-blue strokes: glyph-box min luminance 35-45 vs 4-8 for the
filled wizard, vs >=85 for the truly blank field). Detection story: the
region-restricted classifier called the phase "blank" (the outline glyph is
photometrically weak — global MAD to the blankfield ref only ~8-9), a bounded
vision pass flagged f150/f235, and full-res silhouette tests + onset bisect
confirmed real, abrupt-onset, stable content. Details, the matcher statistic
that separates the three teal-field states (min luminance in the glyph box),
the cycle-variability table, and a filed candidate reference
(20261212-firmware-glyph-CANDIDATE-t30s.png, artifacts only) are in the refs
addendum — workshop/reports/cam-refs-2026-12-12.md §"Addendum".

Consequences: item 4's "NO logo splash on this path" is corrected — this path
DOES carry splash-like content at the firmware stage. The 02:42 AE-era "splash"
observation gains a confirmed real counterpart (its "white background / fading
in" rendering was AE drift). A-7's display-anomaly retraction is unaffected.

### The 02:42 cycle, resolved (persistent syslog cross-check)

The card's persistent syslog (/var/lib/xo-log/messages, covering from
02:43:49) disproves three labels in the 02:42-cycle log above (§"Reference-
frame run"): the wizard was NOT back at 02:43:22-35 (Sugar's DataStore for
that boot activated at 02:43:49 — it cannot draw before that; real wizard
~02:44:01-05); boot-to-Sugar is ~65 s, not 25-30 s (all three cycles:
62 / 64.6 / ~65 s); and "02:44:43 SSH back (~107 s)" was when a probe
connected, not when the card was ready (dropbear up ~T0+44 s in both measured
cycles). The 02:42 boot itself was normal and fast (DataStore at kernel+25 s,
identical to run 2; only routine Marvell WiFi firmware noise; no crash/hang).
The history sections above stay as written; this paragraph is the correction
of record.

### Tooling fixed/added this run

- tools/cam_film.sh: exec bit restored (run-1 rc=126); start-epoch printed as
the frame-time anchor (e1eec9a, d097aed).
- tools/cam_reboot_validation.sh: new runner — film + transition-logged
probes + software-evidence collection; run-1 fixes folded in (per-probe
logging, first-down/first-up tracking, 4 s SSH-confirmation cap, correct
Xorg log path) (d097aed, 674053b).
- Analysis scripts live in scratch (~/.hermes/cache/scratch/item5_*.py:
phase classifier, glyph checks, onset bisect, contact sheets); the durable
record is the film + this report + the refs addendum.

### Artifacts (never in the repo)

- Film: ~/Build/Apps/artifacts/cam/film-item5-20261212T044506Z.avi (173 MB,
900 frames @ 5 fps, MJPG, no audio).
- Extracted frames (480x270 analysis set + 4 full-res), contact sheet, glyph
zoom, probe/evidence logs: ~/.hermes/cache/scratch/item5-20261212T044505Z/
(scratch — prunable; the AVI is the durable record).
- Candidate reference: ~/Build/Apps/artifacts/cam/refs/20261212-firmware-glyph-CANDIDATE-t30s.png.

### Privacy + card-as-found

Capture only during the run (one bounded 180 s film); camera lock enforced by
cam_film.sh; no audio; frames/stills went to artifacts/scratch only — no
camera image entered the repo and no crop approval was needed (all analysis
numeric). Post-run verification 05:16 UTC: xo-lock FREE and released, wizard
on screen (xwd 2160875 B = the 16bpp resting signature), no reboot since
run-2's boot (uptime -s 04:45:43), camera idle (no ffmpeg/cam_grab/v4l2
processes). Card left as found.

## A-9 re-measure results + A-10 launcher cost (cron run 2026-12-12 ~08:30-09:05 UTC)

### A-9 Route B — sugar-launch 5a/5b, every cycle (all times UTC 2026-12-12)

Method throughout: Instruction 38's harness (`tools/i38_orchestrate.sh` +
`i38_boot.sh`), 5a/5b via `tools/sl_measure.py` (chroot + setuid olpc +
injected env + execve sugar-launch inside the tree), `sl_stop.py` between
launches, films on the Pi (`cam/a9-*`) and card (`/root/a9-films/`).

| Cycle | Config | Status | reboot→SSH | start→home | Calc 5a/5b | Oficina 5a/5b | bench | Camera home t |
|---|---|---|---|---|---|---|---|---|
| a9-boot1 | fbdev + std 618 | dry run — draft validation PASSED | 51.0 s | 29.0 s | 16.06/21.71 | 16.86/21.82 | rc=0 | **96.4 s** |
| a9-rb1 | geode + std 618 | NOT counted — wrong config | — | — | — | — | FAILED | never reached home |
| a9-rb2 | geode + kdevmem | **COUNTED 1/3** | 54.3 s | 33.0 s | 16.94/22.89 | 17.47/23.02 | rc=0 | **103.8 s** |
| a9-rb3 | geode + kdevmem | **COUNTED 2/3** (per A-11) | 59.1 s | 29.0 s | 16.83/22.84 | 17.59/23.16 | rc=0 | **106.2 s** |
| a9-rb4 | geode + kdevmem | **COUNTED 3/3** (per A-11; run 2026-12-12 ~10:34-10:51 UTC) | 55.5 s | 31.0 s | 17.04/23.05 | 17.50/23.04 | rc=0 | **103.8 s** |
| a9-restore | fbdev + std 618 | restore verification + 4th reproducibility point | 54.2 s | 29.0 s | 15.92/21.83 | 16.93/22.23 | rc=0 | not filmed |

- **RB1's data point stands:** geode needs /dev/mem — without the devmem kernel
  geode_drv kills X ~11 s after start. The devmem pairing is load-bearing.
- **Reproducibility:** across the five valid cycles Calculate 5a spans 15.92-17.04 s
  (1.1 s) and 5b 21.71-23.05 s; Oficina 5a 16.83-17.59 s, 5b 21.82-23.16 s (rb4
  lands inside every existing span). fbdev and geode runs agree within that spread;
  start→home 29.0-33.0 s.
- **Camera vs software (full 5 fps re-read per A-11; details in the subsection
  below):** home arrival at film-time 96.4 / 103.8 / 106.2 / 103.8 s
  (boot1/rb2/rb3/rb4) vs the software-chain prediction band 96-104 s: boot1, rb2
  and rb4 land inside the band; rb3 sits 2.2 s above its top edge. The earlier
  3-s-sampling estimates (≈102/109/112 s) ran ~5.2-5.8 s high — a systematic bias of
  the coarse method that the per-frame read corrects.

**Q-A9-1 — RESOLVED by architect note A-11 (2026-12-12 ~08:50 UTC):** the count was
2 of 3, not 3 of 3 — the counted config is geode + kdevmem and only RB2/RB3 are in it
(dry boot1 was fbdev+618, RB1 failed); RB3 is 2/3. A-11 orders one more counted boot
(RB4, same sequence, filmed) after the restore check, then restore again; labels fixed
here and in status per the note. Camera column: A-11 also asks for the films re-read at
full 5 fps around the home-view frame (0.2 s resolution, as item 5 had) — applied below.
**UPDATE: RB4 executed 2026-12-12 ~10:34-10:51 UTC and the restore re-verified — the
count is complete at 3/3 (details in §"RB4 — executed" below).** The previous run's
"card unreachable" escalation was an addressing error, retracted by A-12 (the card is
192.168.3.152; the run had probed 192.168.0.194, which appears nowhere before commit
4d4835b's notes).

### Camera column — full 5 fps re-read (A-11), 0.2 s resolution

Method (new tool `tools/cam_timeline.py`, committed this run): the cam_match.py
method (downscale 160x90, grayscale, MAD) applied frame-by-frame across the whole
film instead of one frame at a time. Reference: `refs/20261212-sugar-home-t126s-rb3.png`
(Sugar home view — Frame icon ring on teal; vision-verified, extracted from the rb3
film at t=126 s; documented in refs/README.md with full calibration). Films are
natively 5 fps (1400 frames / 280 s), so the timeline step is 0.2 s. Arrival =
first frame of the first run of >=3 consecutive MATCH frames (sustained match;
threshold MAD < 3.0).

Calibration for this reference pair (measured, recorded in refs/README.md):
home-vs-home 0.65-1.1 (noise floor); nearest non-home stable state — the teal boot
splash with the centered Sugar glyph (seen t≈8-58 s in these films) — MAD ≈6.0;
console and dark X-init phases 77-82; wizard-resting/blankfield refs 10.35-10.39.
Threshold 3.0 sits ~3x above the floor and ~2x below the nearest signal. Note: the
inherited cam_match default of 12.0 would false-positive on the splash AND on the
wizard-resting state — per-reference-pair calibration is load-bearing here.

| Film | Home arrival (frame, film-time) | Transition's far edge | Same-state MAD band after arrival |
|---|---|---|---|
| boot1 | frame 482, **96.4 s** | 96.2 s (MAD 79.5) | 1.05-2.96, mean 1.51 |
| rb2 | frame 519, **103.8 s** | 103.6 s (MAD 79.5) | 0.72-1.17, mean 1.13 |
| rb3 | frame 531, **106.2 s** | 106.0 s (MAD 4.6, mid-transition) | 0.65-1.10, mean 1.06 |
| rb4 | frame 519, **103.8 s** | 103.6 s (MAD 79.5) | 1.08-1.36, mean 1.34 |
| rb1 | **no sustained match** — negative control passes (it never reached home) | — | — |

Boot-path states identified while calibrating (rb3 film, vision-verified frames):
t=0-7.6 s kernel/init console (this boot's `xo-kernel: trial boot of kdevmem` line
visible) -> t≈8-58 s teal splash, centered Sugar glyph -> t≈60-106 s near-black
X-init phase, lone center cursor -> home from ≈106 s (idle to film end; the 280 s
films end before the bench launches activities, so no activity windows appear).
Basis: film-time from T0 (film start ≈ reboot command), same basis as the earlier
estimates — the correction above is method bias, not a T0 change.

### RB4 — executed 2026-12-12 ~10:34-10:51 UTC (count complete, 3/3)

**The previous run's "card unreachable" escalation is RETRACTED.** It probed
192.168.0.194 — an address that appears nowhere in the repo, tools or earlier
history before that run's own notes (first seen in commit 4d4835b's status
block); the card never lived on that subnet, which is why the 192.168.0.x
sweep found zero hosts. Architect note A-12 (~09:55 UTC) gave the real address,
**192.168.3.152** (the default in every harness tool all along), plus the Pi's
new Ethernet routing (eth0 192.168.3.146/24, default route, metric 100;
wlan0 192.168.3.147/24 metric 600 — same subnet, eth0 preferred, no metric
change needed). Card verified live before touching it: ping 0% loss, SSH ok,
state as a9-restore left it (618 active, trial not armed, lock free, USB
trees mounted, resting wizard up — camera stills
`cam/a12-precheck-20261212T100438Z.jpg` and `cam/rb4-precheck-20261212T103417Z.jpg`,
both vision-verified: wizard color page, no clipping).

**Sequence (identical to RB2/RB3):** 10-fbdev.conf moved aside (geode
autoconfig; the file blocks it) -> `xo-kernel try devmem` armed -> lock taken
-> film started (`cam/a9-rb4/film-a9-rb4.avi`, 280 s, film_start_epoch
1797071674.089) -> reboot -> SSH up in **55.5 s** on
**6.18.66-olpcmodern-kdevmem** with /dev/mem present -> `xo-kernel ok` (trial
guard cancelled) -> card-side i38_boot.sh (pid 412) -> DONE. Artifacts:
`~/Build/Apps/artifacts/i38/a9-rb4/` (bench, dmesg, xwd, logs, films' sidecars).

**Results — COUNTED 3/3 (geode + kdevmem):** start→home **31.0 s**; Calculate
5a/5b **17.04/23.05 s**, Oficina 5a/5b **17.50/23.04 s**, calc rc=0, paint
rc=0; SUGAR_VERSION 0.122; EE count 5 (steady-state, same as RB2/RB3). Every
value lands inside the existing five-cycle spans (table above).

**Camera re-read (same method/reference as RB2/RB3):** home arrival frame 519,
film-time **103.8 s** (MAD 1.29 sustained; transition's far edge frame 518,
MAD 79.5) — inside the 96-104 s software-chain band, identical to rb2's read.

**Restore re-verified (A-11: "then restore again"):** fbdev conf moved back
BEFORE the reboot (618 has no /dev/mem), one reboot at 10:54:37 UTC -> landed
on **6.18.66-olpcmodern**, X loaded **fbdev** (Xorg.0.0.log: LoadModule
"fbdev"), xwd root dump **2160875 B** = the exact 16bpp resting signature,
camera still `cam/rb4-restore-20261212T105624Z.jpg` vision-verified (wizard
color page, no corruption), `xo-kernel` active=618/alternate=618/trial not
armed, **xo-lock released — FREE**. Card as found. (Verification-only restore:
no extra measured cycle this time — A-11's "restore again" read as returning
the bench to rest; a9-restore's extra data point was a bonus, not a
requirement.)

### A-10 — the launcher's own cost ("with and without the launcher" column)

Per A-10 (2026-12-12 ~07:50 UTC): measured on the RESTORED stack (std 618 +
fbdev, modern tree chroot) after the boots, on a clean session.

**Method mapping:** this tree's `sugar-launch` has NO D-Bus Create method — it
resolves the bundle path via `org.laptop.Shell.GetBundlePath`, then `execve`s
the activity itself. A-10's "create()" therefore = that final execve handoff
(`EXECV`), stated here so the number is auditable.

**Tooling:** `tools/gen_sl_timed.py` generates the timed copy from the pristine
`/usr/bin/sugar-launch` (orig md5 `ba81e942aa73ce1440ad7617d2a7c934`); additions
only — `A10T` stderr prints at START/IMPORTS/BUS/BUNDLE/CMD/EXECV + a stdout
flush before execvpe (diff-verified: zero modified lines). Deployed as
`<tree>/tmp/sugar-launch-timed` (sha256 `3574d907…`, both ends; installed
launcher untouched, md5 re-checked after the runs). Driver `tools/sl_cost.py`
(sha256 `47d836eb…`, card python2.7) launches through EXACTLY sl_measure.py's
proven chroot+setuid+env pattern, 3 runs of org.laptop.Calculate, sl_stop +
/proc-verify between runs; DBUS/SV/SBV auto-detected (sv=0.122, sbv=47). One
clock (card), parent t0 + child A10T epochs. Captures:
`~/Build/Apps/artifacts/a10/` (results + 3 raw run files).

**Results (08:46 UTC):**

| Run | harness WRAP−t0 | interp START−WRAP | imports | bus | GetBundlePath | cmd | **LAUNCHER EXECV−WRAP** | e2e t0−EXECV |
|---|---|---|---|---|---|---|---|---|
| 1 | +0.344 | +0.366 | +3.308 | +0.043 | +0.010 | +0.022 | **+3.748** | +4.092 |
| 2 | +0.341 | +0.361 | +3.316 | +0.034 | +0.016 | +0.022 | **+3.750** | +4.091 |
| 3 | +0.347 | +0.360 | +3.305 | +0.034 | +0.016 | +0.022 | **+3.737** | +4.084 |

**Launcher own cost: min 3.737 / median 3.748 / max 3.750 s (n=3, spread ±0.013).**
Column meanings: LAUNCHER = WRAP (wrapper's pre-execve write — excludes fork +
chroot + wrapper-python harness) → EXECV (activity handoff). interp = kernel
execve + fresh-interpreter start. imports = the sugar3/dbus/argparse import
chain. bus = SessionBus + get_object. GetBundlePath = the D-Bus round trip to
the shell. cmd = ActivityBundle + get_command. harness/e2e carry measurement
artifacts and are labeled, not headline.

**Finding — A-10's hypothesis confirmed in magnitude, refined in mechanism:**
- The ~4 s gap between 38's clicks (~13 s) and sugar-launch 5a (~17 s) IS the
  launcher itself: 3.75 s. 13 + 3.75 ≈ 16.8 ✓ matches the measured 5a band.
- The D-Bus round trip is NOT the cost: GetBundlePath ≈ 10-16 ms,
  SessionBus+get_object ≈ 34-43 ms — together < 2% of the launcher cost.
- The cost is the **import chain**: ≈3.31 s = 88% of launcher cost, plus
  fresh-interpreter start ≈0.36 s = 10%. (Whether to lazy-import sugar3 is a
  design call — rule 12 — noted here as numbers only.)
- Driver-independence holds: measured on fbdev+618; RB2/RB3's geode 5a values
  (16.83-16.94) agree within the same spread.

**M2 usage (per A-10):** every M2 comparison stays launcher-to-window; this
column lets readers subtract ~3.75 s (our tree) to see activity-only launch.
The stock-chroot (Python 2) leg is deferred to the M2 rehearsal re-check, as
acknowledged.

**Stop-path method note:** WM_DELETE_WINDOW never completed within 30 s in ANY
run — the three A-10 runs, the restore cycle's two activities, and the orphan
cleanup below all stopped via sl_stop.py's SIGTERM fallback (KILLED, rc=0).
The 5a/5b numbers are launch-side and unaffected, but "Stop-by-button saves to
the Journal" in this chroot flow rests on the activity's signal handling —
worth a dedicated look if Journal-save verification matters (M2 save/resume).

### Teardown findings: card restored as found + one tool bug fixed

**Card final state (verified ~08:55-09:00 UTC):** std 618 active, fbdev
(10-fbdev.conf back, proven by a9-restore), trial not armed, xo-lock FREE,
0 chroot processes, resting old-stack wizard session up — xwd root = 2160875 B,
the documented resting signature. A-10's instrumented launcher moved out of the
tree's /tmp to `/root/sugar-launch-timed.a10.used`; `/root` keeps sl_cost.py +
sl-cost-results.txt (all captures pulled to the Pi).

**Orphan cleanup at run start:** a Calculate activity (pid 1505, started
08:23:31 UTC, PPid=1) was running before this run's first measurement. Its
environ identified it as a sugar-launch-pattern launch from the Pi
(SSH_PUBKEYINFO=pi-hermes, injected SUGAR_*, PWD=/root) — residue of the
previous cron run's post-cycle verification (last commit 08:05:54 UTC), left
when that run ended. Stopped via sl_stop.py (KILLED path) BEFORE any A-10
measurement; the session was clean for all three runs.

**Tool bug found + fixed (A-2 class):** a bare `xo-sugar-chroot stop` (default
tree classic) silently no-ops against a running MODERN session — `do_stop`
enumerated `chroot_pids` (exact match on the CURRENT tree's mount `$M`) instead
of `all_pids` — and STILL released the lock unconditionally, inviting the next
run onto a busy card. Found live during this teardown (stop printed "stopped"
with all 10 chroot processes alive and the lock released). Fixed: `do_stop`
now uses `all_pids` (kills whichever tree's session — the tool's own comment:
one Sugar at a time) and releases the lock only when nothing survives.
busybox `sh -n` passed; deployed to the card (`/usr/sbin/xo-sugar-chroot`,
sha256 `0c763d00…` both ends); smoke-tested at rest (stop no-ops, wizard
untouched, screen signature unchanged). The correct-tree invocation
(`XO_SUGAR_TREE=modern … stop`) was proven live mid-teardown: TERM ×10, all
exited on TERM.
