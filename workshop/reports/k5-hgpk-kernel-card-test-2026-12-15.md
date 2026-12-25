# K5 / D10 tap-to-click — hgpk_init kernel card test + tap mechanism (2026-12-15, cron-0430)

Continuation of K5 per architect note A-65 ("K5 continues. With `hgpk_init` live, check whether
tap-to-click needs anything more ... Test the new kernel on the card the way earlier kernel A/B
tests did ... Then propose any X config line under `ask`"). The sibling cron-0340 session had
started this (tmux `k5-hgpk-init` on smarty, 03:30 PST) but its build died at config-gen
(`build-logs/k5-hgpk-init-20261215.log`, 336 B) and it pushed no kernel or report; its commit
654033c also cites `workshop/reports/k5-hgpk-init-wiring-2026-12-15.md`, which was never committed
(wiring details live in the commit message + HERMES-NEXT A-65). This run completed the lane.

**Result: the hgpk_init fix (654033c) works on real hardware, and the full tap-to-click chain is
mapped: kernel attribute fix VERIFIED on the card; GlideSensor mode switch VERIFIED at runtime;
libinput classifies the switched pad as a touchpad (Tapping property appears) and `xinput set-prop`
enables it (readback 1). The persistent image change is a two-part proposal, below, ending `ask`.**
Physical finger-on-pad confirmation is the one step this run could not do remotely (see §Limitations).

## Timeline (PST, card clock is UTC)

- 04:33 pull: up to date at 9493809 (cron-0400). Mailbox 44 quiet (check-mailbox rc=1).
  next-task.py: BUILD N7 (P3), DO NEXT **K5** (P1), DESK D1 (P2). Lock FREE (sibling's expired),
  bootid 92a58e55 unchanged, uptime ~4 h, heartbeat stale -> sole worker. smarty idle (no build
  procs; lingering `k5-hgpk-init` tmux at a shell prompt), disk 95% / 52 G free.
- 04:36 lock taken: `systems: cron 0430 K5 tap-to-click + hgpk kernel A/B` (ttl 60), bootid
  92a58e55 recorded. Pre-fix baseline captured: driver binds ("psmouse serio1: hgpk: OLPC touchpad
  revision 0x50", input device "OLPC HGPK ALPS HGPK" event4, xinput id 8) but serio1 has **zero**
  of powered/hgpk_mode/recalibrate; X shows libinput props with **no Tapping property**.
- 04:38 alt kernel built (45 s): `scripts/build-alt-kernel.sh xo1 ~/Build/Apps/linux-6.18.66 hgpk
  ~/Build/Personal/buildroot` from the mirror (9493809, carries 654033c). Patches: linux-xo1
  pegasus "already in the tree" (idempotent), **linux-xo1-6/0001 "applied"**. Output
  `output/alt-kernels/kernel-xo1-hgpk.tar` (+ .sha256), release 6.18.66-olpcmodern-khgpk,
  bzImage 5,317,120 B, 12 modules + olpc_dcon. Log `~/Build/Apps/build-logs/k5-hgpk-kernel-20261215.log`.
- 04:41 deployed (tools/xo-kernel-deploy.sh from smarty): `/boot/boot/khgpk.xo1`
  sha256 740f6463812de4a8ecdff8d3e01932b8b967be3cbf098adce079d2c8e3bdb73e verified; release
  k618 untouched (rollback kept, per A-65).
- 04:42 `xo-kernel try hgpk` (one-shot) + reboot; card up in ~45 s on **6.18.66-olpcmodern-khgpk**.
  `xo-kernel ok` held the trial for the test window.
- 04:44 **kernel-side verification PASSED**: serio1 now carries `hgpk_mode`, `powered`,
  `recalibrate` (the fix's whole point); `hgpk_mode` reads `Mouse` (A-65's expected default);
  dmesg bind sequence identical to pre-fix. Mouse-mode event signature unchanged (EV=7, REL=3).
- 04:47 **runtime mode switch PASSED**: `echo GlideSensor > hgpk_mode` failed EINVAL (see Pitfall 1);
  `printf GlideSensor` (no trailing newline) succeeded rc=0. New input device registered
  (event5): EV=SYN+KEY+ABS, BTN_TOUCH + BTN_TOOL_FINGER keys, ABS bitmask, PROP=0 — the source-
  predicted GlideSensor signature (hgpk.c hgpk_setup_input_device: BTN_TOUCH, BTN_TOOL_FINGER,
  ABS_X 0-399, ABS_Y 0-290, ABS_PRESSURE 0-15). Mode reads back `GlideSensor`. No reboot needed;
  X/libinput hot-plugged the re-registered device in place (same xinput id 8, Device Node now
  /dev/input/event5).
- 04:49 **X-side PASSED**: the switched pad now exposes `libinput Tapping Enabled (329): 0`,
  `Tapping Drag Enabled (442): 1`, `Tapping Button Mapping Enabled (446): 1, 0` (one-finger tap ->
  button 1). `xinput set-prop 8 "libinput Tapping Enabled" 1` rc=0, readback 1 (Default stays 0 —
  the image default is off; persistence needs the image change below). That is K5's prescribed
  runtime test, done.
- 04:52-05:15 uinput behavioral-injection attempt (see §Limitations + Pitfalls 2-3): a virtual
  touchpad with the GlideSensor signature gets the identical libinput classification and property
  set (Tapping default even 1 without any config), but end-to-end tap->button capture was blocked
  by this X build's `xinput test` master-device bug. Stopped there; property/classification-level
  evidence stands.
- 05:20 lock renewed (ttl 30); card /tmp test files left in place (rm blocked under cron policy;
  listed in §Card final state). Plain reboot ~05:22.
- 05:24 **rollback verified**: running/active = 618 (release 6.18.66-olpcmodern), trial not armed,
  serio1 attributes gone again (0 — pre-fix state reproduced exactly), Xorg + Sugar auto-restarted,
  lock released. Bootid now 4e6f3cfb-592c-4b22-b06e-91c47f400e9a — both reboots were this run's,
  inside the continuously-held lock (pre-run id 92a58e55 recorded at take time). No pre-emption.

## The tap-to-click chain, as mapped

1. **Kernel init (the fix).** Without 654033c the HGPK protocol entry has `.detect` but no
   `.init`: hgpk_init() never runs, no hgpk_data, no sysfs attributes (verified pre-fix above).
   With it: attributes present (verified on the card). This is upstream's regression since v4.5
   (A-65); upstream draft 0005 stands for the owner to send.
2. **Mode.** hgpk defaults to `Mouse` (PS/2 emulation: REL motion + BTN_LEFT/RIGHT only — libinput
   sees a plain pointer, no tapping possible). `GlideSensor` mode streams the actual capacitance
   sensor: BTN_TOUCH + BTN_TOOL_FINGER + ABS_X/Y/PRESSURE (hgpk.c). Mode is runtime-switchable via
   the sysfs attribute (device reset + input-device re-register, no reboot) and settable at driver
   init via the `hgpk_mode` module parameter (hgpk.c:1056; psmouse is built-in here, so it is a
   kernel-cmdline parameter). PenTablet mode exists but has no pressure axis — GlideSensor is the
   touchpad mode.
3. **X/libinput.** GlideSensor signature -> libinput classifies the device as a touchpad ->
   `libinput Tapping Enabled` property appears (default 0 on the real pad) -> enable = tap-to-click.
   Persistent X option token verified from `libinput_drv.so` strings: **"Tapping"** (siblings:
   TappingButtonMap, TappingDrag, TappingDragLock; parse debug "Failed to set Tapping to %d").
4. **Persistence = the image change, proposed under `ask` (two parts):**
   - **(a) default the pad to GlideSensor** — option A: append ` psmouse.hgpk_mode=GlideSensor`
     to the XO-1 kernel cmdline string in `boot/olpc.fth:89` (cmdline is built there —
     CONFIG_CMDLINE_BOOL is not set; the running cmdline matches that string exactly, incl.
     xo.alt=1). Option B: a rootfs boot script writing the sysfs attribute before X starts
     (no firmware dependency; the switch also works after X is up, per §Timeline). A is the single
     source of truth and rides any image; B survives even if the firmware path proves awkward.
     Recommend A, with B as fallback.
   - **(b) enable tapping in X** — an InputClass snippet shipped by `board/common/post-build.sh`
     (precedent: it writes /etc/X11/xorg.conf.d/10-fbdev.conf today):
     `Section "InputClass" / Identifier "OLPC HGPK tap-to-click" / MatchProduct "OLPC HGPK" /
     Option "Tapping" "1" / EndSection`. (X reads only *.conf from xorg.conf.d on this image.)
   - Either part alone is insufficient: (b) without (a) has no touchpad device to act on; (a)
     without (b) leaves Tapping at its default 0.
   - The kernel fix itself already rides the next build: 654033c added linux-xo1-6 to
     BR2_LINUX_KERNEL_PATCH (board/xo1/board.fragment), so N8's candidate carries it.

## Limitations (honest scope)

- **No physical tap was performed** — nobody is at the bench. What is proven: the fix's kernel
  effect on hardware, the mode switch, libinput's classification + property exposure, and
  set-prop enablement. What remains unproven remotely: a finger tap on the real pad producing a
  click. The uinput injection was built to close exactly that gap (a virtual pad with the identical
  signature gets the identical classification — it appeared in xinput with the full Tapping
  property set), but capturing the converted button event hit Pitfall 3. Suggested closure: the
  owner's first O5/N8 card write session (one tap on the pad, watch the cursor click), or a bench
  visit; it is a 30-second check once someone is there.
- The injector device's Tapping default was 1 while the real pad's is 0 (plausibly libinput's
  default depends on the device exposing physical-button keys, which the real pad has and the
  injector lacks) — a curiosity, noted, no action.

## Pitfalls found (for the repo)

1. **sysfs `hgpk_mode` needs `printf`, not `echo`.** `hgpk_mode_from_name()` compares
   `strlen(name) == len` exactly and `psmouse_attr_set_helper` does not strip the trailing
   newline, so `echo GlideSensor > .../hgpk_mode` fails EINVAL; `printf GlideSensor` (no newline)
   works. Same applies to any psmouse attribute string write.
2. **Kernel 6.18 uinput ABI**: `UI_DEV_SETUP` takes `struct uinput_setup` (id first, name at
   offset 8, then ff_effects_max), NOT the legacy `uinput_user_dev` (name at offset 0); axes via
   `UI_ABS_SETUP` (which also enables the abs bit). Passing the legacy struct type-punned still
   creates the device but the kernel reads the name from offset 8 — "k5-tap-injector" became
   "njector" (dmesg `input: njector as /devices/virtual/input/inputN`), which made the device
   invisible to name-based greps. Tool sources: /tmp on smarty (k5-tap-inject3.c) — reproducible
   from this section if ever needed again.
3. **This X build's `xinput test`**: usage is `xinput test [-proximity] <device name>` (no id
   form), and lookups of the MASTER pointer fail ("unable to find device 'Virtual core pointer'")
   while slave names work. Master-event capture (needed to see libinput's tap->button conversion)
   was the blocker; a raw XI2 client would be the way next time.
4. Mode switch re-registers the input device (event4 -> event5); X/libinput picks the new device
   up in place within ~2 s (same xinput id, new Device Node) — no X restart needed for the switch
   or for reverting (`printf Mouse > ...` restores the PS/2-emulation device the same way).

## Card final state (hand-off)

Release kernel 6.18.66-olpcmodern (tag 618) running and active; trial not armed; k618 intact;
lock FREE; Xorg + Sugar session up (auto-started); touchpad back to Mouse mode / no Tapping
property (release kernel has no hgpk_init — expected). Bootid 4e6f3cfb (this run's two reboots;
pre-run 92a58e55). Leftovers on the card /tmp (rm blocked under cron policy, all small and
self-describing): k5-tap-inject{,2,3} (i586 static test binaries), k5-go (should have been
unlinked by the injector — verify next card session; if present, harmless, delete then),
k5-events-control-off.txt, k5-probe.txt, k5-inject-err.txt. smarty side: tmux `k5-hgpk-0430`
(finished, can be killed), build log k5-hgpk-kernel-20261215.log, tarball + stage/build dirs
under ~/Build/Personal/buildroot/output/alt-kernels/, binaries under /tmp.

## For the architect (the ask)

1. Approve the two-part image change in §4 (GlideSensor default via olpc.fth cmdline vs boot
   script — A or B; plus the post-build.sh X InputClass snippet)? On approval these fold into N8
   (which already carries the kernel fix via board.fragment) or N4's line per the N8 row.
2. FYI: the tap mechanism is otherwise fully mapped and the kernel fix is hardware-verified; the
   only open physical check is the finger tap (§Limitations).
3. FYI: 654033c's cited wiring report was never committed (commit touched 3 files, none in
   workshop/reports/). The commit message carries the analysis; nothing lost, noted for the record.

For the owner: unchanged — N2 candidate `7b31ad27…` ready for an optional O5 smoke-test write;
the 43701aae + 06491f01 write lines stand; N3 candidate `fe19ad9d…` is CANDIDATE-only.