# K68 — the sound look on the real XO-4 with the new script (A-421)

Run: cron, 2026-12-30 ~21:25–21:47 PST. Machine: the real XO-4 (192.168.3.53),
N98 kernel, bootid 1cd26484-2c41-4a4a-aa9c-6f48c9cd397f (unchanged), no restart.
Directive: A-421 (K68). Gate and owner check as in K66. Raw outputs below come
from the evidence files by command (A-412). No conclusion, no patch (A-421 §5).

## 0. Gate, owner check, lock, session facts

```
# K68 session facts, captured 2026-12-30 ~21:46 PST (read-only, after the run)
gate: GATE-PASS  kernel: 6.18.70-olpcmodern
bootid: 1cd26484-2c41-4a4a-aa9c-6f48c9cd397f
who: 0 logged in
xo4-hands: none
tainted: 4672
cache_bypass: N
uptime: 13139 s
lock:    free
bootid:  1cd26484-2c41-4a4a-aa9c-6f48c9cd397f
--- dmesg last 20:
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
[12634.852247] rt5631 0-001a: debugfs cache_bypass=Y forced
[12634.893622] rt5631 0-001a: debugfs cache_bypass=N forced
[12637.074428] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
[12706.940160] rt5631 0-001a: debugfs cache_bypass=Y forced
[12706.981752] rt5631 0-001a: debugfs cache_bypass=N forced
[12709.139638] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
[12806.747151] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
```

Banner read before login: SSH-2.0-dropbear_2020.81 (via /dev/tcp, agent side).
Lock taken before the run: `xo-lock take systems "cron 2125 K68" --ttl 30`;
released after: `xo-lock: released (was systems)`, then `lock: free`.
debugfs was mounted before the run (/proc/mounts; /sys/kernel/debug/regmap/0-001a
present); cache_bypass read N before, after round 1, after round 2 and after the
loopback step (A-421 §3).

## 1. Tools (shas at both ends, by command)

```
# agent side:
44d0fa5d8c4ee04344bdd1d28877d5e1754f14c20210fad472b58f30d4c7fc12  tools/xo4-lab/sound-look.py
e60cf1e913f1d2706472777535ffce7192eac3338de6216fcbbab30934648796  tools/xo4-lab/hear.py
# card side (after the run):
44d0fa5d8c4ee04344bdd1d28877d5e1754f14c20210fad472b58f30d4c7fc12  /root/sound-look.py
e60cf1e913f1d2706472777535ffce7192eac3338de6216fcbbab30934648796  /usr/bin/hear.py
103264492372280bae3157639a333ee1cdb9854f1ca29e311b7fd927fcee0ed0  /root/k68-recmix.sh
```

sound-look.py: the new script from the pull (A-421 §2), copied to /root/ by pipe.
hear.py: /usr/bin/hear.py, sha equals the repo copy — unchanged (A-421 §4).

## 2. Round 1 (A-418 §3 command, files k68-hear1/k68-look1)

