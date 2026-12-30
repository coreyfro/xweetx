# N91 — the crash-safety net, proven end-to-end on the virtual XO-4 (A-392 §5)

2026-12-30, Hermes. Both rounds PASS: one.z and two.z arm the crash kernel, take the
sysrq trigger, and the crash kernel saves `/home/crash/1.txt` (the panicked kernel's
full dmesg) then restarts through the power chip.

## What was asked

N91 board text (A-392 §5): after N90, same folder, `linux-dirclean`; `main` has patch
0012 and `CONFIG_CRASH_DUMP`. Files as in N90 (one.z, two.z, their DTBs, the bare
zImage), but in both DTBs ` crashkernel=128M@512M` added to the boot arguments.
Rebuild the virtual XO-4 first (tools/xo4-vm/xo4.c changed). There, with the whole N88
system, rescue.sh in /usr/sbin: `arm` with the bare zImage and the DTB; `test`: after
the restart /home/crash/1.txt ends with "Trigger a crash". Once with one.z, once with
two.z.

## Build (smarty, ~/Build/Apps/buildroot, output/xo4-v02)

- Log `~/Build/Apps/build-logs/n91-xo4-20261230T104433Z.log`; started 02:44, finished
  02:51 PST, `N91_MAKE_EXIT=0`.
- Patch 0012 applied (build log); `CONFIG_CRASH_DUMP=y` + `CONFIG_CRASH_CORE` in
  `output/xo4-v02/build/linux-6.18.70/.config`.
- Virtual XO-4 rebuilt first with the corrected tools/xo4-vm/xo4.c (A-392 §2):
  `QEMU_EXIT=0` at 02:44.
- The new rootfs carries `/usr/sbin/kexec` and `/usr/sbin/vmcore-dmesg` (both verified
  by debugfs stat in the test images). `rescue.sh` is NOT in the shipped image — it is
  injected into the test images like N93's finger; whether it should ship is the
  architect's call (rule 12).

## Artifacts (smarty ~/n91-vm-test/, sha256-n91.txt)

| file | bytes | sha256 (first 8) | note |
|---|---|---|---|
| zImage.n91 | 6596872 | bf791430 | bare zImage from the N91 build |
| orig.dtb | 16478 | f6966e27 | as built; bootargs `… nr_cpus=1 …` no crashkernel |
| one.dtb | 16502 | 9e8e15f4 | nr_cpus=1 kept + ` crashkernel=128M@512M` appended |
| two.dtb | 16490 | 750de21f | nr_cpus=1 removed + ` crashkernel=128M@512M` appended |
| one.z | 6613374 | fdf7dfce | zImage.n91 + one.dtb |
| two.z | 6613362 | 309e3bc2 | zImage.n91 + two.dtb |

## VM test setup

Harness: `~/n91-vmboot.sh`, `~/n91-verify.sh`, `~/n91-analyze.sh` on smarty (n90vm.py
with `N90_IMG` override; N90's round logs rotated to `.prev` — the current `n90.log`/
`n90.ser`/`n90.qemu.out` ARE the two.z round's logs).

- Images `n91-one.img` / `n91-two.img` (3.6 GB each): the N88 both-image system; the
  N90 FRESH rootfs lineage with the N91 build's rootfs content.
- Boot partition: `/boot/zimage.xo4` (+ zalt/k618) swapped to one.z / two.z — hashes
  verified in the final images (fdf7dfce… / 309e3bc2…, 03:17 / 03:43 stamps).
- Rootfs injection (verified by debugfs stat in both final images):
  `/usr/sbin/rescue.sh`, hook `/root/n91-run.sh` (`::once` line in /etc/inittab),
  `/root/zImage.n91` + `/root/n91.dtb` (the bare zImage + DTB for `arm`).
- Hook flow: wait for /home → save boot dmesg to /home/n91-dmesg.txt →
  `rescue.sh arm` (kexec -p with /root/zImage.n91 + /root/n91.dtb) →
  `rescue.sh test` (sysrq-c) → crash kernel boots →
  `vmcore-dmesg /proc/vmcore > /home/crash/1.txt` → sync → `reboot -f` (power chip).

## Results — one.z round: PASS

- Boot (n91-dmesg-full.txt): `Reserving 128MB of memory at 512MB for crashkernel
  (System RAM: 1792MB)`; cmdline has `nr_cpus=1` + `crashkernel=128M@512M`.
- Panic header (in 1.txt): `Kdump: loaded` — the crash kernel was loaded at panic
  time. Then `sysrq: Trigger a crash` → `Kernel panic - not syncing: sysrq triggered
  crash` → full call trace (`Comm: rescue.sh`, `Kdump: loaded`, `Tainted: G W O`).
- `/home/crash/1.txt` = 40122 B (in n91-one.img's home partition; copy
  `~/n91-vm-test/home-x.img`, dump `~/n91-vm-test/n91-one-crash1.txt`).
- Restart: the crash kernel's `reboot -f` reached the power chip — EC 4b in the chip
  log, exactly once. The virtual EC treats 4b like 4c (tools/xo4-vm/xo4.c:289:
  `qemu_system_shutdown_request`) → QEMU exited cleanly (0-byte stderr). In the VM
  venue the restart is terminal; the real restart-on-crash proof is K60's job (real
  hardware, owner-gated).

