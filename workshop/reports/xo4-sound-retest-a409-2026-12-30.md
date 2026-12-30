# XO-4 sound retest — A-409 §4–6 — 2026-12-30, 13:00–13:05 PST

Operator: Hermes (cron run started 12:20 PST). Machine: bench XO-4, 192.168.3.53.
Lock: `cron-1220-a409` (90 min; released after the test). No HOLD. Owner absent (`who`: 0 sessions).
Supersedes: the sysclk-blocker reading of `xo4-a408-window-2026-12-30.md` (per A-409 §2).

## Gate — 13:00:50 PST, same command as the PCM set

- `date -u`: Wed Dec 30 21:00:50 UTC 2026 (= 13:00:50 PST — the §6 window is open)
- `uname -m`: armv7l · `uname -r`: 6.18.70-olpcmodern
- `/proc/cmdline`: `PARTUUID=4f4c5043-03`
- xo4-hands: **not running** (`ps | grep xo4-hand[s]`, rc=1). Note: this image has no `pgrep`; the first gate line was inconclusive and was redone with `ps` before any tone.
- Lock: held by `cron-1220-a409` · `who`: 0 sessions
- PCM before: `204,204` (set by the 10:30 run) · set to `204,204` again (idempotent) · after: `204,204`

## A-409 §5 — why PCM was 0 (read-only, no sound involved)

As Sugar's user (olpc, via Sugar's session bus `unix:path=/tmp/dbus-ieGRZBiGxr`):

    volume: 0
    mute:   false

- No dconf user database exists (`/home/olpc/.local/share/dconf` absent; no `dconf` binary on the image) → the 0 is the schema default, never saved or changed (the owner never touched the volume keys).
- The new S40xo-mixer on the stick (`/etc/init.d/S40xo-mixer`, sha256 `e4a19d00…` == repo `board/common/rootfs-overlay/etc/init.d/S40xo-mixer`) has mtime 1798644480.9 — **28.1 s before the last boot** (btime 1798644509). The new RT5631 version therefore ran at boot and set PCM 204 among the others.
- So: Sugar put its own volume (0) back over the mixer's 204 after the session came up — exactly the §5 hypothesis. The other RT5631 controls survived (the 10:30 run's capture shows them set); only PCM was reset — consistent with "Sugar only sets the volume its keys change ('PCM' on the XO-4)".
- Per §5: **said so, not changed** (gsettings untouched; PCM left at 204 — it was already 204 from the 10:30 run).
- Per §2: the `set_sysclk -22` lines are the normal "sound ends → clock set to 0 → chip refuses 0" (same as A-386). The 10:32 run's sysclk-blocker conclusion is superseded; not blamed here; device-tree clocks untouched.

## A-409 §4 — hear.py deployed

- `/usr/bin/hear.py` replaced by SSH pipe; sha256 `e9f0b9ea363780ae83557e0c37110c1c311976c3e4458403d6579bf712b4441f` == repo `tools/xo4-lab/hear.py` @ 2ccae0aa (verified at both ends after the copy).
- Old kept as `/usr/bin/hear.py.orig`: sha256 `6a73aa036d213863bed4bc49ef90b780a1fd4b1d03bf49584ad8163035c7dcae` (2946 B — the version of the four "no"s).
- debugfs was not mounted; mounted it for the §6 capture: `mount -t debugfs debugfs /sys/kernel/debug`.

## A-409 §6 — the test (after 13:00 PST, xo4-hands not running)

PCM to 204 (verified above), then `python3 /usr/bin/hear.py plughw:0,0` three times. All lines:

**Run 1 — 13:01:01 PST (dmesg t=19952.5):**

    sound: I/O error

**Run 2 — 13:02:34 PST (dmesg t=20046.0).** Second-channel capture at +1.2 s, inside the
3 s tone window, from a concurrent session while hear.py played (script:
`~/xo-logs/a409-run2-script.sh`; hear.py backgrounded on the XO so the capture runs
while it plays):

    =CLK-SUMMARY=
              i2s1_pll                   0       0        0        2047991     0          0     50000      Y            deviceless                      no_connection_id
                 i2s1_clk                0       0        0        2047991     0          0     50000      Y            deviceless                      no_connection_id
              i2s0_pll                   0       0        0        2047991     0          0     50000      Y            deviceless                      no_connection_id
                 i2s0_clk                0       0        0        2047991     0          0     50000      N            deviceless                      no_connection_id
             i2s_pll                     0       0        0        99666667    0          0     50000      Y   deviceless                      no_connection_id
            audio_pll                    0       0        0        12288000    0          0     50000      Y   deviceless                      no_connection_id
               sspa1_mux                 0       0        0        12288000    0          0     50000      Y            deviceless                      no_connection_id
              sspa1_div                  0       0        0        12288000    0          0     50000      Y            deviceless                      no_connection_id
                 sspa1_clk               0       0        0        12288000    0          0     50000      N            deviceless                      no_connection_id
               sspa_mux                  0       0        0        12288000    0          0     50000      Y            deviceless                      no_connection_id
              sspa0_div                  0       0        0        1536000     0          0     50000      Y            deviceless                      no_connection_id
                 sspa0_clk               0       0        0        1536000     0          0     50000      N       c0ffdc00.audio-controller       bitclk
             audio_clk                   2       2        0        0           0          0     50000      Y   audio-controller@c0ffdc00       no_connection_id
                                                                                                           c0ffdc00.audio-controller       audio
                                                                                                           c0ffdc30.clocks                 audio
    =PCM0P-STATUS=
    closed
    =PCM0P-HW=
    closed
    =RUN2-HEAR-OUTPUT=
    sound: I/O error