```
# pins, always on
d401e0b4  pin 24 clock for the sound chip  00000145  original 00000145
d401e0b8  pin 25 bit clock                 00000141  original 00000141
d401e0bc  pin 26 frame                     00000041  original 00000041
d401e0c0  pin 27 to the sound chip         00000141  original 00000141
d401e0c4  pin 28 from the sound chip       000000c1  original 000000c1
# while the tone plays
d428290c  power: sound clock and switch    00000712  original 00000700   <-- different
d4282964  power: bus clocks                0000000f  original 0000000f
d4282a40  power: core and memory           0000000f  original 0000000f
c0ffd810  engine: play from                d1030ba4  
c0ffd820  engine: play to                  c0ffdc80  original 00000080   <-- different
c0ffd840  engine: play control             00815020  
c0ffd870  engine: play descriptor          d1032060  
c0ffd814  engine: record from              c0ffdc00  original 00000080   <-- different
c0ffd824  engine: record to                d10316b4  
c0ffd844  engine: record control           00815008  
c0ffd874  engine: record descriptor        d1032010  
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
# the wires
pin 24 clock for the sound chip  high   0 %, changes   0 %
pin 25 bit clock                 high   0 %, changes   0 %
pin 26 frame                     high   0 %, changes   0 %
pin 27 to the sound chip         high   0 %, changes   0 %
pin 28 from the sound chip       high   0 %, changes   0 %
# the sound chip: register, Linux's note, the chip itself
00 0000 0000
02 4848 4848
04 4747 4747
06 a080 a080
0a 0808 0808
0c 0000 0000
0e 0000 0000
10 3333 3333
12 0000 0000
14 b0b0 b0b0
16 0000 0000
18 0010 0010
1a dfc0 dfc0
1c dfc0 dfc0
1e 88c0 88c0
20 88c0 88c0
22 5500 5500
24 3000 3000
26 8808 8808
28 d8d8 d8d8
2a 6c00 6c00
2c 0040 0040
34 8000 8000
36 8000 8000
38 1000 1000
3a 93e0 93e0
3b f00c f00c
3c e11e e11e
3e ccc0 ccc0
40 3e00 3e00
42 0000 0000
44 0000 0000
48 0000 0000
4a 0f1c 0f1c
4c 0000 0000
52 2040 2040
54 c003 c003
56 8000 8000
5a 0000 0000
5c 07e0 07e0
64 0206 0206
65 0000 0000
66 2000 2000
68 0553 0553
6a 0056 0056
6c 302f 302f
6e 0000 0000
7a 0003 0003
7c 10ec 10ec
7e 6132 6132
streams still running after the look: NO, the values may be wrong
```

```
tone_took=3.02 s (3 is right) breaks: speaker 0, microphone 0
channel 0: level_at_tone=0.00 level_beside=0.00 loudest_sample=0
channel 1: level_at_tone=0.00 level_beside=0.00 loudest_sample=0
tone_heard=no
```

## 3. Round 2 (one minute after round 1, files k68-hear2/k68-look2)

```
# pins, always on
d401e0b4  pin 24 clock for the sound chip  00000145  original 00000145
d401e0b8  pin 25 bit clock                 00000141  original 00000141
d401e0bc  pin 26 frame                     00000041  original 00000041
d401e0c0  pin 27 to the sound chip         00000141  original 00000141
d401e0c4  pin 28 from the sound chip       000000c1  original 000000c1
# while the tone plays
d428290c  power: sound clock and switch    00000712  original 00000700   <-- different
d4282964  power: bus clocks                0000000f  original 0000000f
d4282a40  power: core and memory           0000000f  original 0000000f
c0ffd810  engine: play from                d1030f70  
c0ffd820  engine: play to                  c0ffdc80  original 00000080   <-- different
c0ffd840  engine: play control             00815020  
c0ffd870  engine: play descriptor          d1032070  
c0ffd814  engine: record from              c0ffdc00  original 00000080   <-- different
c0ffd824  engine: record to                d1031a94  
c0ffd844  engine: record control           00815008  
c0ffd874  engine: record descriptor        d1032020  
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
# the wires
pin 24 clock for the sound chip  high   0 %, changes   0 %
pin 25 bit clock                 high   0 %, changes   0 %
pin 26 frame                     high   0 %, changes   0 %
pin 27 to the sound chip         high   0 %, changes   0 %
pin 28 from the sound chip       high   0 %, changes   0 %
# the sound chip: register, Linux's note, the chip itself
00 0000 0000
02 4848 4848
04 4747 4747
06 a080 a080
0a 0808 0808
0c 0000 0000
0e 0000 0000
10 3333 3333
12 0000 0000
14 b0b0 b0b0
16 0000 0000
18 0010 0010
1a dfc0 dfc0
1c dfc0 dfc0
1e 88c0 88c0
20 88c0 88c0
22 5500 5500
24 3000 3000
26 8808 8808
28 d8d8 d8d8
2a 6c00 6c00
2c 0040 0040
34 8000 8000
36 8000 8000
38 1000 1000
3a 93e0 93e0
3b f00c f00c
3c e11e e11e
3e ccc0 ccc0
40 3e00 3e00
42 0000 0000
44 0000 0000
48 0000 0000
4a 0f1c 0f1c
4c 0000 0000
52 2040 2040
54 c003 c003
56 8000 8000
5a 0000 0000
5c 07e0 07e0
64 0206 0206
65 0000 0000
66 2000 2000
68 0553 0553
6a 0056 0056
6c 302f 302f
6e 0000 0000
7a 0003 0003
7c 10ec 10ec
7e 6132 6132
streams still running after the look: NO, the values may be wrong
```

