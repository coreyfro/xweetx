# D27 — Brightness chain audit (A-100)

Date: 2026-12-17 (cron 0030). Scope per A-100: audit what v0.1 ships for brightness
(keys + slider + driver + sysfs perms), fix what is missing in our tree, and list exactly
what the owner manually verifies on the XO-1. Evidence = live inspection of the v02chat
image tree on smarty (`output/xo1-v02chat/target` + build sources), not memory.

## Verdict

**v0.1 ships the complete brightness chain.** Nothing is missing in the driver, the sysfs
permissions, the key handling, or the slider UI. Two links depend on hardware behaviour
we cannot test from here (EC key delivery); one pre-existing image-level defect (session
user absent from older images) is fixed by the v02zy build now running. No unilateral
tree changes were needed or made tonight.

## The chain, component by component

| Link | Component | Evidence | Status |
|---|---|---|---|
| 1. Keys | EC sun-icon keys → scancode → kernel → X keysym | Hardware/firmware path; cannot be verified from the tree | **Unknown (F1)** — owner test resolves |
| 2. Key grab | Sugar loads `/usr/share/sugar/extensions/globalkey/brightness.py` at startup (`jarabe/config.py:20` → `ext_path='/usr/share/sugar/extensions'`; `keyhandler.py` loads every module in `<ext_path>/globalkey`) | File ships in image (1376 B); `BOUND_KEYS=['XF86MonBrightnessUp','XF86MonBrightnessDown']`; `handle_key_press` clamps ±step via the model | **Shipped ✓** |
| 3. Model | `jarabe/model/brightness.py` (sugar3 0.122 + our patches) | `get_path()`: direct sysfs glob `/sys/class/backlight/*-bl` → finds `dcon-bl`; **no** sugar-backlight-helper, **no** pkexec in image → `_setup()` skipped, no warning; direct-write patch 0002 applied; `get_step_amount()`=1 (max 15 < `_STEPS` 20) → 16 levels, one press = one level | **Shipped ✓** |
| 4. Driver | dcon-bl platform driver (our kernel tree) | `dcon_bl_update()` → `dcon_set_backlight(level)`; `DCON_REG_BRIGHT=level`; level 0 clears `MODE_BL_ENABLE` (backlight off, panel readable by reflected light); probe reads current register (firmware state preserved); releases freeze at probe (M1 dmesg) | **Shipped ✓ (proven on M1)** |
| 5. Sysfs perms | `/etc/init.d/S12dcon-access` | `chgrp video` + `g+w` on the dcon/backlight sysfs nodes at boot (runs after S11modules) | **Shipped ✓** |
| 6. Session user | `olpc` in `video`+`audio` | **Old images: absent** (see F2). Live card sessions got it via `xo-sugar-chroot:201-204` (`adduser -D` + sed into `/etc/group`). **v02zy (fresh build): mkusers adds olpc with `audio,video` membership at finalize** — verified empirically (mkusers RC=0 on a target-dir copy: `olpc:x:1000:` + `video:x:28:olpc`, `audio:x:29:olpc`) | **Fixed by v02zy (verify post-build, V1)** |
| 7. Slider | `/usr/share/sugar/extensions/deviceicon/display.py` | TrayIcon `brightness-NNN` in the Frame (bottom right); palette "My Display" with `Gtk.HScale` bound to the model; shown only `if model.get_path()` → true on the card; icons `brightness-000/033/066/100.svg` ship in `usr/share/icons/sugar/scalable/device/` | **Shipped ✓** |
| 8. Persistence | GSettings `org.sugarlabs.screen` | Schema in image; `gschemas.compiled` contains it; `brightness` key default **-1** → first boot does not overwrite firmware state; `_save` on change, `_restore` at next start | **Shipped ✓** |
| 9. Mono mode | `/sys/devices/platform/dcon/monochrome` (g+w video via S12) + `MODE_MONO_LUMA` driver path | Driver complete; **no UI or automation ships** | **Shipped, manual only (F4)** |

## Findings

**F1 — EC key delivery is the only unverifiable link.** If the XO-1 EC firmware adjusts
the backlight itself, the screen dims/brightens on key press regardless of our stack
(HANDTEST line 7 passes either way). If the EC forwards the keys, X must map them to
`XF86MonBrightnessUp/Down` for the grab in link 2 — the default keymap question cannot be
settled from the tree. Contingency if the owner reports the keys do nothing: capture the
raw events on the card (`showkey` on console, or `evtest`/`xev` under the session) and add
the mapping (keymap file or a `globalkey` extension binding the delivered keysym/keycode).
That is a small, targeted fix once we know what the EC sends.

