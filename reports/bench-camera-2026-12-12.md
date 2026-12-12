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

### Camera identity + settings (item 1 — done pending owner framing confirm)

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

### Framing (item 2 — still pending owner confirmation)

- Probe (720p, resting wizard on screen): XO dominates the frame; **privacy PASS**
  (nothing beyond the XO/bezel); lit panel does NOT fill edge-to-edge (bezel margin
  left/top/bottom, right nearly flush); slightly soft focus + LCD pixel-grid moiré;
  pale wizard background near bright end, no blown highlights; dust/smudges on panel
  (cosmetic). Moiré/softness are acceptable for MAD frame-matching (content changes
  are the signal, not fine detail).
- Asked owner (status file): accept current framing vs adjust so the panel fills the
  frame; + permission for a cropped still in this report once approved.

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

- [x] Owner: framing confirmation + crop approval — REQUESTED (status file);
      awaiting reply. (Tools + settings done regardless.)
- [ ] Item 4: reference frames labeled (dark, boot splash, firmware/boot loader,
      desktop, hang/error) — needs camera runs; refs live in cam/refs/ (not repo).
- [ ] Item 5: warm-reboot verification at 5 fps vs software log (±1 s).
- [ ] Item 6: M2-STOCK-CHECKLIST.md camera-first amendment.
- [ ] Item 7: card as found; camera idle; final push; then Instruction 36.