```
tone_took=3.02 s (3 is right) breaks: speaker 0, microphone 0
channel 0: level_at_tone=0.00 level_beside=0.00 loudest_sample=0
channel 1: level_at_tone=0.00 level_beside=0.00 loudest_sample=0
tone_heard=no
```

diff look1 look2 (only the engine buffer addresses move between rounds):

```
11c11
< c0ffd810  engine: play from                d1030ba4  
---
> c0ffd810  engine: play from                d1030f70  
14c14
< c0ffd870  engine: play descriptor          d1032060  
---
> c0ffd870  engine: play descriptor          d1032070  
16c16
< c0ffd824  engine: record to                d10316b4  
---
> c0ffd824  engine: record to                d1031a94  
18c18
< c0ffd874  engine: record descriptor        d1032010  
---
> c0ffd874  engine: record descriptor        d1032020  
```

## 4. The mic-less loopback (A-421 §4)

The four controls exist. Full RECMIX control list:

```
numid=33,iface=MIXER,name='OUTMIXL Mixer RECMIXL Playback Switch'
numid=34,iface=MIXER,name='OUTMIXL Mixer RECMIXR Playback Switch'
numid=50,iface=MIXER,name='OUTMIXR Mixer RECMIXL Playback Switch'
numid=49,iface=MIXER,name='OUTMIXR Mixer RECMIXR Playback Switch'
numid=23,iface=MIXER,name='RECMIXL Mixer AXILVOL Capture Switch'
numid=22,iface=MIXER,name='RECMIXL Mixer MIC1_BST1 Capture Switch'
numid=24,iface=MIXER,name='RECMIXL Mixer MONOIN_RX Capture Switch'
numid=21,iface=MIXER,name='RECMIXL Mixer OUTMIXL Capture Switch'
numid=26,iface=MIXER,name='RECMIXR Mixer AXIRVOL Capture Switch'
numid=27,iface=MIXER,name='RECMIXR Mixer MIC2_BST2 Capture Switch'
numid=25,iface=MIXER,name='RECMIXR Mixer MONOIN_RX Capture Switch'
numid=28,iface=MIXER,name='RECMIXR Mixer OUTMIXR Capture Switch'
numid=29,iface=MIXER,name='SPKMIXL Mixer RECMIXL Playback Switch'
numid=54,iface=MIXER,name='SPKMIXR Mixer RECMIXR Playback Switch'
```

Saved values before (numid 22=MIC1_BST1, 27=MIC2_BST2, 21=OUTMIXL Capture,
28=OUTMIXR Capture), the during state (22/27 off, 21/28 on), hear.py run once,
then the saved values put back:

