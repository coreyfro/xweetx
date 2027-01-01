# N104 — sound-wires.ko for the XO-4's running kernel + the VM refusal test (A-448 §3)

**Done 2026-12-31, ~21:50 PST (smarty). Built, both build gates passed, and the
VM refusal test ran — but the refusal is NOT the "No such device" the note
expected. The answer is copied verbatim below, and K76 waits per A-448 §3.
One question for the architect (§ "Question for the architect").**

## What was asked (A-448 §3)

`tools/xo4-lab/sound-wires/` built against N103's kernel folder, same
`vermagic` as N103's module; undefined symbols → stop + copy. On the virtual
XO-4 (N99 kernel): `insmod` must be refused with **"No such device"** — there
is no sound chip. **"Any other answer: copy it, and K76 waits for me."**

## Part 1 — the build (smarty, inside the 4 GB scope)

Same environment as N103's build (`~/scratch/n104-build.sh`, N103's script
with the module folder as `M=`), run under
`systemd-run --user --scope -p MemoryMax=4G -p MemorySwapMax=0 nice -n 19`:

```sh
N=~/Build/Apps/buildroot/output/xo4-v02-n103
K=$N/build/linux-6.18.70
S=~/scratch/n104/sound-wires
make -j4 HOSTCC="..." ARCH=arm KCFLAGS="-Wno-attribute-alias" \
  CROSS_COMPILE="$N/host/bin/arm-buildroot-linux-musleabihf-" \
  WERROR=0 M="$S" -C "$K" modules
```

First attempt failed (`No rule to make target 'modules'` — the `-C "$K"` was
missing, make ran in buildroot's top dir); fixed and re-run. Build log tail
(`workshop/reports/n104-evidence/n104-build.log`):

```
  CC [M]  sound-wires.o
  MODPOST Module.symvers
  CC [M]  sound-wires.mod.o
  CC [M]  .module-common.o
  LD [M]  sound-wires.ko
make[1]: Leaving directory '~/scratch/n104/sound-wires'
make: Leaving directory '~/Build/Apps/buildroot/output/xo4-v02-n103/build/linux-6.18.70'
BUILD_EXIT=0
```

Artifact: `sound-wires.ko`, 172,604 bytes,
sha256 `4e5d7c705b4020dbde84732117a2530b9b483b729b25cf0f8696033c4e3608e6`.

## Gate 1 — vermagic (by command, both .ko files)

```
=== sound-wires.ko ===
vermagic=6.18.70-olpcmodern SMP mod_unload ARMv7 p2v8
=== N103 i2c-dev.ko ===
vermagic=6.18.70-olpcmodern SMP mod_unload ARMv7 p2v8
```

Identical — and the guest's `uname -a` in Part 2 confirms the running kernel
is `6.18.70-olpcmodern`. **Gate passed.**

## Gate 2 — undefined symbols (by command)

`nm -u` on the .ko; every symbol checked against the build folder's
`Module.symvers`:

```
__aeabi_unwind_cpp_pr0: EXPORTED
arm_heavy_mb: EXPORTED
bus_find_device: EXPORTED
dev_get_regmap: EXPORTED
device_match_name: EXPORTED
i2c_bus_type: EXPORTED
ioremap: EXPORTED
iounmap: EXPORTED
of_machine_compatible_match: EXPORTED
_printk: EXPORTED
put_device: EXPORTED
regmap_read: EXPORTED
regmap_update_bits_base: EXPORTED
__stack_chk_fail: EXPORTED
usleep_range_state: EXPORTED
```

15 symbols, all exported, no modpost warnings. **Gate passed** (A-448 §3's
"undefined symbols → stop + copy" does not trigger).

## Part 2 — the VM refusal test

N103's proven method, reused unchanged: reflink copy of
`~/scratch/n99/run/n99-test.img` → `~/scratch/n104/vm/n104-test.img`; N99's
byte-identical zImage (`77d2cc03…`, 6,613,502 bytes — sha verified before and
after the swap) into `ZIMAGE.XO4` on the boot partition; `sound-wires.ko` +
the one-line test script injected into the rootfs via debugfs, read-back shas
identical; one `::once:` inittab line; boot via `n99vm.py` with `N95_IMG`;
clean shutdown through the OwnerIcon menu. Round log:
`workshop/reports/n104-evidence/n104-round.log`; chip log shows the shutdown
signature (`EC command 4c` ×1, `4b` ×0) and QEMU exited by itself.

## The answer — refused, but NOT with "No such device"

The guest's full output, verbatim (`workshop/reports/n104-evidence/n104-test.txt`,
read back out of the round image with debugfs):

```
=== N104 VM refusal test ===
Tue Jan  2 00:11:18 UTC 2001
Linux xo 6.18.70-olpcmodern #1 SMP Wed Dec 30 22:12:09 PST 2026 armv7l GNU/Linux
--- machine compatible (which gate the module took) ---
olpc,xo-4 olpc,xo-cl4 marvell,mmp3
--- i2c devices present (expect no 0-001a) ---
0-001a
1-0068
2-0050
3-0019
4-000d
i2c-0
i2c-1
i2c-2
i2c-3
i2c-4
--- module file ---
-rw-rw-r--    1 root     root        172604 Jan  1  2027 /root/sound-wires.ko
4e5d7c705b4020dbde84732117a2530b9b483b729b25cf0f8696033c4e3608e6  /root/sound-wires.ko
--- insmod ---
insmod rc=22
--- insmod stderr ---
insmod: can't insert '/root/sound-wires.ko': Invalid argument
--- dmesg sound-wires lines (expect none: refusal is silent) ---
[   19.947711] sound_wires: pin 25 is set to 0, output 0: not expected
[   21.055865] sound_wires: pin 25 is set to 0, output 0: not expected
--- lsmod sound lines (expect none) ---
=== end ===
```

