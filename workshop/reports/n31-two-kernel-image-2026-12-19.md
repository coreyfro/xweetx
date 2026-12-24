# N31 — v0.1 two-kernel SD image: build record (2026-12-19)

Task: N31 [P0 BUILD] — build the v0.1 release-candidate image with two first-class
kernels: 6.18.68 LTS (default boot) and 7.3.9 stable (O game key at power-on, or
`xo-kernel use 73d61`). Per A-127/A-128/A-129/A-130/A-131. This image supersedes
`sdimage-v02chat-3866c50c` for O16 (A-131 §3); both preserved images stay until R1.

## What landed on main (commits)

| Commit | Content |
|---|---|
| `2c64d03` | Pin bump 6.18.66 → 6.18.68: `scripts/mkdefconfig.sh` KVER default, regenerated `configs/xo1_defconfig` + `configs/xo4_defconfig` (version line only), regenerated `board/xo1/linux-6.18.config`, `tools/xo-image-check.sh` accepts both v0.1 kernels (`6.18.68*|7.3.9-olpcmodern-k*`) |
| `9d9a78e` | `scripts/build-alt-kernel.sh`: Buildroot-exact patch flags `-F0 -g0 -p1` (A-130) + `ALT_KERNEL_HOST_DIR` override (smarty's flavour toolchain lives at `output/xo1-v02chat/host`, not `output/xo1/host`) |
| `419cb01` | Two-kernel image wiring: `scripts/mk-v02-sdimage.sh` (v02chat), `xo-kernel` FIRST_CLASS rule + `etc/xo-kernel.conf`, `scripts/test-xo-kernel.sh` +6 checks, module-mode normalisation in build-alt-kernel.sh |

## Design decisions (and why)

1. **`linux-6.18.config` was stale — now regenerated and committed.** The checked-in
   base config predated the MSR/IOPL/DEVMEM fragment work (Instructions 2/18/37);
   those symbols only reached the built kernel via `BR2_LINUX_KERNEL_CONFIG_FRAGMENT_FILES`
   at build time (proven: N30's built `.config` on smarty has them =y). Regenerating
   from the pristine 6.18.68 tree with `scripts/gen-xo1-kconfig.sh` makes the base file
   agree with the fragments. Remaining diff beyond the pin: host-probe symbols (this Pi
   runs gcc 14.2/binutils 2.44 vs the Ubuntu 13.3 the old file recorded; olddefconfig
   re-resolves them with the cross toolchain at build time — harmless) and new .68
   Kconfig stubs (Live Update/Kexec HandOver, RTC_HCTOSYS_TIME32_LIMIT, MDIO_MSCC_MIIM —
   all default-n). Verified: `check-parity.sh` OK, `check-brconfig.sh` zero drops (xo1+xo4).
2. **Slot layout**: `bzimage.xo1` = `k618.xo1` = the 6.18.68 bzImage (active/default);
   `bzalt.xo1` = `k73d61.xo1` = the 7.3.9 bzImage (O-key slot, A-127 shipped state).
   Other flavours keep the one-kernel layout (the two-kernel block is v02chat-only).
3. **Module injection via debugfs writes, no mount** (no sudo needed; `$O/host/sbin`
   already on PATH in the script): tarball sha256 verified first, then mkdirs for every
   directory (sorted, parents before children), then one `write` per file. Verified
   entry-by-entry afterwards (`stat` per entry: present, readable, dirs 755), then
   `e2fsck -fy`. Two bugs caught by the Pi dress rehearsal before shipping:
   (a) `find` emits no trailing slash for directories, so the first draft emitted
   directory *writes* — debugfs "recursively copies" directory sources (undocumented
   behaviour, one write errored); fixed with the explicit two-pass mkdirs-then-writes.
   (b) genimage refuses a non-empty `--tmppath`; working files moved from `$W/tmp`
   (genimage's tmppath) to `$W/work`.
4. **debugfs mode semantics tested, not assumed** (Pi, scratch ext4): `write` preserves
   the source file's mode (644→644, 750→750, 600→600), `mkdir` → 0755, e2fsck clean.
   The D61 tarball's `.ko` files turned out to be **0664** (modules_install/depmod
   inherit the builder's umask) — `build-alt-kernel.sh` now normalises the module tree
   to 0644 files / 0755 dirs before tarring (a shipped image should not carry
   group-writable kernel modules); the image-side verification therefore checks
   readable-at-boot rather than a hardcoded 644.
5. **FIRST_CLASS boot rule** (A-127's "O key must still reach 6.18 when 7.x is
   default"): `xo-kernel` gains `FIRST_CLASS` (conf: `"618 73d61"`, default empty =
   old behaviour). Outside a trial, `tidy`/`untt` restore the alternate slot to the
   first-class tag that is NOT the active one; `guard` spares any first-class boot
   (an O-key rescue into the shipped 7.x is a feature, not an unconfirmed trial).
   Fallback to `RELEASE_TAG` keeps single-kernel images behaving exactly as before.
   Test suite: +6 checks, PASS under `sh` and busybox `ash`.
6. **`-F0` verification (A-130)**: all five kernel patches (linux-xo1: pegasus;
   linux-xo1-6; linux-xo4 ×1; linux-xo1-7: psmouse×2) dry-run clean on pristine
   6.18.68 with Buildroot's exact invocation (`patch -F0 -g0 -p1 --no-backup-if-mismatch
   -t -N`, apply-patches.sh:119). Stage 1's smarty build applied the three 7.3.9
   patches fresh ("applied", not "already in the tree") under the same flags.

## Build execution (smarty)

- **Mirror sync**: smarty's GitHub auth is broken (fetch fails) and smarty cannot
  resolve/reach agent.local — synced via **git bundle over scp** (`563ecef..main`,
  49 KB) + `git merge --ff-only FETCH_HEAD`; mirror now at `419cb01`. (Owner-level
  fix for smarty's GitHub key when convenient; not blocking.)
- **dl seed**: `linux-6.18.68.tar.xz` (155,608,740 B) downloaded directly from
  kernel.org v6.x into smarty's `buildroot/dl/`, sha256 verified against
  `sha256sums.asc`. (Buildroot 2026.02.3 has no per-version hash table for custom
  kernel versions — N30 proved custom versions build as-is.)
- **Stage 1 — 7.3.9 rebuild against the v02chat toolchain** (the row's requirement:
  D61's artefact used `output/xo1/host`): fresh tree from the kernel.org-verified
  `linux-7.3.9.tar.xz` (sha256 `0b4e36af…`, Pi scratch, seeded to smarty), run with
  `ALT_KERNEL_HOST_DIR=…/output/xo1-v02chat/host`. **exit 0** (~54 s — minimal
  allnoconfig-based build): `== built 7.3.9-olpcmodern-k73d61`, kernel 5,509,632 B
  (byte-identical size to D61's — deterministic), modules 13 files, olpc_dcon: 1,
  `.ko` modes now 0644, dirs 0755, sha256 OK. Artefact:
  `~/Build/Apps/buildroot/output/alt-kernels/kernel-xo1-73d61.tar` (+`.sha256`);
  D61-era copies kept as `.d61.bak` where present. Log:
  `~/Build/Apps/build-logs/n31-alt-2026-12-19.log`.
- **Stage 2 — FRESH v02chat build**: chained via `~/n31-watcher.sh` (waits for stage 1
  green, then launches; never launches on a failed stage 1; 5 h deadline). Launcher
  `~/launch-n31.sh` (A-55 pattern: flavour constant; guards — mirror contains `419cb01`,
  alt-kernel tar+sha valid, dl seeded, no inference server, ≥30 GB RAM, ≥100 GB disk;
  `FRESH=1 DEDICATED=1` → -j12, MemoryMax 24G). Launched 04:34:52 PST; guards all
  green; `FRESH=1` wiped `output/xo1-v02chat` (the preserved `sdimage-v02chat-3866c50c`
  / `-edcc9629` live in SIBLING dirs — untouched, A-131 §3 honoured). Log:
  `~/Build/Apps/build-logs/n31-v02chat-2026-12-19.log`.

## Dress rehearsal (Pi, before touching smarty)

Full `mk-v02-sdimage.sh … v02chat` run against the old `output/xo1` build + the D61
tarball: image assembled (2,017,460,224 B), slots verify (`bzimage==k618` sha
`eb4550d2…`, `bzalt==k73d61` sha `cf91f3ae…`), injection verifies 28/28 files +
15/15 dirs, e2fsck clean, check-no-keys ALL PASS, SHA256SUMS written. This caught
bugs 3(a)/3(b)/4 above before any smarty time was spent.

## Post-build checklist — **ALL SIX DONE 2026-12-19** (results in the next section)

1. Log ends `n31 exit 0`; image `output/sdimage-v02chat/beetx-v02chat-xo1.img` + SHA256SUMS.
2. Every N26 postcheck (check-elf, import/chat/ssl probes, kernel-config, check-no-keys).
3. **New two-kernel postchecks**: boot partition carries `bzimage.xo1`+`k618.xo1`
   (6.18.68) AND `bzalt.xo1`+`k73d61.xo1` (7.3.9) — distinct shas; rootfs carries
   BOTH `/lib/modules/6.18.68-olpcmodern*` and `/lib/modules/7.3.9-olpcmodern-k73d61/`
   (the latter with `.xo-tag` = `73d61`, 13 .ko incl. olpc_dcon); `uname -r` on a
   normal boot = the 6.18 release string.
4. VM proof per kernel: 6.18 normal boot (as N30's), then `xo-kernel use 73d61` →
   reboot → boots 7.3.9 (`uname -r` = `7.3.9-olpcmodern-k73d61`), O-key path reaches
   7.x with 6.18 active (guard must NOT reboot it — FIRST_CLASS), `xo-kernel use 618`
   back. Confirm `tidy` on first boot leaves bzalt = k73d61 (does not undo the ship state).
5. Preserve as `sdimage-v02chat-<sha8>` + SHA256SUMS (the O16 write source); keep
   `edcc9629` + `3866c50c` until R1 (A-131).
6. Docs ride the sha (A-127): release doc "Two kernels" section, HANDTEST 7.x section,
   doc re-pointing; then D62 (both kernels side by side) unblocks.

## Post-build results (2026-12-19, cron run — checklist items 1–6)

**1. Build landed.** `n31 exit 0 at Sat Dec 19 01:16:15 PM UTC 2026` (launched 12:34:52 UTC,
~41 min, -j12). `sha256sum -c SHA256SUMS` OK: `beetx-v02chat-xo1.img` 2,017,460,224 B,
sha256 `199f048bc75bd1ec7b31772dd791c2360eaeacdde6751c7292d4c08887a0307f`.

**2. N26 probes all PASS** (build log): import probe OK; chat-stack probe OK
(output/xo1-v02chat/target/usr/lib/telepathy/gabble-0); ssl probe OK (OpenSSL 3.6.2);
kernel config check ok (MSR, IOPL/IOPERM, DEVMEM, STRICT_DEVMEM on; IO_STRICT off);
check-no-keys ALL PASS (1 workdir, 1 checked); check-elf PASS; `kernel-xo1-73d61.tar: OK`.

**3. Two-kernel postchecks (host side + VM).** Boot partition: `bzimage`==`k618` sha
`5d79831f81bb…` (5,321,216 B) and `bzalt`==`k73d61` sha `2a95487a1474…` (5,509,632 B),
distinct; final .img's boot partition byte-identical to `boot.vfat`. Rootfs carries both
`/lib/modules/6.18.68-olpcmodern` and `/lib/modules/7.3.9-olpcmodern-k73d61/` (28 files,
exactly 13 .ko incl. `updates/olpc_dcon.ko`, `.xo-tag`=`73d61`). **VM:** normal boot's
`uname -r` = `6.18.68-olpcmodern` (below).

**4. VM proof per kernel — QEMU on smarty, booted from the SHIPPED image bytes** (the
shipped kernels carry no virtio/ATA but do carry USB_STORAGE + EHCI_PCI + FAT, so the proof
attaches the real rootfs/boot images over usb-storage; `tools/vxo.sh` gained additive knobs
`VXO_IF`/`XO_ROOT`/`VXO_BOOTUSB` for this — commits `9fe7fde` + `5d2ca43`, defaults reproduce
the old virtio path exactly, verified by an arg-construction test). Serial console driven via
a chardev socket; guest login per the documented bench rule (root/`olpc`, HERMES-START
"RULES THAT BITE" exception). Evidence logs: smarty `~/n31-proof/{boot-capture,legA-evidence,
legB-evidence}.log`.

- **Leg A — shipped 6.18 (`bzimage.xo1`), normal boot:** banner `Linux version
  6.18.68-olpcmodern`; full init to login (session launcher OK; syslogd/klogd FAIL = the
  known QEMU artifact from N30, not an image defect). With the real `boot.vfat` attached
  (auto-mounted `/boot`): `xo-kernel status` → running 6.18.68-olpcmodern (tag 618 via
  RELEASE_TAG fallback), active 618, **alternate 73d61 — first-boot tidy preserved the ship
  state**; `list` → `* 618` / ` a 73d61`. Slot ops: overwrote bzalt with k618 bytes →
  `xo-kernel tidy` → "alternate slot restored to k73d61" (restore path proven); guard
  contrast → RUNNING_TAG 73d61: silent (spared, FIRST_CLASS), 618: silent, zzz9: "trial boot
  of kzzz9: rebooting in 900s unless 'xo-kernel ok'" (non-first-class still tried);
  `use 73d61` → bzimage.xo1 sha `2a95487a…` + status active 73d61; `use 618` → sha back to
  `5d79831f…`, list back to ship state. In-guest shas of all four slot files matched the
  host-side values exactly.
- **Leg B — shipped 7.3.9 (`bzalt.xo1`), O-key-equivalent boot with 6.18 active:** boot
  capture shows `Linux version 7.3.9-olpcmodern-k73d61` and **zero xo-kernel/trial messages**
  — S03's guard saw running tag 73d61 (via `.xo-tag`) vs active 618, recognised FIRST_CLASS,
  and stayed out of the way: the live O-key exemption. In-guest: `uname -r` =
  `7.3.9-olpcmodern-k73d61`; `.xo-tag` = `73d61`; `olpc_dcon` **loaded** (lsmod) — modprobe
  resolved it from the injected 7.3.9 tree (vermagic match); `xo-kernel status` → running
  7.3.9-olpcmodern-k73d61 (tag 73d61), active 618, alternate 73d61, trial not armed;
  bzimage.xo1 still k618 (`-snapshot` left the host's boot.vfat untouched).
- Not separately exercised: an in-guest `reboot` after `use 73d61` (QEMU runs with
  `-no-reboot` here). Coverage is equivalent: the exact bytes `use` installs were proven to
  boot (Leg B boots `bzalt.xo1` directly), and the slot flip was sha-verified (Leg A).

**5. Preserved.** `sdimage-v02chat-199f048b/` on smarty (cp -a + `sha256sum -c` OK, 3.8 G) —
the O16 write source. `edcc9629` + `3866c50c` kept until R1 (A-131). Card lane untouched (A-96).

**6. Docs ride the sha.** `workshop/RELEASE-v0.1.md`: re-pointed to `199f048b` (header note, §1
table, layout now four kernel copies, §2 verify step, §4 evidence rows, §6 O16 target, known
issue 14) + new **§1a "Two kernels"**; `docs/HANDTEST-v0.1.md`: new optional lines 9–10 (O-key
boot into 7.3.9 + return to 6.18); `workshop/STATUS.md`: N31-done entry at the top of "Done while
you were away". D62 (side-by-side) unblocks.

**VM environment notes for reruns:** shipped kernels have no virtio-net, so guest SSH is not
available on them — drive the serial console instead (the image's dev inittab has no ttyS0
getty; add one to a throwaway rootfs copy, or use `xo-serial-console`'s ttyUSB0 path with a
QEMU usb-serial device — note the shipped kernels lack CONFIG_USB_ACM, which QEMU's usb-serial
needs, so the inittab-getty route is the working one). `root=LABEL=` does not survive the
no-initramfs USB-enumeration race here ("Disabling rootwait; root= is invalid") — use
`root=/dev/sda rootdelay=10`.

## Known gaps / notes for the owner

- smarty's GitHub SSH auth is broken (mirror synced via bundle instead) — one-line
  fix when convenient (deploy key or `gh auth` on smarty); mDNS `agent.local` does not
  resolve from smarty either (LAN IP works, key trust not set up — bundle path used).
- The regenerated `linux-6.18.config` carries this Pi's host-probe values (gcc 14.2
  etc.); they are re-resolved by olddefconfig with the cross toolchain at build time.
  If a future regeneration on a different host churns the file, that churn is expected.
- XO-4 defconfig bumped in the same pin commit; `patches/linux-xo4` verified -F0-clean
  on 6.18.68 too, but no XO-4 build is queued.