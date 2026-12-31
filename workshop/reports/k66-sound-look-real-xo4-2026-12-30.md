# K66 — the look again with the repaired sound-look.py (A-419), real XO-4

**Date:** 2026-12-30, 19:51–19:54 PST. **Task:** K66 (A-419 §3, on A-418 §3).
**Result: the repaired script ran clean in both rounds — no `Bus error`, every register
printed.** The five pins all match the original. While the tone plays, the three power
switches read `00000000` (original `00000700` / `0000000f` / `0000000f`). The engine
plays from inside the sound memory and the loudest sample there is **11000** in both
rounds. hear.py unchanged: `tone_heard=no`, exact zeros, as K63–K65. No conclusions
drawn; the architect reads (A-418 §6).

## 1. Gate and owner check (before every step, A-416 §2 / A-418 §3)

- SSH to `root@192.168.3.53`: `uname -m` = `armv7l`, `uname -r` = `6.18.70-olpcmodern`,
  `/proc/cmdline` has `PARTUUID=4f4c5043-03` — the gate of HERMES-START (bench XO-4 §1) passes.
- `who`: empty. No `xo4-hands` process (the first `ps | grep -c` hit was the SSH command
  line itself; a full `ps` shows no such process). No logins (`last` empty), no pts sessions.
  Nobody at the machine.
- Serial log (capture-xo4-serial.py, pid 1251656, running since 07:43): still running.
- `xo-lock take systems "cron 1950 K66" --ttl 45` (free before, bootid
  `1cd26484-…` — the same boot as K64/K65, no restart since). Released at the end.

## 2. The script, copied by command (A-412, dropbear: no scp)

The repaired `tools/xo4-lab/sound-look.py` (commit `cdada06a`, A-419 §2: before the tone
only the pins, the power switches while it plays, `…1e4` not at all) → `/root/sound-look.py`
through an SSH pipe.

| end | sha256 | bytes |
|---|---|---|
| agent (repo) | `b50b80fc01b5929beae573ae10e67b66157ad372d420a9131fc8fcd7ac64229a` | 4896 |
| XO-4 `/root/` | `b50b80fc01b5929beae573ae10e67b66157ad372d420a9131fc8fcd7ac64229a` | 4896 |

(`/root/sound-look.py` on the machine was the old `68ddb64e…` copy of K65; it was
replaced by the repaired one, as A-419 §3 asks.) `/usr/bin/hear.py` sha256 `e60cf1e9…`
— unchanged from K63/K64/K65. The script was not changed; no address outside the script
was read; it ran with `hear.py` both times (A-418 §3).

## 3. Round 1 (~19:52 PST) — the exact command of A-418 §3

`hear.py > /root/k66-hear.txt 2>&1 & python3 /root/sound-look.py > /root/k66-look.txt 2>&1; wait`

Both outputs, whole, by command, in the files below and in
`workshop/reports/xo4-k66-evidence/` (`k66-hear.txt`, `k66-look.txt`,
`k66-hear2.txt`, `k66-look2.txt`, `xo-side-sums-and-dmesg.txt`; sums match at both ends).

## 4. Round 2 (~19:54 PST, a minute later) — same result

Same command, `k66-hear2.txt` / `k66-look2.txt`. Identical pins, power, PLL and port
values; only the engine pointers moved (they are live DMA positions). `diff` of the two
look outputs: only those five pointer lines differ.

## 5. The lines with "<-- different" (A-418 §6 / A-419 §3)

The same eight in both rounds (full lines in the outputs above):

```
d428210c  power: sound clock and switch    00000000  original 00000700   <-- different
d4282164  power: bus clocks                00000000  original 0000000f   <-- different
d4282240  power: core and memory           00000000  original 0000000f   <-- different
c0ffd820  engine: play to                  c0ffdc80  original 00000080   <-- different
c0ffd814  engine: record from              c0ffdc00  original 00000080   <-- different
c0ffdc34  port: clock dividers             00020903  original 00000903   <-- different
c0ffdc38  port: PLL 0                      a00da18d  original a00da191   <-- different
c0ffdc3c  port: PLL 1                      00010801  original 30010801   <-- different
```

Facts beside them, no conclusions: the engine's `play from` was `d1030774` (round 1) and
`d1030390` (round 2) — both inside the sound memory `0xd1030000–0xd1050000` — and the
loudest sample at `play from` was **11000** in both rounds. `streams still running after
the look: yes` in both. The two `engine: play to` / `record from` "different" lines hold
live port addresses where the original table has `0x80`.

## 6. dmesg and machine health