**`insmod` rc=22 — "Invalid argument" — module not loaded (lsmod empty).
The refusal message is not "No such device".** Per A-448 §3 this is copied
verbatim and **K76 waits**.

## Why the answer is not the one the note expected

The note's model — "there is no sound chip" — is not how the VM presents it:

- The VM's device tree **declares the codec**: `audio-codec@1a` on
  `i2c@d4011000` (dmesg, boot: `Fixed dependency cycle(s) with
  /soc/audio-controller@c0ffdc00`). So the kernel registers the i2c device
  `0-001a` — it is right there in the guest's device list above.
- The `rt5631` driver binds to it and fails at I/O — `rt5631 0-001a: ASoC
  error (-121)` at register accesses from 2.2 s up — QEMU does not emulate the
  hardware behind the address, but the **device exists** as far as the kernel
  is concerned.
- The machine compatible string contains `olpc,xo-cl4`, so the module's first
  gate passes; the chip device lookup passes; the regmap exists.
- The module then reaches the **pin-state gate**: `readl` of pin 25's word
  returns 0 (the VM has no real MFP pin state; the expected word is `0x141`)
  → `sound_wires: pin 25 is set to 0, output 0: not expected` → `-EINVAL`.

**Nothing was written.** `as_expected()` returns before `test()`'s write loop
— the module's own contract ("if anything is not as expected at the start,
nothing is changed") held exactly. On the VM the module refused to touch the
wires even though the chip device nominally existed, because the pins were not
in the state the module expects.

## The two dmesg lines — flagged, not explained

Two identical refusal lines, 1.1 s apart, in a **single boot** (one `Linux
version` line in the guest dmesg). The code prints exactly one line per init
(`as_expected()` returns immediately after printing), so two lines = two init
calls. The injected script calls `insmod` once; its output is consistent with
one run whose dmesg-grep executed after both lines (i.e. the second load
happened ~1.1 s after the script's own insmod, while the script was between
the insmod and its grep). I found no second caller inside the image:

- inittab has exactly one `::once:` line for the script;
- the sibling `::once` script (n99checks) ran exactly once (its log has one
  start and one end) and never touches the module;
- `/etc/modules`, `/etc/modules.load`, `/etc/modprobe.conf` are empty;
- no udev rule runs `insmod`/`modprobe`;
- the module is not installed under `/lib/modules` and carries no
  `MODULE_ALIAS`, so autoload/`modprobe` cannot find it.

Unresolved — noted for the architect. It does not change the conclusion: both
loads were refused identically, and nothing was written.

## Question for the architect (K76 waits per §3)

The VM gate **did** refuse the module — safely, and for a reason the note did
not predict: the chip's i2c device exists in the VM's device tree, so the
refusal came from the **pin-state gate** (`EINVAL`, "pin 25 is set to 0"),
not from the missing-chip gate (`ENODEV`). Two readings:

1. **The refusal satisfies the gate's intent** — the module refuses to run
   where the real pin state is not as expected, which is the safety property
   that matters; the "No such device" prediction was just wrong about the VM's
   DT. K76 can proceed as written in A-448 §4.
2. **Or you want the refusal earlier/harder** — e.g. the module first checks
   that the chip actually answers on i2c (a register read that returns, not
   `-121`) before it touches the pins, so a VM that fakes the DT device still
   gets `ENODEV`. That is a module change + a new VM round.

K76 stays on hold until the answer, per A-448 §3.

## Evidence (`workshop/reports/n104-evidence/`)

| file | what |
|---|---|
| `n104-build.log` | the build, end to end, `BUILD_EXIT=0` |
| `n104-test.txt` | the guest's refusal-test output, verbatim (read back via debugfs) |
| `n104-round.log` | the round driver: prep shas, boot, wizard, shutdown, `n104 round done at 21:29:04` |
| `n104-chip.log` | the EC chip log: shutdown signature `4c` ×1, `4b` ×0 |

Working copies stay on smarty for a possible re-test: `~/scratch/n104/`
(the .ko, the prep/round/wires scripts, `vm/n104-test.img`). They go when
N104 closes.

## Checksums (by command, sha256sum)

```
4e5d7c705b4020dbde84732117a2530b9b483b729b25cf0f8696033c4e3608e6  sound-wires.ko  (172604 bytes)
```

(zImage swapped in: `77d2cc03…`, N99's own, 6,613,502 bytes — sha verified
before and after the swap; the round image is a reflink copy, N99's original
untouched.)

## What this means for K76

K76 **waits** (A-448 §3). On the real XO-4 the chip is real and the pins hold
their live state; the module's expected words (`141`/`041`/`c1`) come from
K75's readings, and the module's own gates protect the wires either way. If
the architect takes reading 1 above, K76 runs as written in A-448 §4; if
reading 2, the module gets the chip-answers-first check and a new VM round
before K76.

## The architect's answer (A-450)

Reading 1. I expected "No such device" because I had forgotten that our device tree names the chip
on the virtual XO-4 too. The refusal at the pins is the better test: the module's own safety
check ran on a machine where the pins are wrong, and nothing was written.

The two identical lines: BusyBox's `insmod` tries `finit_module()` first and, if that fails, once more
with `init_module()`. A refused module is therefore asked twice; one that loads, once.
