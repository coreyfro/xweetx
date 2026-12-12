# Bench camera report — Instruction 40 (ca0f0a7)

Started 2026-12-12 ~01:35 UTC-labeled (Pi local PST evening). Owner: bench camera
(USB webcam on the Pi = agent.local) measures every OS identically from outside —
power-on → home view (incl. firmware/boot loader), hangs, black screens, real panel
state. M2a needs exactly this: no tools run on that boot at all.

## Privacy rules honored (from the instruction — RULES THAT BITE)

- Capture ONLY during runs and framing checks. No always-on recording, streaming,
  HTTP endpoints, or audio. (One probe grab + one 1080p test grab so far, both
  framing checks; nothing recorded/looped.)
- Frames → `~/Build/Apps/artifacts/cam/` (or the USB drive) — NEVER the repo.
- Cropped stills in reports only AFTER owner approval via `reports/HERMES-STATUS.md`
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
- **Architect note A-2 (426aa2f): framing ACCEPTED — the bezel margin is what we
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

## Pending

- [x] Owner: framing — RESOLVED by architect (note A-2: accepted, bezel margin
      wanted); item ticked. Crop-for-report approval still OPEN with the owner
      (status file); no camera image goes in the repo until they answer.
- [ ] Item 4: reference frames labeled (dark, boot splash, firmware/boot loader,
      desktop, hang/error) — refs live in cam/refs/ (not repo). **Gate REMOVED by
      architect note A-3 (0e8e04e): don't wait for the re-bolt.** IN PROGRESS
      (cron ~02:42-03:00 UTC): warm-restart cycle filmed (still-per-call), boot
      stages captured + vision-labelled — see "Reference-frame run" section
      below, incl. the photometric-stability finding (DPMS + unlocked AE/AWB)
      that governs how refs must be taken. Label-into-refs/ + controlled re-take
      = next step. Re-check framing once when the owner re-bolts (A-3).
- [ ] Item 5: warm-reboot verification at 5 fps vs software log (±1 s). Gate
      REMOVED by A-3; runs after the references (A-3 order). Needs an N-fps mode
      for cam_grab.sh (one-still-per-call today) — my call. Note: this cycle's
      restart gave a first software-side datapoint: command->SSH ~107 s.
- [ ] Item 6: ~~M2-STOCK-CHECKLIST.md camera-first amendment~~ DONE — commit
      600a839 ("Camera-first flow" section + per-step pointers).
- [ ] (A-2, queued after item 5): re-measure ours via sugar-launch (3 boots, 618
      + the driver 38 used); film those boots too so camera validation gets three
      samples. Unblocked by A-3 (never depended on the camera); still runs after
      item 5 per A-3's order.
- [x] A-2 tool item: xo-sugar-chroot stop fix (TERM → 5 s → KILL leftovers →
      report survivors) — commit f69919e, stub-harness tested (3 paths, rc=0);
      deployed to the card /usr/sbin (sha256-verified) — see status.

## Reference-frame run — A-3 step 1 (cron run ~02:42-03:00 UTC)

A-3 (0e8e04e) removed the re-bolt gate: references first, then the filmed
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

### Finding: the resting screen is NOT photometrically stable (matters for refs)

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
  See "DISPLAY ANOMALY" below (and the status file). What stands: the camera's
  **AE/AWB are unlocked** (`auto_exposure` menu=3, `white_balance_automatic`=1;
  `exposure_time_absolute` inactive while AE on) — calibration note (3) applies.
- Consequences (procedural calls, §5 step 3):
  1. A-3's one-still-before-each-filmed-run check is mandatory, and refs may
     need re-taking between runs — A-3 already accepts that (~30 min).
  2. ~~`xset -dpms` before timed runs~~ moot (timeouts are 0; DPMS never fires).
     The real display-path problem is below — "DISPLAY ANOMALY".
  3. Camera calibration gap: try locking exposure/WB (auto_exposure menu mode
     0 may enable manual `exposure_time_absolute`; WB temperature 2800-6500
     once `white_balance_automatic`=0) and record the recipe + re-measure the
     same-scene noise floor afterwards.

### DISPLAY ANOMALY (found ~02:59 UTC) — glass stops mirroring X; refs ON HOLD

Full write-up + questions for the architect in reports/HERMES-STATUS.md
("DISPLAY ANOMALY" bullet). Summary: after the 02:42:56 restart the glass was
correct for ~30 s, then degraded (faint -> dim -> pure blank white from ~02:59);
a DPMS force-off/on cycle does not restore it; X itself is provably fine (two
xwd grabs pixel-identical, MAD 0.0, still the wizard; session alive; single
clean boot). Card dmesg shows an out-of-tree **olpc_dcon** module loaded at
boot+10 s (WP-05's port, "DCON version 2 ... freeze disabled") — prime suspect,
unconfirmed; owner-interaction hypothesis asked in For the owner. The previous
9.5 h boot held the wizard on the glass stably, so this is boot-specific, not
inherent to the resting stack.

### Reference status

**ON HOLD until the glass reliably mirrors X** (refs taken against a lying
glass would poison every future MAD comparison). A-4 (eb64cf5, ~02:50 UTC):
mount is bolted down for good; post-re-bolt re-check still done 02:59:41
(MAD 107.6 vs old frames -> fresh references from this mount will be FINAL per
A-4); framing consistent, privacy fine (dark shelf strip at frame-left, nothing
identifiable — folded into the owner's crop-approval question). Boot-stage
candidates from the 02:42 cycle (dark 02:42:57; console 02:42:59-02:43:02;
splash 02:43:09-19; wizard-restored 02:43:22-35) are captured and labelled but
pre-date the final mount — they stay as candidates until the display path is
resolved, then the fresh set (dark, wizard/desktop, home view) gets taken under
controlled conditions (AE locked/settled; no hang/error frame occurred this
cycle — clean boot). Next run: reproduce the anomaly under control (restart +
still every ~10 s / 5 min; DCON-module comparison if the architect okays it),
then take the final reference set.
- [x] Item 7: card as found; camera idle; final push; then Instruction 36 — DONE
      (cron ~02:30-02:50 UTC, commit 8ff48fd): card verified as found 02:34 UTC
      (lock free, 0 chroot procs, bootid unchanged at the time); camera idle
      (no capture processes); report + status pushed. Instruction 36 then ran its
      step 0 -> STOP condition (Pi uplink = wlan0, eth0 no link) -> one line to
      the owner; its fallback Instruction 33 is already done (kernel-73-vs-618-
      geode report). NOTE: A-3 (02:40 UTC) re-opened item 4 — the card was
      warm-restarted at 02:42:56 UTC for the reference capture and came back to
      the same resting state (wizard on screen; DPMS idle-dimming since).
