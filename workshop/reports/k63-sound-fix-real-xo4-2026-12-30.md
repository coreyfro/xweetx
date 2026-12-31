# K63 — the sound fix on the real XO-4 (A-416) — 2026-12-30

**Result, per A-416 §4: "no" with zeros → 0014 wasn't it; the evidence as last
time; stop.** The N95 kernel (0013 + 0014) is now the kernel of the real XO-4;
the machine passes the identity gate; `hear.py` ran three times plus the A-414
§5 look (and one supplementary look), every run `tone_heard=no` with the
capture **exactly zero** — the same signature the pre-swap run showed. The
sound track stops here per §4; no further restarts until "hands done" (§5).

All sums below come from commands (`sha256sum`, `wc -c`) at both ends; the
evidence files are in `workshop/reports/xo4-k63-evidence/`. The full serial
log and full dmesg stay on the agent (the serial log holds the Wi-Fi BSSID);
only clean lines are quoted here.

## 1. The swap (A-416 §3(1))

Before the work the card was checked (A-416 §2, before every step): `who` = 0,
no `xo4-hands` process, `xo-lock show` = free. Lock taken for the session:
`xo-lock take systems "cron 1650 K63" --ttl 60` (released after; see §6).

| file | bytes | sha256 |
|---|---|---|
| `/boot/boot/zimage.xo4` before (the running N88 kernel) → kept as `zimage.n88` | 6,594,226 | `ad5e7078d860dacc858a34791371aaabba003328362b6881f58e6c6af6c6aef9` |
| N95's `images/zImage.mmp3-olpc-xo-4` (smarty build dir) → new `zimage.xo4` | 6,613,446 | `53ae6a0513dad2807cc3ff954646b92e8b8bab75f1a666fda03230b887b830a8` |

- The new file is **not** `one.z` (6,613,466 B, `53ec92da…`) nor `two.z`
  (6,613,458 B, `f1299b41…`) — the staged pair the N95 report §"Staged" names
  as not deployed; the note's size (6,613,446) matches `images/` exactly
  (bare zImage 6,596,968 + board DTB 16,478, per `tools/xo4-vm/n95-stage.py`).
- Path: smarty → agent scratch (sum verified: `53ae6a05…`, 6,613,446) →
  piped over SSH to the card as `zimage.xo4.n95tmp`, sum verified on the card
  (`53ae6a05…`, 6,613,446) → `mv` onto `zimage.xo4` → `sync`.
- The backup `zimage.n88` was verified identical to the pre-swap file before
  the new one went in (`cp` then `sha256sum` of both: both `ad5e7078…`).
- The sound driver is built in, so the modules on the stick were left alone.
- `/boot` had 100.9 MB free of 126.0 MB before the work — room for both files.

## 2. The reboot (A-416 §3(2))

The cable log was already running (capture pid 1251656 since 07:43,
`~/xo-logs/xo4-serial-20261230-074318.log` — stays on the agent). After
`SWAPPED-AND-SYNCED` and a last owner check (`who` = 0), one plain `reboot` at
~16:56:5x PST. The running kernel was the N88 one (`#1 SMP Tue Dec 29
15:48:29 PST 2026`), which carries patch 0001, so `reboot` cycles the power
chip (0x4b) rather than switching off — per the `tools/xo4-lab/restart.sh`
header; this was also the first real-machine exercise of that path.

The cable shows the new kernel coming up (clean lines, no BSSID quoted):

    [ 16:57:51] console [ttyS0] enabled   (Linux 6.18.70-olpcmodern)
    [ 16:57:51] Starting Xorg: OK
    [ 16:57:5x] Starting dropbear sshd: OK
    [ 16:57:56] Starting the session launcher: OK

First SSH poll (after a 90 s sleep, ~16:58:30) answered — **back in under two
minutes**, well inside the ten-minute limit of §3(3), which was therefore not
triggered. No second try was made.

## 3. The identity gate (A-416 §3(4)) — all pass

- `uname -v` = `#1 SMP Wed Dec 30 16:02:41 PST 2026` — the note's 16:02:41 ✓
- GATE-OK: `armv7l`, `olpcmodern` in `uname -r`, `PARTUUID=4f4c5043-03` in
  `/proc/cmdline`; SSH banner dropbear_2026.91.
- Card there: `0 [XO]: OLPC_XO - OLPC XO`, `pcm0c` + `pcm0p` present.
- Nothing deferred: `/sys/kernel/debug/devices_deferred` empty.
- Volume still 80: glib keyfile `volume=80`, `mute=false` (kept across the
  reboot); live mixer after boot: Speaker 31 on, **PCM 204 [80%] on**, Mic/Line
  0 capture, Loopback — the same complete set the 15:26 run found.
- New bootid `59735229-be96-40af-8712-e21a2dc48dac` (old: `97c858f9-…`) —
  confirms a fresh boot, not a resumed session.
- Sugar is up (Xorg + `dbus-run-session -- sugar` running): the machine is
  ready for the owner's hands test with the new kernel, whenever they start it.

## 4. The sound runs (A-416 §3(5), §4) — done 17:00–17:07 PST, before 22:00

`/usr/bin/hear.py` on the stick is the mic-first version the repo has
(`e60cf1e913f1d2706472777535ffce7192eac3338de6216fcbbab30934648796` ==
`tools/xo4-lab/hear.py`), unchanged. Owner check (`who` = 0, no `xo4-hands`)
before every run.