Idle baseline for comparison (before any run): `sspa0_clk` 64000, `audio_pll` 2048000.

**Run 3 — 13:03:06 PST (dmesg t=20077.3):**

    sound: I/O error

**dmesg, audio-related lines, all since boot** (`grep -iE "rt5631|sspa|olpc.*audio|audio.*olpc|dma|pcm|asoc|snd"`, full file `~/xo-logs/a409-dmesg-xo4-20261230.txt`):

    [ 9950.340664] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
    [ 9960.519707] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
    [ 9970.642913] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
    [10040.637305] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
    [10455.097248] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
    [10455.665186] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
    [10457.436924] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
    [10463.891828] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
    [10467.911017] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
    [19952.491257] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
    [20045.983634] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
    [20077.299794] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi

The first nine are the 10:32 run's (t≈2.8 h after boot); the last three are one per
hear.py run, at run end — the benign "clock to 0 refused" of A-409 §2. None at boot.
No other audio/DMA/ASoC error lines exist in the log.

**Post-test state:** `pcm0p`/`pcm0c` status and hw_params all `closed`; PCM still
`204,204`; machine otherwise as found.

## Reading — none of the four §6 outcomes covers this; a new mode

- No run produced a tone measurement: no `tone_took`, no per-channel levels, no
  `tone_heard`. Each printed exactly one line, `sound: I/O error` — an ALSA
  read/write returned -EIO and `snd_pcm_recover` refused it (hear.py's check path,
  exit 1).
- One line per run fits the **capture (read) side** failing first: main reads at
  +0.5 s; a playback-side failure before +0.5 s would also have printed "the tone
  ended at once" (absent); the daemon player thread is killed by the exit before it
  can print.
- **The bit clock is correct**: `sspa0_clk` = 1536000 Hz during the run
  (48 kHz × 2 ch × 16 bit), `audio_pll` up at 12288000 (idle: 64000 / 2048000).
  The A-409 §3 one-channel fault (768 kHz) is **gone at the clock level** — the new
  hear.py's two-channel setup took effect on the existing kernel, as §4 expected.
- `pcm0p` was already `closed` at +1.2 s: the streams were down within ~0.5–1.2 s
  of start.
- dmesg is silent on the kernel side for the EIO (only the benign end-of-run -22s).
- Contrast with the 10:32 run (old one-channel hear.py): the capture returned zeros
  with overruns, no EIO. The two-channel capture read now EIOs where the
  one-channel read returned silence.
- Hypotheses (unproven, for the architect): (a) the driver's two-channel
  **capture** path faults on the real hardware — patch 0013 territory; N95 tests
  that patch on the virtual XO-4 first. (b) The playback write failed just after
  main's +0.5 s check and tore down the shared port, EIO'ing the capture read
  (less consistent: the clock stayed correct and nothing reached the kernel log).
- Stopped per §6: no further runs, no tuning (A-386).

## Changed / not changed

Changed: `/usr/bin/hear.py` (old kept as `.orig`); debugfs mounted; PCM re-set to
204 (it was already 204).
Not changed: gsettings volume/mute (§5); device-tree clocks (§2); kernel; no
restart; nothing on the screen (A-408); no other recording (A-386 — numbers only,
nothing kept).

## Board / next

- K55's sound gate is still unmet (no `tone_heard=yes`); row note updated.
- Per §6: "whatever comes out, I read it first" — awaiting the architect. Next
  board task remains N49 unless the mailbox redirects.

Artifacts (Pi): `~/xo-logs/a409-hear-run1-xo4-20261230.txt`,
`a409-hear-run2-clk-xo4-20261230.txt`, `a409-hear-run3-xo4-20261230.txt`,
`a409-dmesg-xo4-20261230.txt`, `a409-run2-script.sh`.