```
# before:
numid=22,iface=MIXER,name='RECMIXL Mixer MIC1_BST1 Capture Switch'
  ; type=BOOLEAN,access=rw------,values=1
  : values=on
numid=27,iface=MIXER,name='RECMIXR Mixer MIC2_BST2 Capture Switch'
  ; type=BOOLEAN,access=rw------,values=1
  : values=on
numid=21,iface=MIXER,name='RECMIXL Mixer OUTMIXL Capture Switch'
  ; type=BOOLEAN,access=rw------,values=1
  : values=off
numid=28,iface=MIXER,name='RECMIXR Mixer OUTMIXR Capture Switch'
  ; type=BOOLEAN,access=rw------,values=1
  : values=off
# during:
numid=22,iface=MIXER,name='RECMIXL Mixer MIC1_BST1 Capture Switch'
  ; type=BOOLEAN,access=rw------,values=1
  : values=off
numid=27,iface=MIXER,name='RECMIXR Mixer MIC2_BST2 Capture Switch'
  ; type=BOOLEAN,access=rw------,values=1
  : values=off
numid=21,iface=MIXER,name='RECMIXL Mixer OUTMIXL Capture Switch'
  ; type=BOOLEAN,access=rw------,values=1
  : values=on
numid=28,iface=MIXER,name='RECMIXR Mixer OUTMIXR Capture Switch'
  ; type=BOOLEAN,access=rw------,values=1
  : values=on
# hear3:
tone_took=3.02 s (3 is right) breaks: speaker 0, microphone 0
channel 0: level_at_tone=0.00 level_beside=0.00 loudest_sample=0
channel 1: level_at_tone=0.00 level_beside=0.00 loudest_sample=0
tone_heard=no
# restored:
numid=22,iface=MIXER,name='RECMIXL Mixer MIC1_BST1 Capture Switch'
  ; type=BOOLEAN,access=rw------,values=1
  : values=on
numid=27,iface=MIXER,name='RECMIXR Mixer MIC2_BST2 Capture Switch'
  ; type=BOOLEAN,access=rw------,values=1
  : values=on
numid=21,iface=MIXER,name='RECMIXL Mixer OUTMIXL Capture Switch'
  ; type=BOOLEAN,access=rw------,values=1
  : values=off
numid=28,iface=MIXER,name='RECMIXR Mixer OUTMIXR Capture Switch'
  ; type=BOOLEAN,access=rw------,values=1
  : values=off
```

before and restored are byte-identical:

```
3fb54a49fbec55c082cab97548b93d7bf52515a2ceadb3c2c124fb78ba40b2b3  workshop/reports/xo4-k68-evidence/k68-recmix-before.txt
3fb54a49fbec55c082cab97548b93d7bf52515a2ceadb3c2c124fb78ba40b2b3  workshop/reports/xo4-k68-evidence/k68-recmix-restored.txt
```

Wrapper used for the step (hear.py and sound-look.py untouched):

```
#!/bin/sh
# K68 step 4 (A-421 sec.4): mic-off loopback test on the real XO-4.
# Save the four RECMIX values, MIC captures off, OUTMIX captures on,
# run hear.py once (unchanged), put the saved values back and show them.
cd /root || exit 1

getval() {
  amixer -c 0 cget "numid=$1" 2>&1 | sed -n 's/^[[:space:]]*:[[:space:]]*values=\(.*\)$/\1/p'
}

{ amixer -c 0 cget numid=22; amixer -c 0 cget numid=27; amixer -c 0 cget numid=21; amixer -c 0 cget numid=28; } > k68-recmix-before.txt 2>&1

V22=$(getval 22); V27=$(getval 27); V21=$(getval 21); V28=$(getval 28)
echo "saved: 22=$V22 27=$V27 21=$V21 28=$V28"
for v in "$V22" "$V27" "$V21" "$V28"; do
  [ -n "$v" ] || { echo "ERROR: empty value read; aborting WITHOUT any change"; exit 1; }
done

amixer -c 0 cset numid=22 off >/dev/null 2>&1
amixer -c 0 cset numid=27 off >/dev/null 2>&1
amixer -c 0 cset numid=21 on  >/dev/null 2>&1
amixer -c 0 cset numid=28 on  >/dev/null 2>&1

{ amixer -c 0 cget numid=22; amixer -c 0 cget numid=27; amixer -c 0 cget numid=21; amixer -c 0 cget numid=28; } > k68-recmix-during.txt 2>&1
echo "--- during (22/27 must read off, 21/28 on):"
grep values k68-recmix-during.txt

hear.py > k68-hear3.txt 2>&1
echo "hear3-exit=$?"

amixer -c 0 cset numid=22 "$V22" >/dev/null 2>&1
amixer -c 0 cset numid=27 "$V27" >/dev/null 2>&1
amixer -c 0 cset numid=21 "$V21" >/dev/null 2>&1
amixer -c 0 cset numid=28 "$V28" >/dev/null 2>&1

{ amixer -c 0 cget numid=22; amixer -c 0 cget numid=27; amixer -c 0 cget numid=21; amixer -c 0 cget numid=28; } > k68-recmix-restored.txt 2>&1
echo "--- restored (must equal before):"
grep values k68-recmix-restored.txt
echo "--- hear3 output:"
cat k68-hear3.txt
echo "cache_bypass=$(cat /sys/kernel/debug/regmap/0-001a/cache_bypass)"```

