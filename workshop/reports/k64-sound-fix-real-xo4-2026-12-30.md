# K64 — the 32-bit word fix (N98 / patch 0015) on the real XO-4

**Date:** 2026-12-30, ~18:00 PST. **Task:** K64 (A-417 §4). **Result: the fix is ACTIVE
(sspa0_clk 1536000 → 3072000) but the capture is still zero — per A-417 §5, "Zeros again:
the evidence, and stop."**

K63 (A-416, N95, 16-bit words) ended `tone_heard=no` with zeros. A-417 read OLPC's own
XO-4 sound driver: it sends 16-bit sound in words of **32** bits; OLPC once tried 16-bit
words (as Linux does) in 2013, "recording stopped working correctly", and reverted. Patch
`0015` gives our driver the same 32-bit word size; **N98** is that kernel. K64 puts N98 on
the real XO-4 and looks at the SSPA clock.

## 1. Swap and restart (the ONE K64 restart, A-417 §4)

Owner gate before every step (A-416 §2): `who`=0, no `xo4-hands` process (the first
`grep -c` read 1 — a self-match from my own `echo "== xo4-hands =="` in the `sh -c` line;
the clean re-check shows none). `xo-lock` taken `"cron 1810 K64" --ttl 90` (the stale K63
lock had expired).

| step | value |
|---|---|
| running kernel kept as | `/boot/boot/zimage.n95` = `53ae6a05…` 6,613,446 B (N95) ✓ |
| prior rollback | `/boot/boot/zimage.n88` = `ad5e7078…` (original, from K63) intact |
| new `zimage.xo4` | N98 `a728b09c369bad46a4e1ec1c78663e965627d91ed3c7e4267c0dc2cb373ef148`, 6,613,494 B |
| push verified | sha256 + size byte-exact at smarty → agent → XO (`a728b09c…`, 6,613,494) |
| restart | plain `reboot`; back in ~110 s |
| post-reboot `uname -v` | `#1 SMP Wed Dec 30 17:31:46 PST 2026` — **N98 identity** (matches the build; not N95's 16:02:41) |
| new boot_id | `1cd26484-2c41-4a4a-aa9c-6f48c9cd397f` (fresh boot) |

## 2. Sound gate (before the hear runs)

- card: `0 [XO]: OLPC_XO - OLPC XO` ✓
- `devices_deferred`: empty (0) ✓
- `/usr/bin/hear.py` sha256 `e60cf1e9…` (unchanged from K63) ✓
- debugfs mounted (`mount -t debugfs none /sys/kernel/debug`) — K63 lesson: a plain reboot
  leaves it unmounted, so `clk_summary`/`regmap` would read empty.

## 3. hear.py ×3 (A-417 §4: "three times, the third with the look")

All three runs identical — `tone_heard=no`, capture exactly zero:

```
tone_took=3.02 s (3 is right) breaks: speaker 0, microphone 0
channel 0: level_at_tone=0.00 level_beside=0.00 loudest_sample=0
channel 1: level_at_tone=0.00 level_beside=0.00 loudest_sample=0
tone_heard=no
```

Runs 1–2 plain (inline); run 3 via `k64-watch.sh` (hear + the look). hear.py output is
byte-identical to K63's (`47989a7a…`) — deterministic.

## 4. The look — sspa0_clk = 3072000 (the A-417 §4 proof)

Captured while the engine was RUNNING (`watch: RUNNING=yes after 28 x 0.1 s`; pcm0p and
pcm0c both `state: RUNNING`):

```
sspa0_div    1 1 0   3072000  ...  Y
sspa0_clk    2 2 0   3072000  ...  Y   c0ffdc00.audio-controller   bitclk
audio_pll    1 1 0  12288000  ...  Y
sspa_mux     2 2 0  12288000  ...  Y
```

**sspa0_clk reads 3072000, not 1536000.** K63 (N95, 16-bit words) read 1536000; N98 (32-bit
words) reads 3072000 — the bit clock doubled exactly as the word size doubled. This is the
hardware proof that patch 0015's new code is running (A-417 §4: "in the look sspa0_clk must
now be 3072000, not 1536000"). The "if still 1536000 → check the device tree, no second
restart" branch does **not** apply.

The codec is ready: regmap `0-001a` (rt5631) readable (`00:0000 02:4848 04:4747 06:a080 …`),
same "engine running, chip ready" signature as K63.

## 5. dmesg — no new errors

```
[0.064657] audio-codec@1a: Fixed dependency cycle(s) with /soc/audio-controller@c0ffdc00
[231.130264] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
[238.093293] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
[260.385045] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
```

The boot dependency cycle resolves (as K63). The `-22 at snd_soc_dai_set_sysclk` is the same
benign signature K63 had (A-409 §2) — one per hear run (three runs, three lines). Nothing new
attributable to 0015; no oops.

## 6. Verdict (A-417 §5)

`tone_heard=no` with zeros on all three runs → **§5 "Zeros again: the evidence, and stop."**

What this run establishes, with evidence:

1. **The 32-bit word fix is active.** sspa0_clk went 1536000 → 3072000 with the engine
   running — the driver is now configuring 32-bit words (patch 0015 is in the kernel and
   taking effect). This rules out "the new code did not run."
2. **The capture is still zero.** hear.py reads exactly zero on every channel, same as K63.
   So the word size was **not** the cause of the zero capture: with the 32-bit path confirmed
   live, the result is unchanged.
3. **Stop.** Per §5 the sound track stops here, and per §6 no more restarts until "hands
   done"; K56/K59/K60 stay closed. The XO-4 is left running N98 (`zimage.xo4` = `a728b09c…`),
   with `zimage.n95` (N95) and `zimage.n88` (original) kept as rollbacks.

The zero-capture cause is elsewhere (codec capture path, mixer capture gain, mic, or the
tone not reaching the mic in this setup) — that is the architect's call; this run only
reports what the hardware did.

## 7. Lock and evidence

- `xo-lock` `"cron 1810 K64"` released after the look (machine left free for the owner).
- Evidence (`workshop/reports/xo4-k64-evidence/`, MAC/BSSID-scanned clean):

| file | sha256 (first 16) | what |
|---|---|---|
| `k64-watch-hear.txt` | `47989a7a6c4c2957` | run-3 hear output (no/zeros; = K63's, deterministic) |
| `k64-watch-look.txt` | `2eff0a062446f87f` | the look: clk_summary (sspa0_clk=3072000), regmap, pcm status, interrupts |
| `k64-watch.sh` | `c0d9727f91058c34` | the harness (k63-watch.sh, outputs renamed k64-*) |
| `k64-dmesg-audio.txt` | `5b3fd6e4fe46806c` | dmesg audio lines (cycle fix + 3× benign -22) |

N98 build + VM-gate evidence: `workshop/reports/HERMES-STATUS.md` (18:05 entry) and
smarty `~/scratch/n98/` (base + test rounds, both PASS).