**Runs 1–3** (plain `hear.py plughw:0,0`): every run `rc=0`,
`tone_took=3.02 s`, **`tone_heard=no`**, capture exactly zero on both
channels (`level_at_tone=0.00`, `loudest_sample=0`, `tone_freq_hz 0`,
`tone_margin_x -1.0` on ch0 and ch1). All four hear outputs in this evidence
set are byte-identical (`47989a7a6c4c2957735d5a5b925483c57fa28c09c737f2a72c
fd85651e6fad53`, and the same sum the 15:32 watch run had) — hear.py's output
is deterministic, not a mix-up.

**Run 3 = the A-414 §5 look** (`k63-watch.sh`, the accepted `a414-watch.sh`
logic with renamed outputs): `RUNNING=yes` seen at 2.9 s (29 × 0.1 s) — the
look is inside the tone, on the live card. At the look: pcm0p RUNNING, delay
1004 frames, hw_ptr 14573 → 15646; pcm0c RUNNING; tdma counters +103 (205)
and +104 (206) per 0.5 s.

**One gap and its repair:** run 3's look came back with empty `clk_summary`
and regmap sections — debugfs was not mounted after the plain `reboot`
(`restart.sh` mounts it; I followed the note's `reboot` and forgot the mount).
debugfs was mounted (read-only interfaces; verified present: `audio_pll`
12288000, `sspa0_div` 1536000, regmap `0-001a`), and one supplementary look
(`k63-look2.sh`) was run: same result — `RUNNING` at 2.9 s, `tone_heard=no`,
capture exactly zero — now with the full sections:

- clk_summary at the look: `sspa0_clk` 2 users, 1536000, enabled (bitclk of
  `c0ffdc00.audio-controller`); `sspa0_div` 1536000 enabled; `audio_pll`
  12288000 enabled; `audio_clk` 2 users, rate reads 0 (the same note as the
  15:32 run: "not explained" — unchanged).
- tdma counters +101 (205) and +101 (206) per 0.5 s; pcm0p delay 993 (the
  15:32 run also showed 993); hw_ptr advancing.
- rt5631 registers (`0-001a`) present and readable at the look — the chip
  answers I2C, as before.

**dmesg** (audio lines only; full dmesg stays on the agent): the boot fixed
the dependency cycle between the audio codec and controller (the N95 patch
pair at work — driver core fixed it, no deferred devices); ALSA initialized;
one benign `-22` at the end of each of the four runs (`snd_soc_dai_set_sysclk`
— A-409 §2: "one per run, at the end"); no other audio/DMA errors, no oops.
Nothing new is attributable to 0013/0014 on the real machine.

## 5. Verdict (A-416 §4)

"no" with zeros → **0014 wasn't it.** The failure signature on the real
machine is unchanged by the N95 kernel: the engine runs (pointers move, tdma
IRQs count at the same rate, clocks on, chip answers I2C) and the capture is
still exactly zero. The 15:32 finding stands — what the driver hands to the
transfer engine is not what the microphone port carries. Per §4: **stop** —
no further sound-fix attempts on the real machine; K55's sound part stays
gated (it needs a different way in, or the owner's ear at the hands test).
Sound stays UNPROVEN on the real machine.

## 6. State left behind

- The XO-4 runs the N95 kernel; Sugar is up; the machine is ready for the
  owner's hands test. `zimage.n88` (the N88 kernel) stays on the stick as the
  owner's rollback; `zimage.xo4` is now N95.
- `xo-lock` was taken ("cron 1650 K63", held across the reboot) and released
  at the end of the work.
- debugfs is now mounted on the card (it was not after the plain reboot).
- The serial capture (pid 1251656) is still running → `~/xo-logs/`
  (`xo4-serial-20261230-074318.log`, contains the BSSID — stays on the agent).
- Per A-416 §5: no more restarts until "hands done".

## Evidence (sums by command; files in `xo4-k63-evidence/`)

| file | sha256 |
|---|---|
| `k63-hear1.txt`, `k63-hear2.txt` (runs 1–2) | `47989a7a6c4c2957735d5a5b925483c57fa28c09c737f2a72cdf85651e6fad53` (identical) |
| `k63-watch.sh` (run 3 script) | `e8ba799cd81b9fec43dde9041579caf2cdeab7d25bf9312a746ea5d38f93bb51` |
| `k63-watch-hear.txt` (run 3) | `47989a7a6c4c2957735d5a5b925483c57fa28c09c737f2a72cdf85651e6fad53` |
| `k63-watch-look.txt` (run 3 look; clk/regmap sections empty — debugfs note in §4) | `cf8b5a62a0d0dba373d3af575c41eba642a4270875356a0fc3e9a34b69110315` |
| `k63-look2.sh` (supplementary script) | `c16ca6e819185e4e929b5d2a9c190a4eb1f520a99af004fb124ffc622e594e9b` |
| `k63-look2-hear.txt` (supplementary) | `47989a7a6c4c2957735d5a5b925483c57fa28c09c737f2a72cdf85651e6fad53` |
| `k63-look2-look.txt` (supplementary look, full sections) | `e8d7dd12b2e8ef6f7a5fe5803e9b88fbe699cafa8f89eb61b6eee71e96b6b81c` |
| `k63-dmesg-audio.txt` (audio-only dmesg: cycle fix + the four -22 lines) | `0410cedef77ee314f1460e55df8b43d50197a24888327557312a60ab4a06ce8f` |
