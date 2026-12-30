# N90 — the image shipped without the kexec tool (stale generated defconfig)

**Run:** 2026-12-29 19:00 PST cron. **Status:** fixed, FRESH=1 rebuild running. **Commit:** `52df6ba`.

## Finding

The N90 build (finished 18:56 PST, `N90_EXIT=0`) produced a kexec-*capable kernel* but **no
userspace `kexec` tool** in the rootfs. N90's deliverable is "sha256 of both [one.z, two.z] and of
`kexec`", and N91's `rescue.sh` / `try-kernel.sh` run `kexec` on the target — so the image was
incomplete.

Evidence on smarty (`output/xo4-v02`):
- `.config.built`: `# BR2_PACKAGE_KEXEC is not set`.
- No `kexec` binary anywhere under `target/` (`find target -name '*kexec*'` → empty).
- Build log `n90-xo4-20261230T012521Z.log`: no `kexec-tools` build line (only OpenSSH's unrelated
  `kexecdh`).

## Root cause

`configs/xo4_defconfig` is a **generated** file (`scripts/mkdefconfig.sh` = `board/xo4/board.fragment`
+ `board/common/packages.fragment`; header says "never edit by hand"). The checked-in copy **predated**
A-389 adding `BR2_PACKAGE_KEXEC=y` to `board/xo4/board.fragment`, and was never regenerated.

`tools/build-xo4.sh` runs `make xo4_defconfig` (the stale generated file), then appends **only**
`board/common/sugar-v02chat.fragment`, and its fragment-survival guard checks **only that fragment**
(line 50). So `board.fragment`'s `BR2_PACKAGE_KEXEC=y` never reached `.config`, and nothing flagged it.

**Not broken:** the kernel side. `configs/xo4_defconfig` line 10 sets
`BR2_LINUX_KERNEL_CONFIG_FRAGMENT_FILES=… linux-common.fragment … board/xo4/linux.fragment`, and
`board/xo4/linux.fragment` carries `CONFIG_KEXEC=y` — so the kernel was always kexec-capable. Only the
userspace tool was missing.

**Why the 17:28 run's "KEXEC off → FRESH=1" could not fix it:** `FRESH=1` wipes the output dir and
rebuilds from the *same stale defconfig*; it never re-runs `mkdefconfig.sh`. The symbol stayed off.

## Fix (mine — generated-file sync; a tooling bug, per HERMES-START "yours to decide")

1. Re-ran `scripts/mkdefconfig.sh`. Diff is surgical: `configs/xo4_defconfig` gains `BR2_PACKAGE_KEXEC=y`
   (+ a comment sync); `configs/xo1_defconfig` unchanged.
2. Committed `52df6ba` (on top of A-393 `5d461cf`), pushed.
3. Dry-run on smarty (scratch `O=~/n90cfgtest`): `xo4_defconfig` + sugar fragment + `olddefconfig` →
   `BR2_PACKAGE_KEXEC=y` survives. Dependency `BR2_TOOLCHAIN_HEADERS_AT_LEAST_3_17=y` (toolchain headers
   6.18.33 ≥ 3.17), so olddefconfig keeps it.
4. **FRESH=1 N90 rebuild launched** — tmux `n90b` on smarty, tree `d5f1942` + the fixed defconfig
   (scp'd in; kernel/patches stay at d5f1942, correct for N90 — patch 0012 is N91's). Log
   `~/Build/Apps/build-logs/n90-xo4-20261230T031644Z.log`. ~90 min.

Pre-fix kernel artifacts saved to smarty `~/n90-pre-kexec-fix/` (rollback/comparison):
`zImage.raw` sha256 `bb1c4934…`, `mmp3-olpc-xo-4.dtb` `f6966e27…`, `zImage.mmp3-olpc-xo-4` `f40fdcb1…`,
old `rootfs.ext2` `797c4cee…`.

## Parity question for the architect

`scripts/check-parity.sh` (board fragments may carry only hardware-specific options) flags
`BR2_PACKAGE_KEXEC=y` in `board/xo4/board.fragment` — plus two **pre-existing** xo1 violations
(`BR2_PACKAGE_UTIL_LINUX_BINARIES`, `BR2_PACKAGE_UTIL_LINUX_PARTX`). kexec is a userspace tool, not
hardware-specific. **Question:** should kexec move to `board/common/packages.fragment` (XO-1 gets it
too — `BR2_PACKAGE_KEXEC_ARCH_SUPPORTS` includes i386), or does the parity allowlist grow? Left as the
architect placed it; the regen reflects `board.fragment` as-is (xo4-only).

## Next

Rebuild done → verify `kexec` in the new rootfs (+ sha256) → extract `one.z`/`two.z` from the fresh
zImage+DTB → N90 VM checks (Home with `one.z`; `two.z` with `-smp 2`: `/sys/devices/system/cpu/online`
= `0-1`, both timer lines in `/proc/interrupts` count, Home, Calculate, Shutdown, three starts) → N91.