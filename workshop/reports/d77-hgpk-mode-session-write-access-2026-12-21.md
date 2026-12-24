# D77 — session-user write access to the touchpad's hgpk_mode switch

**Status: DONE (staged), 2026-12-21 ~11:50 PST, cron-1130 run.**
Row: TASKS D77 (P2 DESK, 30 min budget) ← A-166 §6 ← K26 F3 (+ F5).
Deliverable: `patches/ask/d77-hgpk-mode-session-write-access.patch` —
**staged only**, NOT applied to the frozen v0.1 tree (the row says
post-v0.1 stage under `patches/ask/`; rule 12).

## 1. The problem (K26 F3, evidence as found)

From `workshop/reports/k26-capture-93-2026-12-20.md` §6 F3: jarabe runs uid 1000
(olpc); `/sys/devices/platform/i8042/serio1/hgpk_mode` is `root:root 644`
on BOTH cards (pre-existing, not 7.3-specific); every boot's shell.log
carries `ERROR root: Error opening ... Permission denied`. Sugar cannot
switch the touchpad mode. Round-2 capture confirms the shape live:
`-rw-r--r-- 1 root root ... hgpk_mode`.

Why a boot-only fix is not enough — K26 F5: input-device churn (event0/3/4
removed-and-re-added repeatedly, t≈101–898 s) and `bind_mode` mtime moving:
something periodically rebinds the serio devices, and a rebind recreates
`hgpk_mode` with the driver's default root-only ownership/mode.

## 2. What is staged (three NEW files; no existing file changed)

| file | mode | role |
|---|---|---|
| `board/common/rootfs-overlay/etc/init.d/S13hgpk-access` | 755 | boot-time application; the S12dcon-access pattern verbatim (`chgrp video` + `chmod g+w`; `XO_SYSFS` override for testing) |
| `board/common/rootfs-overlay/usr/sbin/xo-hgpk-access` | 755 | the same loop as a standalone helper — the udev-side entry point; idempotent |
| `board/common/rootfs-overlay/etc/udev/rules.d/99-xo-hgpk-access.rules` | 644 | `SUBSYSTEM=="serio"`, `ACTION=="add\|change\|move\|bind"` → `RUN+=` the helper |

Group choice: `video` — olpc is in audio,video (`board/common/users.table`)
and S12dcon-access already grants on the same group for the same reason
(Sugar runs as olpc). board/common, so both boards carry it; inert on any
machine without an hgpk serio device.

Wiring: `BR2_ROOTFS_OVERLAY` already points at board/common/rootfs-overlay
(`configs/xo1_defconfig` line 41) — new overlay files land on the next
build with NO defconfig, post-build.sh or recipe change.

## 3. Why the design holds on THIS image (verified facts, not assumptions)

- **eudev 3.2.14 runs on the image:** `/etc/init.d/S10udevd` present
  (debugfs on the preserved `sdimage-v02chat-659b96a3-REHEARSAL` rootfs);
  the .152/.93 dmesg captures read "starting eudev-3.2.14". Its S10udevd
  fires coldplug triggers (`udevadm trigger --type=devices --action=add`),
  so the boot path does not depend on kernel event timing.
- **eudev scans `/etc/udev/rules.d`:** `rules_dirs[]` in
  `src/udev/udev-rules.c` of the 3.2.14 release tarball (sha256
  `8da43191…456f`, fetched this run into scratch) lists
  `UDEV_CONF_DIR "/rules.d"` first; the directory exists (empty) in the
  preserved rootfs (debugfs).
- **`/bin/chgrp` and `/bin/chmod` exist in the image** as busybox applets
  (debugfs `ls -l /bin` on the same rootfs).
- **`CONFIG_UEVENT_HELPER` is not set** (`board/xo1/linux-6.18.config`
  line 965): no legacy `/sbin/hotplug` path — netlink uevents to udevd
  only; hence a rule, not a hotplug script.
- **hgpk is built into the kernel** (`CONFIG_MOUSE_PS2` set, line 1743;
  `CONFIG_MOUSE_PS2_OLPC` set, line 1755): `hgpk_mode` exists before init
  runs, so S13 always finds it.
- **The helper cannot loop:** chmod/chgrp on a sysfs attribute raises no
  uevent.

## 4. Tests (this run, on the Pi)

Suite: `workshop/reports/d77-evidence/test-d77-hgpk-access.sh` — synthetic sysfs
tree through the `XO_SYSFS` convention (S12's testing hook), bug-shape
start state (root:root 644, sudo-created). **11 test groups, 41 checks,
41 pass / 0 fail** — log: `workshop/reports/d77-evidence/test-run-2026-12-21.log`
(2026-12-21T19:46Z):

- T1 start state IS the bug shape (else the test proves nothing)
- T2 boot apply via S13: serio0+serio1 `hgpk_mode` → root:video 664;
  serio2 (no knob) and the dcon decoy (S12's turf) untouched
- T3 idempotent re-run
- T4 helper-direct (exactly what the rule RUN+s)
- T5 **simulated rebind**: file reset to root:root 644 → helper re-applies
- T6 empty tree: silent rc-0 no-op (the rule fires on every serio event)
- T7 stop / no-arg: no-ops, never destructive
- T8 busybox ash v1.37.0 (= the image's BusyBox version) runs both scripts
- T9 dash runs S13
- T10 S13 and the helper reach identical end states on identical trees
  (the two loops carry the same logic by design; this guards drift)
- T11 rule-file content check

Patch mechanics: generated from a scratch git repo (modes recorded
755/755/644); `git apply --check` clean against main `f70c5b8`.

## 5. NOT tested — and the residual gap (recorded, not decided)

- **Rule firing on real hardware** needs a booted card. .152 has been down
  since 01:46 PST (probe this run 11:37 PST: 2/2 lost; the owner
  power-cycle action in HERMES-STATUS "For the owner" stands). First card
  session: confirm `stat` shows root:video 664 after boot; bench work with
  the owner — a manual serio unbind/bind, then re-check.
- **A rebind shape that emits no serio-subsystem uevent** would leave the
  file root-only until the next trigger or reboot. None is known: K26 F5's
  churn is input-device remove/add riding the serio device's own add when
  it returns. The boot path (S13) + coldplug cover every boot regardless.

## 6. Enable (after the architect's ruling; post-v0.1 per the row)

    git apply patches/ask/d77-hgpk-mode-session-write-access.patch

Nothing else needed (the overlay picks the files up automatically); card
verification as in §5. No open questions for the architect.