No `Bus error`, no new external abort. The last two aborts in dmesg are K65's own
(`3246 s`, `3309 s`, from the old script). Since the rounds only the benign
`rt5631 … (-22) at snd_soc_dai_set_sysclk()` lines, one per `hear.py` run, as in
K63/K64 (A-409 §2). Machine healthy after both rounds: SSH fine, load 0.39, bootid
`1cd26484-…` unchanged. Nothing changed on the machine except `/root/sound-look.py`
(the repaired copy A-419 §3 asks for) and the four `/root/k66-*.txt` outputs.

## 7. State after

- The real XO-4 still runs N98 (`zimage.xo4`, `a728b09c…`), bootid `1cd26484-…`. No
  restart (A-419 §5: none until "hands done"). K63/K64's kernel backups intact.
- Next per A-419 §4–5: N49 — one activity at a time from a clean pair (both guests
  restarted), **Calculate first**; then K62, N96, N97; K57 from 22:00.

## Appendix — the four outputs, whole, by command (A-412)

### k66-hear.txt (round 1, sha256 below):
```
tone_took=3.02 s (3 is right) breaks: speaker 0, microphone 0
channel 0: level_at_tone=0.00 level_beside=0.00 loudest_sample=0
channel 1: level_at_tone=0.00 level_beside=0.00 loudest_sample=0
tone_heard=no
```

### k66-look.txt (round 1):
```
# pins, always on
d401e0b4  pin 24 clock for the sound chip  00000145  original 00000145
d401e0b8  pin 25 bit clock                 00000141  original 00000141
d401e0bc  pin 26 frame                     00000041  original 00000041
d401e0c0  pin 27 to the sound chip         00000141  original 00000141
d401e0c4  pin 28 from the sound chip       000000c1  original 000000c1
# while the tone plays
d428210c  power: sound clock and switch    00000000  original 00000700   <-- different
d4282164  power: bus clocks                00000000  original 0000000f   <-- different
d4282240  power: core and memory           00000000  original 0000000f   <-- different
c0ffd810  engine: play from                d1030774  
c0ffd820  engine: play to                  c0ffdc80  original 00000080   <-- different
c0ffd840  engine: play control             00815020  
c0ffd870  engine: play descriptor          d1032050  
c0ffd814  engine: record from              c0ffdc00  original 00000080   <-- different
c0ffd824  engine: record to                d103129c  
c0ffd844  engine: record control           00815008  
c0ffd874  engine: record descriptor        d1032000  
c0ffdc08  port: record format              000801a5  original 000801a5
c0ffdc0c  port: record frame, on           01f503f1  original 01f503f1
c0ffdc10  port: record limit               00000000  original 00000000
c0ffdc20  port: record queue               00000047  
c0ffdc34  port: clock dividers             00020903  original 00000903   <-- different
c0ffdc38  port: PLL 0                      a00da18d  original a00da191   <-- different
c0ffdc3c  port: PLL 1                      00010801  original 30010801   <-- different
c0ffdc88  port: play format                000801a5  original 000801a5
c0ffdc8c  port: play frame, on             01f103f1  original 01f103f1
c0ffdc90  port: play limit                 00000001  original 00000001
c0ffdca0  port: play queue                 00000047  
loudest sample where the engine plays from: 11000
streams still running after the look: yes
```

### k66-hear2.txt (round 2):
```
tone_took=3.02 s (3 is right) breaks: speaker 0, microphone 0
channel 0: level_at_tone=0.00 level_beside=0.00 loudest_sample=0
channel 1: level_at_tone=0.00 level_beside=0.00 loudest_sample=0
tone_heard=no
```