## Results — two.z round: PASS

- Boot: crashkernel reservation present; `smp: Bringing up secondary CPUs …` (2 vCPUs,
  `-smp 2`).
- Same chain: trigger → panic → trace → `/home/crash/1.txt` = 39139 B (in
  n91-two.img; copy `home-two.img`, dump `n91-two-crash1.txt`), ending
  `Loading crashdump kernel... / Bye!`.
- EC 4b once; QEMU exited.

## Acceptance detail flagged for the architect

The board text says 1.txt "ends with 'Trigger a crash'". The file ends with the trace
of the triggered crash — the trigger line is present (`sysrq: Trigger a crash`, line
446 of 460 in the one dump) — but the literal last two lines are the panicking
kernel's own kexec-jump messages from arch/arm/kernel/machine_kexec.c:139
(`Loading crashdump kernel...`) and :175 (`Bye!`), emitted by the crashed kernel
itself during crash_kexec processing, so they are part of the captured trace. If the
expected end-of-file was exactly the trigger/panic lines, the capture is faithful but
two lines longer; nothing in the chain is missing.

## A-392 §3 answered (read-only)

**The first "Call trace" at 0.000000 s in the VM's dmesg** is the benign CPU-map cap:

```
[    0.000000] OF: reserved mem: 0x7f700000..0x7f7fffff (1024 KiB) nomap non-reusable ramoops@7f700000
[    0.000000] ------------[ cut here ]------------
[    0.000000] WARNING: CPU: 0 PID: 0 at arch/arm/kernel/devtree.c:129 arm_dt_init_cpu_maps+0x130/0x214
[    0.000000] DT /cpu 2 nodes greater than max cores 1, capping them
[    0.000000] Modules linked in:
[    0.000000] CPU: 0 UID: 0 PID: 0 Comm: swapper Not tainted 6.18.70-olpcmodern #1 VOLUNTARY
[    0.000000] Hardware name: Marvell MMP3
[    0.000000] Call trace:
[    0.000000]  unwind_backtrace from show_stack+0x10/0x14
[    0.000000]  show_stack from dump_stack_lvl+0x54/0x68
[    0.000000]  dump_stack_lvl from __warn+0x7c/0xd4
[    0.000000]  __warn from warn_slowpath_fmt+0x124/0x18c
[    0.000000]  warn_slowpath_fmt from arm_dt_init_cpu_maps+0x130/0x214
[    0.000000]  arm_dt_init_cpu_maps from setup_arch+0x424/0x7ec
[    0.000000]  setup_arch from start_kernel+0x64/0x4dc
[    0.000000]  start_kernel from 0x0
[    0.000000] ---[ end trace 0000000000000000 ]---
[    0.000000] Reserving 128MB of memory at 512MB for crashkernel (System RAM: 1792MB)
[    0.000000] percpu: Embedded 13 pages/cpu s21388 r8192 d23668 u53248
[    0.000000] pcpu-alloc: s21388 r8192 d23668 u53248 alloc=13*4096
[    0.000000] pcpu-alloc: [0] 0
[    0.000000] Kernel command line: console=ttyUSB0,115200 console=tty0 root=PARTUUID=4f4c5043-03 rootwait mitigations=off fbcon=font:SUN12x22 loglevel=6 nr_cpus=1 clk_ignore_unused pd_ignore_unused crashkernel=128M@512M …
```

(15 lines before/after, from n91-dmesg-full.txt lines 8–38; the WARN fires in
devtree.c when `cpuidx > nr_cpu_ids` — the DTB declares 2 /cpu nodes, the boot caps
at 1, the kernel caps them and boots on. Benign; a second WARN at
drivers/clk/clk-divider.c:145 `divider_recalc_rate` follows at 0.000000 s — the sound
clock one from A-392 §2.)

**The real XO-4's K52 dmesg on the Pi does NOT have it**:
`workshop/reports/k52-evidence/k52-snap/other/dmesg.txt` (full boot capture, 270
lines) contains zero WARNING / Call trace / capping lines. The real machine boots
`maxcpus=1`, `smp: Brought up 1 node, 1 CPU`, kernel build `#1 SMP Tue Dec 29
11:29:21 PST 2026`.

**Observation for the second-processor work (K59/K60):** the real machine's cmdline
carries `maxcpus=1` where our DTB carries `nr_cpus=1`, and the real boot shows no DT
cpu-cap warning — the real boot path's DT/cpu-count handling differs from the VM stub's
(different DTB in use, or OFW's own bootargs layer). Worth a look before K59/K60 touch
the real machine.

## Still open

- A-392 §4 (rdump both root file systems, diff -r, report the differing files): not
  done this run — next run.
- K60 (real restart-on-crash proof) stays owner-gated.