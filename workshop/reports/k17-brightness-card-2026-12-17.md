# K17 — D29 brightness keys proven on the live bench card

**Date:** 2026-12-17 ~20:50–21:05 UTC (cron-1220 lane)
**Card:** XO-1 `.152` (`i586`, `/usr/sbin/xo-kernel` present, `192.168.3.152/` on an interface — rule-8 identity verified before any write). Modern stack natively in the rootfs (no USB chroot): Xorg :0.0 + `xweetx-session` + Sugar (`python3 -m jarabe.main`, metacity, mission-control) as `olpc`. Image: v02chat-era (rootfs files dated Dec 16 08:09; no zygote process running; root login works).
**Lock:** `xo-lock take systems` at ~20:50 UTC (ttl 90), **released** ~21:03 UTC — `lock: free`.
**Access note:** SSH **key auth was broken** at session start (agent key refused from both the Pi and smarty; it worked yesterday for O15). Diagnosis: `/boot/sshkeys.pub` — the file `S49sshkeys` installs at every boot — was **0 bytes**. Restored with the agent's own public key (`~/.ssh/id_ed25519.pub`, sha256 `d41e0cc9…`, fp `SHA256:8eFlRAXFUkJXc8lbH38I4oqiGaQDJhAmRn4LLxqcJHo`), which the rules explicitly allow on a bench card's boot partition. Cause of the truncation unknown; nothing else repaired (A-69). **Key auth verified working after the reboot** (BatchMode key-only SSH).

## What was done (every file keeps a `.orig` copy)

1. **D29 extension installed:** `/usr/share/sugar/extensions/globalkey/brightness.py`
   - pre-install sha256 `5ccb14a0…` = the **pristine** v0.122 file (matches the dl-cache tarball copy — the card carried the unpatched extension);
   - installed the patched file (sugar3 0009, landed as `e77010f`), piped Pi←smarty from `/tmp/d29-verify/brightness-patched.py`, sha256 `79d6fd11…` verified equal at both ends;
   - `brightness.py.orig` kept beside it (1376 B, Dec 16); stale `__pycache__/brightness.cpython-314*.pyc` removed and regenerated from the patched source (`py_compile`, Python 3.14.5 on the card).
2. **GlideSensor dropped from the card's bootloader config:** `/boot/boot/olpc.fth`
   - `olpc.fth.orig` kept (5326 B, Dec 16);
   - `psmouse.hgpk_mode=GlideSensor` removed from **both** cmdline lines (trial line `xo.alt=1` and normal line) via `sed '/console=/ s/ psmouse.hgpk_mode=GlideSensor//'`; the explanatory comment line (85) untouched, as upstream `49e4a8e` does;
   - verified: `grep hgpk_mode` now matches only the comment; both cmdline lines otherwise intact.
3. **Reboot** (`reboot` over SSH; card back up ~75 s later).

## Proof — the numbers K17 asked for

Post-reboot state:

- `/proc/cmdline`: **no `psmouse.hgpk_mode`** (edit took effect on this boot).
- `/sys/bus/serio/devices/serio1/hgpk_mode`: **`Mouse`** — now the driver default, not a runtime switch.
- `xinput list` (as olpc, DISPLAY=:0): **`OLPC HGPK ALPS HGPK  id=8 [slave pointer (2)]`** under *Virtual core pointer* — the pad enumerates as a **pointer** in Mouse mode, exactly as O15/A-103 predicted (finger-tested working by the owner at O15).

Backlight walk (`/sys/class/backlight/dcon-bl/brightness`, max 15; keys sent as **synthetic XTEST key events as `olpc` on :0** via `tools/xo-xtest.py`, repo sha256 `8b476061…`, 0.3–0.6 s spacing, read after every press):

| step | value |
|---|---|
| baseline | **15** |
| F9 ×1 | 14 |
| F9 (loop) | 13, 12, 11, 10, 9, 8, 7, 6, 5, 4, 3, 2, 1, **0** |
| at zero | **0 = backlight off** (panel backlight de-energised per the M1-proven driver behaviour: store(0) clears `MODE_BL_ENABLE`) |
| extra F9 at zero | **0** — clamp holds, no underflow/wrap (matches headless case G) |
| **F10 ×1** | **1 — one F10 brings the backlight back** |
| F10 ×2 | 2 — rise direction works too |

Total F9 presses 15→0: 16 (one per level, step 1 = all 16 levels walked). Card left at its found brightness (15, restored via F10 ×13) and lock released.

**Scope (per the K17 row):** this proves the **Sugar-side binding** — the delivered extension now owns F9/F10 and moves the real backlight sysfs both ways, clamped at 0, one F10 restoring. The **EC→X delivery link** for the physical sun keys stays the owner's O14 test (F1); the pad's finger behaviour was owner-confirmed at O15. Before this install the pristine extension bound neither key (silent misrouting on F10 — `workshop/reports/d29-brightness-f9f10-2026-12-17.md`).

## Observations (not acted on)

1. `shell.log` (this boot, 20:53 UTC): `ERROR root: Error opening /sys/devices/platform/i8042/serio1/hgpk_mode for writing: [Errno 13] Permission denied` — the writer is unidentified (neither `xweetx-session` nor the jarabe tree references `hgpk_mode`; the sysfs file is `0644 root:root`). **No K17 impact** (mode was already Mouse and the pad works), but someone/something still tries to write that file at session start — worth a look if the architect recognises the log prefix.
2. **bootid is per-boot, not per-card** (the tool's own docstring says so): today's `00aa806a…` (pre-reboot) vs `80b71024…` (post-reboot) vs yesterday's `4d5dc54e…` are three boots, **not** evidence of a card rewrite — correcting the earlier status guess. The card is very likely still yesterday's `c1ddc867`-era image (rootfs timestamps Dec 16 08:09; the working root password came from the image or the owner's console set — undetermined here).
3. `/boot/sshkeys.pub` was 0 bytes at discovery (see access note) — the single cause of the key-auth breakage; restored and verified. If it re-empties, suspect the FAT partition or whoever last wrote it, before blaming the init script.

## Left in place (intended)

- Patched extension **installed and live** (the running Sugar imported it — the F9/F10 behaviour above is the functional proof); `.orig` copies at both edit sites.
- `/root/k17-staging/` (patched py, xo-xtest.py) and `/tmp/k17/` (test kit) — bench scratch, safe to delete.
- Key auth working; lock free; brightness 15; session healthy.