### k66-look2.txt (round 2):
```
# pins, always on
d401e0b4  pin 24 clock for the sound chip  00000145  original 00000145
d401e0b8  pin 25 bit clock                 00000141  original 00000141
d401e0bc  pin 26 frame                     00000041  original 00000041
d401e0c0  pin 27 to the sound chip         00000141  original 00000141
d401e0c4  pin 28 from the sound chip       000000c1  original 000000c1
# while the tone plays
d428210c  power: sound clock and switch    00000000  original 00000700   <-- different
d4282164  power: bus clocks                00000000  original 0000000f   <-- different
d4282240  power: core and memory           00000000  original 0000000f   <-- different
c0ffd810  engine: play from                d1030390  
c0ffd820  engine: play to                  c0ffdc80  original 00000080   <-- different
c0ffd840  engine: play control             00815020  
c0ffd870  engine: play descriptor          d1032040  
c0ffd814  engine: record from              c0ffdc00  original 00000080   <-- different
c0ffd824  engine: record to                d1031eb4  
c0ffd844  engine: record control           00815008  
c0ffd874  engine: record descriptor        d1032030  
c0ffdc08  port: record format              000801a5  original 000801a5
c0ffdc0c  port: record frame, on           01f503f1  original 01f503f1
c0ffdc10  port: record limit               00000000  original 00000000
c0ffdc20  port: record queue               00000047  
c0ffdc34  port: clock dividers             00020903  original 00000903   <-- different
c0ffdc38  port: PLL 0                      a00da18d  original a00da191   <-- different
c0ffdc3c  port: PLL 1                      00010801  original 30010801   <-- different
c0ffdc88  port: play format                000801a5  original 000801a5
c0ffdc8c  port: play frame, on             01f103f1  original 01f103f1
c0ffdc90  port: play limit                 00000001  original 00000001
c0ffdca0  port: play queue                 00000047  
loudest sample where the engine plays from: 11000
streams still running after the look: yes
```

### sums both ends + dmesg tail (xo-side-sums-and-dmesg.txt):
```
47989a7a6c4c2957735d5a5b925483c57fa28c09c737f2a72cdf85651e6fad53  /root/k66-hear.txt
7ad27f8092cf990d2c5481921cfcbd42d7f9ebfde75030dcd100c18b7deaa59a  /root/k66-look.txt
47989a7a6c4c2957735d5a5b925483c57fa28c09c737f2a72cdf85651e6fad53  /root/k66-hear2.txt
2d82811765217156d1403e5b1f39ac5669e8721df9906abd602f5e9307f74e6d  /root/k66-look2.txt
b50b80fc01b5929beae573ae10e67b66157ad372d420a9131fc8fcd7ac64229a  /root/sound-look.py

[   17.633452] mwifiex_sdio mmc2:0001:1: CMD_RESP: cmd 0x242 error, result=0x2
[   17.880291] mwifiex_sdio mmc2:0001:1: info: MWIFIEX VERSION: mwifiex 1.0 (14.68.35.p66.0) 
[   17.909728] mwifiex_sdio mmc2:0001:1: driver_version = mwifiex 1.0 (14.68.35.p66.0) 
[   26.081311] genpd_provider gpu: sync_state() pending due to d4014000.timer
[   26.103412] genpd_provider gpu: sync_state() pending due to d4010000.rtc
[   26.965188] mwifiex_sdio mmc2:0001:1: info: trying to associate to bssid <redacted: the router's radio address, A-398>
[   27.058209] mwifiex_sdio mmc2:0001:1: assoc: associated with <redacted>
[   27.093218] mwifiex_sdio mmc2:0001:1: info: associated to bssid <redacted> successfully
[   27.193342] mwifiex_sdio mmc2:0001:1: key: send EAPOL to <redacted>
[   27.267597] mwifiex_sdio mmc2:0001:1: key: send EAPOL to <redacted>
[   27.349879] mwifiex_sdio mmc2:0001:1: CMD_RESP: cmd 0x23f error, result=0x2
[  123.486517] mwifiex_sdio mmc2:0001:1: CMD_RESP: cmd 0x23f error, result=0x2
[  231.130264] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
[  238.093293] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
[  260.385045] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
[ 3246.079470] 8<--- cut here ---
[ 3246.089655] Unhandled fault: external abort on non-linefetch (0x018) at 0x769911e4
[ 3246.152100] [769911e4] *pgd=70556831
[ 3253.150902] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
[ 3309.002793] 8<--- cut here ---
[ 3309.012913] Unhandled fault: external abort on non-linefetch (0x018) at 0x76a741e4
[ 3309.076236] [76a741e4] *pgd=705a7831
[ 3316.079918] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
[ 6795.743158] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
[ 6869.636029] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
47989a7a6c4c2957735d5a5b925483c57fa28c09c737f2a72cdf85651e6fad53  workshop/reports/xo4-k66-evidence/k66-hear2.txt
47989a7a6c4c2957735d5a5b925483c57fa28c09c737f2a72cdf85651e6fad53  workshop/reports/xo4-k66-evidence/k66-hear.txt
2d82811765217156d1403e5b1f39ac5669e8721df9906abd602f5e9307f74e6d  workshop/reports/xo4-k66-evidence/k66-look2.txt
7ad27f8092cf990d2c5481921cfcbd42d7f9ebfde75030dcd100c18b7deaa59a  workshop/reports/xo4-k66-evidence/k66-look.txt
```
