# K37 — acoustic loopback on .118: does v0.1 make sound?

**Verdict: the booted state is SILENT; the stock playback values MAKE SOUND.** Both N57
promotion conditions (A-234 §4) are met — promote `S40xo-mixer` and respin.

Date: 2026-12-24 ~01:00–01:40 PST (cron-0056 run). Card: **.118** (`xo1-118c`, the owner's
v0.1 card — `60f43006` rootfs plus N56's `30-depth16.conf`, per the A-234 §1 correction;
kernels byte-identical to `c53efd97`, so the audio stack here is the release's).

## Identity gate (before anything else)

`uname -m` = i586, Geode Integrated Processor, kernel `6.18.70-olpcmodern`,
`PRETTY_NAME="BEETX (Buildroot 2026.02.3)"`, ALSA card 0 = `cs5535audio`. Lock taken as
`cron-0056` (ttl 90) before the reboot; it survived both reboots; released at the end.

## Procedure (as the K37 row says, with three recorded deviations)

1. Reboot (boot_id `a1879679` → `2124c9c1`), then saved the full `amixer -c 0 contents`
   twice: immediately after boot (`amixer-booted.txt`) and after Sugar settled
   (`amixer-booted-settled.txt`, jarabe running, Master restored by sugar3 0013).
2. Stimulus: `espeak-ng -w /tmp/k37-test.wav "This is a sound test for the OLPC XO. One two
   three four five six seven eight nine ten."` — 7.7 s, peak 27020, RMS 3285. Same file in
   every run.
3. Capture set as stock had it before every run: Capture Switch on,on; Capture Volume 15,15;
   Mic Select 0 (Mic1); Mic Boost (+20dB) off. (Stock `11_audio.txt`: Capture 15,15 on,
   Mic Boost off, Mic Select 0 — matches. MIC Bias Enable reads **off** at boot here AND on
   stock — not a discriminator, left alone.)
4. Each run: `arecord -D hw:0 … -d 6` started, `aplay -q k37-test.wav` 1 s later, WAV pulled
   back over an SSH pipe (dropbear has no sftp), sha256 verified both ends.
5. Sets: **b1–b3** mixer as booted → **s1–s3** after the five `S40xo-mixer start` csets by
   hand (PCM 28,28 on / Master Mono 17 on / External Amplifier on; verified by cget) →
   **m1–m3** Master Playback Switch off (PCM still on 28) as the silence floor → **r1** added:
   arecord only, no playback, as the absolute reference.

**Deviations (my lane, per HERMES-START §3):**
- `-c 1` is not available on this codec: `arecord: set_params: Channels count non available`.
  hw params say **CHANNELS: 2** only. Recorded stereo (`-c 2`), both channels analysed; they
  agree to <1% everywhere (the capture duplicates the mono mic).
- `-t wav` made explicit (my first script version had a duplicate `-f` bug; fixed before any
  measurement run — the two failed invocations wrote nothing).
- **Metric:** overall RMS is useless here — every run, including no-playback, carries an
  identical capture-start transient (100 ms windows: 32,21,9,4,6,17,18,14,10… decaying over
  ~1.6 s; identical in b/s/m/r1, so it is the arecord/device-open transient, not audio).
  The discriminator is the **tail window RMS, t ≥ 2.0 s**, where speech would still be
  playing (stimulus starts at t≈1 s and runs 7.7 s).

## Booted mixer state vs stock (`amixer-booted-settled.txt` vs `stock-11_audio.txt`)

| control | booted (Sugar settled) | stock 11.3 |
|---|---|---|
| Master Playback | on, 25,25 (sugar3 0013 restore) | on, 25,25 |
| Master Mono Playback | **off, volume 0** | **on, volume 17** |
| PCM Playback | **off,off / 0,0** | **on,on / 28,28** |
| External Amplifier | on | on |
| Capture | 0,0 → set to 15,15 for the test | 15,15 on |
| MIC Bias Enable | off | off |

## Results (ch0; ch1 agrees within 1%)

Full table: `k37-analysis.csv`. Tail = RMS of t ≥ 2.0 s.

| run set | RMS(all) | **RMS(tail)** | peak | reading |
|---|---|---|---|---|
| b1–b3 booted | 6593–6623 | **40–47** | 32767 | silence (= floor) |
| s1–s3 stock values | 6706–6734 | **1428–1431** | 32767 | **sound** (~30× floor) |
| m1–m3 Master off | 6569–6623 | 45–329 | 32767 | silence (m1's 329 = its transient decayed slower; still ≪ s-set) |
| r1 no playback | 6578 | 46 | 32767 | floor |

Envelope check (100 ms windows, `workshop/reports/k37-evidence-2026-12-24/`): the s-set keeps a
sustained fluctuating signal (0–3k, the attenuated stimulus shape) through the whole tail;
b/m/r1 decay to zero after the capture-start transient. The s-set signal is speech-shaped,
not noise.

## Findings for the architect

1. **K37 answers A-234's question: v0.1 as shipped makes NO sound.** PCM off/0 at boot is
   real silence, measured, not inferred.
2. **The five stock values make sound** through the XO-1's own speaker+microphone. The
   hardware works end to end; only the mixer defaults are wrong.
3. **N57's gate is met on both legs** (booted silent + stock values sound) → promote
   `board/common/staged/S40xo-mixer`, one-file respin gated vs `c53efd97`.
4. Master-off-with-PCM-on is also silent (m-set): the speaker path needs the full stock set
   (PCM **and** Master Mono), so Sugar's Master-only restore (sugar3 0013) can never fix this
   by itself — the boot-time init script is the right shape.

## Restore and cleanup (K37 step 3)

Rebooted (.118 boot_id `dd5215ce`), verified the mixer is back at boot defaults
(PCM off,off / 0,0; Master Mono 0), lock released (`xo-lock release cron-0056`, lock free).
Nothing written to the card: mixer settings were runtime-only, the /tmp WAVs died with the
reboots, and the evidence above was pulled back and hash-verified.

Evidence: `workshop/reports/k37-evidence-2026-12-24/` — 10 run WAVs + stimulus + loop script +
3 amixer dumps + stock `11_audio.txt` + `k37-analysis.csv`.