**F2 — Session user missing from older images (pre-existing, not caused by recent work).**
`board/common/users.table` (external tree) is correctly wired
(`BR2_ROOTFS_USERS_TABLES` set in v02chat/v02zy `.config` and both defconfigs), and
buildroot's `mkusers` parses our line format correctly — verified by running it against a
copy of the target dir (RC=0, olpc + group memberships added). But the v02chat target's
`/etc/passwd` has 9 lines, no olpc: the Dec-14 **incremental** build regenerated
`full_users_table.txt` without re-running target-finalize, so mkusers never applied to
that tree. The card sessions worked anyway because `xo-sugar-chroot` creates the user and
forces video membership at chroot setup. **A fresh build (v02zy, running now) applies
mkusers at finalize → the v02zy image will contain olpc out of the box**, and
`S90xweetx-session` → `xweetx-session` will start Sugar as olpc on a fresh card with no
chroot step. This is a v02zy improvement over every prior flavor; verify post-build (V1).

**F2 CORRECTED (A-102, architect 2026-12-17 ~09:55 UTC; evidence cron-0200):** F2 is
wrong — mkusers never touches `output/target`. It runs inside each filesystem's fakeroot
script on that filesystem's own copy (Buildroot `fs/common.mk:179`, where `$(TARGET_DIR)`
is `fs/<type>/target`), so `output/target/etc/passwd` lacks `olpc` in EVERY build while
every image carries it. Direct evidence (debugfs on the image's own partition 2, extracted
to the Pi because dd/smarty lack the tools):
- `ceca82e3` (N24, the v0.1 candidate): the extracted partition's sha256
  `f84fe480863f...` equals smarty's genimage input `sdimage-v02chat-ceca82e3/input/xo1-rootfs.ext4`
  byte-for-byte, and its `/etc/passwd` carries `olpc:x:1000:1000:OLPC user:/home/olpc:/bin/sh`
  with `audio:x:29:olpc` + `video:x:28:olpc` in `/etc/group`. The "older images lack the
  olpc user" claim is disproved on the image itself.
- `d3b9ebb7` (N25 v02zy): same result — olpc present with video+audio; the partition's
  sha256 `20de9dcf50ab...` equals the build log's `rootfs.ext2` hash (partition = the
  buildroot fs image, byte-identical).
This audit's mkusers verification ran against a COPY of the target dir (above), never
`output/target` itself, so no tree drifted from what the fs step expects. V1 as originally
written (grep `output/xo1-v02zy/target/etc/passwd`) would have checked the wrong tree; the
image-level debugfs check above supersedes it and passes. Card sessions' `xo-sugar-chroot`
adduser path was belt-and-braces, not the only reason Sugar ran as olpc.

**F3 — No sugar-backlight-helper and no pkexec ship (by design).** The model falls back
to direct sysfs writes (our patch 0002), which the video-group permissions cover. The
`_setup()` pkexec path is skipped silently. Nothing to fix; noted so nobody "restores"
the helper later.

**F4 — Mono mode has no UI.** SPEC section 5 lists "sunlight mono mode" as a first-release
requirement; the driver + sysfs node ship, but nothing in Sugar exposes it. For O14 the
owner can exercise it over serial/SSH (command below). A UI toggle is a v0.2 candidate —
architect's call.

## What the owner verifies on the XO-1 (refines HANDTEST lines 7–8)

On the fresh v02zy card, with the session running (S90 starts it automatically now — V1):

1. **Keys** (HANDTEST 7): press the sun-icon keys down/up several steps each way →
   screen dims/brightens in ~16 steps; note whether it works at all (answers F1).
2. **Slider** (HANDTEST 7): F6 → Frame → display icon (bottom right, sun symbol) →
   move the slider → screen follows; icon updates.
3. **Level 0 / passive** (HANDTEST 8): brightness to minimum → backlight off, panel
   readable by reflected light; one press up restores.
4. **Mono mode** (new, F4): over serial or SSH as root:
   `echo 1 > /sys/devices/platform/dcon/monochrome` → screen becomes luminance-mono
   (no colour, AA disabled); `echo 0 > ...` restores. PASS when visible and reversible.

## Post-build verifications for K8 (when the v02zy build finishes)

- **V1**: `grep '^olpc:' output/xo1-v02zy/target/etc/passwd` and `grep '^video:\|^audio:'
  output/xo1-v02zy/target/etc/group` → olpc present, member of video+audio.
- **V2**: SD image contains the same rootfs (mk-v02-sdimage packs the target dir).
- If V1 fails (mkusers did not run at finalize for any reason), the fallback is the
  established xo-sugar-chroot path — the hand test still works, just with the extra step.

## Actions taken tonight

- None in the build tree (nothing missing that a tree change would fix; F1 needs hardware
  evidence first).
- This document + status note + TASKS reference; pushed.
- N25 (v02zy build) continues on smarty; D27 does not block it.