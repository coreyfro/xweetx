# K69 — N99 clean kernel on the real XO-4: sound measurement

**Run:** 2026-12-31 ~15:50 PST (cron). **Machine:** XO-4 / 192.168.3.53.
**Task:** K69 (recipe A-422 §5, kernel A-442 §1). **Question asked:** "Is the power
switch 0x700 now?"

## Answer: YES

`d428290c power: sound clock and switch = 00000700`, on **both** rounds, equal to the
recorded original (`00000700`). The one true difference A-422 §1 left — power switch
`0x712` vs original `0x700` — is gone on the N99 kernel.

## Kernel identity (verified this run)

- `/boot/boot/zimage.xo4` = sha256 `77d2cc0369700915fcf74bee79710ce07ef6696d6ee429ca878683a06c57b788`
  (6,613,502 B) — an **exact match** to the A-442 §1 N99 board image (`77d2cc03…`).
- `/boot/boot/zimage.n98` = sha256 `a728b09c369bad46a4e1ec1c78663e965627d91ed3c7e4267c0dc2cb373ef148`
  — the previous kernel kept as `zimage.n98` (A-422 §5).
- XO-4 rebooted **once** ~15:05 PST (uptime 42 min at 15:47), after the kernel was in
  place (file mtime 15:00). Running: `6.18.70-olpcmodern #1 SMP Wed Dec 30 22:12:09 PST 2026 armv7l`.
- Running cmdline: `… nr_cpus=1 clk_ignore_unused pd_ignore_unused …` — one processor,
  `pd_ignore_unused` present and cleanly delimited, **no `crashkernel=`**. This is the
  clean-N99-board-image signature (not the buggy `pd_ignore_unusedcrashkernel` staging).
- Note for the record: an earlier context snapshot had the deployed `zimage.xo4` as
  `619e9b19…` / 5,129,472 B. No file in `/boot/boot/` matches that size (all are
  6.5–6.6 MB); that reading was stale. Kernel identity is now confirmed correct.

## Sound measurement — hear.py ×2, sound-look.py ×2 (both rounds identical)

- `tone_took=3.02 s (3 is right)  breaks: speaker 0, microphone 0` — clean run, no I/O
  break, correct duration.
- `channel 0 / channel 1: level_at_tone=0.00  level_beside=0.00  loudest_sample=0`
  → **`tone_heard=no`**. The mic heard no 1 kHz tone above its beside-pitches, either round.
- hear.py listens via the **air path** (speaker → the machine's own mic; owner allowed this
  test 2026-12-29; numbers only, no recording). It does not use the internal loopback, so the
  loopback mixer switches being off (below) is not what this test measures.

### What matches the original (sound-look.py)

- All five I2S pins (24–28) config values = original.
- Power: sound clock and switch `00000700` = original; bus clocks `0000000f` = original;
  core and memory `0000000f` = original.
- Port: record/play format, frame, limit = original.
- RT5631 codec: every register identical between "Linux's note" and "the chip itself"
  (no `<-- different`) — the codec is configured consistently.

### Different from the original (reported, not diagnosed — rule 12)

- `port: clock dividers` `00020903` vs original `00000903`.
- `port: PLL 0` `a00da18d` vs `a00da191`; `port: PLL 1` `00010801` vs `30010801`
  (the original has the `0x30` bit set).
- `engine: play to` / `engine: record from` differ — but the recorded "original" values
  (`00000080`) look like uninitialized placeholders, not real addresses.
- These sit on the **audio clock path**. If the clock/PLL is off, I2S output may not reach
  the speaker correctly even though the digital side is right.

### Mixer (capture path is enabled; loopback off)

- Mic capture ON: `RECMIXL MIC1_BST1` on, `RECMIXR MIC2_BST2` on; MIC1 boost 5/8;
  `MONOIN_RX Capture Volume` 23/31. DMIC switches off (analog mic in use).
- Loopback OFF: `RECMIXL/R OUTMIXL/R Capture Switch` (numid 21/28) off. Irrelevant to the
  air-path hear.py test, but noted.
- So `tone_heard=no` is **not** a muted/unconfigured mic.

### Wires (pins 24–28 during the tone)

- All five: `high 0 %, changes 0 %` — no toggling observed. **Caveat (A-422 §1):** that
  register may not show pins in special-function mode; "0 % high proves nothing yet." Not
  conclusive either way.

### Engine play buffer

- `loudest sample where the engine plays from: 11000` — the play buffer holds non-zero audio
  data; the software side wrote the tone.
- `streams still running after the look: NO, the values may be wrong` — streams had stopped
  by the time sound-look.py finished; some reads may be stale (power switch and pins were
  taken "while the tone plays").

## Reading (for the architect)

The power switch is fixed (0x700) — K69's specific question is answered **yes**. The tone was
still not heard. The digital side is right (buffer has data, codec configured, power domain
on, mic path enabled), but the audio **clock** (PLL / clock dividers) differs from the
original, and that is the natural next lead for why the speaker output isn't landing. The
original-system baseline does not exist yet (`/boot/original-sound.txt` absent — the owner has
not run the original tone, A-422 preamble); per A-442 §1, "don't wait for them."

Options (rule 12 — architect decides, not me):
1. Treat the PLL / clock-divider difference as the next sound lead (compare against the
   original baseline once the owner produces it).
2. Confirm whether the XO-4 speaker and mic are actually coupled for an air-path test on this
   unit (a known-good playback source, or a loopback, could isolate speaker vs mic).
3. Hold here: K69's acceptance question is answered; further sound work is a new decision.

## Files (this dir)

- `k69-hear1.txt`, `k69-hear2.txt` — hear.py output, rounds 1 and 2.
- `k69-soundlook1.txt`, `k69-soundlook2.txt` — sound-look.py register dumps, rounds 1 and 2.
- `k69-mixer-state.txt` — amixer control dump (capture/loopback context).
- `remote-sums.txt`, `local-sums.txt` — sha256 at both ends (Dropbear: ssh pipe, no scp).

## Recipe notes

- Scripts pushed to the guest `/tmp` arrive root-owned mode 600 (guest umask 077); `chmod 644`
  is needed before an unprivileged run can read them. Same family as the `.pyc` ownership trap.
- The XO-4 `systems` xo-lock was taken for the test and released afterward; `.152` (K72's
  machine) was not touched.
