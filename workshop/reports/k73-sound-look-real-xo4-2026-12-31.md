# K73 — do the five wires really never move? The control pins say: the register cannot show them (A-444 §3)

**Date:** 2026-12-31, ~16:52–16:57 PST. **Task:** K73 (A-444 §3). **Machine:** the real
bench XO-4, 192.168.3.53, N99 clean kernel (booted ~15:05 with K69, bootid
`297bb9c4-2dab-4859-96b2-6d0b53325130`), no restart, nothing changed on the stick.

## 1. The answer

**The second one of A-444 §3: all of them read 0 %.** Every pin the register claims as
belonging to a part of the chip — the five sound pins and all the control pins,
including the Wi-Fi's 37 to 42 — read `high 0 %, changes 0 %` while the tone played.
The level register cannot show these pins. **The wires are still unknown**; the
sound pins are not proven dead, and the register is not proven able to show them.
No kernel, no other try (A-444 §3): the architect chooses the next step.

## 2. The numbers (whole output in `k73-look.txt`, by command)

The five sound pins, jobs as the original, levels all zero:

```
pin 24 clock for the sound chip  job reg 00000145  original 00000145
pin 25 bit clock                 job reg 00000141  original 00000141
pin 26 frame                     job reg 00000041  original 00000041
pin 27 to the sound chip         job reg 00000141  original 00000141
pin 28 from the sound chip       job reg 000000c1  original 000000c1
# the wires: each  high   0 %, changes   0 %
```

The control pins the new script prints beside them — **all `high 0 %, changes 0 %`**:

```
pin 29 job 1   pin 30 job 1
pin 37 job 1   pin 38 job 1   pin 39 job 1   pin 40 job 1   pin 41 job 1   pin 42 job 1   (the Wi-Fi's, per A-444)
pin 43 job 3   pin 44 job 3   pin 45 job 3   pin 47 job 3   pin 48 job 3
pin 53 job 2   pin 54 job 2
```

**Pins 51 and 52 (the serial cable) do not appear at all:** the script prints a pin
only when its job register is non-zero, so the register gives them job 0 — it does not
claim them for any part. (The null modem is on this machine since A-373; nothing was
typed on the cable during the window.)

Also from the same look, unchanged from K69: power `d428290c = 00000700` = original;
the sound chip's registers 50 of 50 equal Linux's notes (no `<-- different` lines);
engine plays from inside the sound memory, loudest sample 11000.

## 3. What the numbers do and do not prove

- The Wi-Fi machine is up and on the home network (dmesg: mwifiex associated at
  uptime 5222 s; the K72 series runs over it), and its pins 37 to 42 read 0 % like
  everything else. If the level register could show a part's pins, one would expect
  some sign there at least at some point. **But** the look samples a short window
  (~3 s, the tone's length) and the Wi-Fi may well have been idle inside it, so this
  is suggestive, not decisive. It is recorded here as an observation, not a conclusion.
- `streams still running after looking at the wires: yes` — the scan ran while the
  play/record streams were alive, so these readings are from the active window (K68's
  two rounds printed the "NO, the values may be wrong" line for the same check).
- hear.py, same as K63–K69: `tone_took=3.02 s`, both channels exact zeros,
  `breaks: speaker 0, microphone 2`, `tone_heard=no` (`k73-hear.txt`).

## 4. One prerequisite the look needed (recorded, per A-412)

After the 15:05 reboot `/sys/kernel/debug` was not mounted, and the first attempt
stopped at the script's own check with no measurement (`k73-look-failed-nomount.txt`,
one line: "no /sys/kernel/debug/regmap/0-001a/: mount -t debugfs none
/sys/kernel/debug"). Its hear.py did run once (the ASoC line at dmesg 6462 s); its
output file was then replaced by the real run's. I mounted debugfs as the script's
message directs — a reversible kernel-debug mount, no stick, no firmware, no
storage touched — and left it mounted (it was mounted when K69 ran; the image's boot
did not mount it this time). The real run then went clean: `cache_bypass=Y forced`
and `=N forced` in dmesg, the script's own pair (6508 s).

## 5. Gate, lock, sums (all by command)

- Identity gate, same command as the work: armv7l, `6.18.70-olpcmodern`,
  `PARTUUID=4f4c5043-03` → GATE-OK; greeting `Dropbear v2026.91`; nobody logged in
  (`who` empty); lock free before.
- Lock: `xo-lock take systems "cron 1655 K73" --ttl 30` … released after:
  `xo-lock: released (was systems)`.
- `tools/xo4-lab/sound-look.py` (main, commit `9c2759ec`, the A-444 version with the
  control pins) → `/root/sound-look.py` by pipe; the card's old K68 copy
  (`44d0fa5d…`) replaced, as A-444 §3 asks:

| end | sha256 | bytes |
|---|---|---|
| agent (repo) | `cb668a27a2269493dfc90c717ea32c451bb20cf9c8f8352d1e0abd06e784adf8` | 7965 |
| XO-4 `/root/` | `cb668a27a2269493dfc90c717ea32c451bb20cf9c8f8352d1e0abd06e784adf8` | 7965 |

- `/usr/bin/hear.py` on the card: `e60cf1e913f1d2706472777535ffce7192eac3338de6216fcbbab30934648796`
  — unchanged from K63 onward.
- Outputs, sums equal at both ends (`k73-remote-sums-and-dmesg.txt` has the card side):
  - `k73-hear.txt` `a23ec8af2a972581a7077eeb6ca144d540ffd9de7aec38bd323fcd3f8cdd4309`
  - `k73-look.txt` `5d88fe1cb054cf4dfbe2ce5086f926c12ccc7a4298995001e8148954a2df13ed`
- Machine healthy after: SSH fine, load 0.29, uptime 1:49, same bootid. Nothing
  changed except `/root/sound-look.py` (the new copy A-444 §3 asks for), the three
  `/root/k73-*.txt` outputs, and the debugfs mount.

## 6. What comes next

Nothing from me on this question (A-444 §3: "No kernel, no other try; I choose the
next step"). The numbers above are the whole of it.