## 5. dmesg / taint / health

New lines during the run, from dmesg (the expected cache_bypass pair once per
round, A-421 §2; one ASoC error per hear.py run, the same line K66's runs left):

```
[ 6869.636029] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
[12634.852247] rt5631 0-001a: debugfs cache_bypass=Y forced
[12634.893622] rt5631 0-001a: debugfs cache_bypass=N forced
[12637.074428] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
[12706.940160] rt5631 0-001a: debugfs cache_bypass=Y forced
[12706.981752] rt5631 0-001a: debugfs cache_bypass=N forced
[12709.139638] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
[12806.747151] rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi
```

tainted after: 4672
(the baseline taint value was not captured this run — noted, not inferred.)
No new external abort: the 3246 s / 3309 s abort pair is from the K65 era and
was already in the ring buffer at the baseline capture (3309 s was its last line).
Health after: load 0.08, bootid unchanged, cache_bypass N, lock released.

## 6. Evidence checksums

```
47989a7a6c4c2957735d5a5b925483c57fa28c09c737f2a72cdf85651e6fad53  workshop/reports/xo4-k68-evidence/k68-hear1.txt
47989a7a6c4c2957735d5a5b925483c57fa28c09c737f2a72cdf85651e6fad53  workshop/reports/xo4-k68-evidence/k68-hear2.txt
47989a7a6c4c2957735d5a5b925483c57fa28c09c737f2a72cdf85651e6fad53  workshop/reports/xo4-k68-evidence/k68-hear3.txt
851ad9a0f80e91db821ac999da9841538b11bbbab678b5b3e4de91024c986720  workshop/reports/xo4-k68-evidence/k68-look1.txt
79b555979a6396828ac949adb29f680147a0886cd000b83559ec163b975f677d  workshop/reports/xo4-k68-evidence/k68-look2.txt
3fb54a49fbec55c082cab97548b93d7bf52515a2ceadb3c2c124fb78ba40b2b3  workshop/reports/xo4-k68-evidence/k68-recmix-before.txt
3dd15be73038aadce9f46fabfb32fff466fcc816fe25682c2f3f8ff55ab567ad  workshop/reports/xo4-k68-evidence/k68-recmix-controls.txt
36a3a961dac48f69cbfafb9d65ed1243c91e59e77b7abac11bf9abd00852029b  workshop/reports/xo4-k68-evidence/k68-recmix-during.txt
3fb54a49fbec55c082cab97548b93d7bf52515a2ceadb3c2c124fb78ba40b2b3  workshop/reports/xo4-k68-evidence/k68-recmix-restored.txt
103264492372280bae3157639a333ee1cdb9854f1ca29e311b7fd927fcee0ed0  workshop/reports/xo4-k68-evidence/k68-recmix.sh
3c64ca7bb2e503adf4983d51701661b2e5056d8643ff188987a94c9185b71a19  workshop/reports/xo4-k68-evidence/k68-session-facts.txt
```
