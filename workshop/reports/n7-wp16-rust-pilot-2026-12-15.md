# N7 — WP-16 Rust pilot: powstatd (C/libdbus) vs powstatd-rs (Rust/std-only)

Instruction 43 B9 / Instruction 44 N7 (A-68 build lane). 2026-12-15.
Status: **CLOSED GREEN (cron-1030)** — attempt 2 finished 09:51 PST (~47 min, shared -j4);
`exit 0` + inline postcheck + check-elf PASS. Milestone met: check-elf PASS + the i586
stripped daemon sizes below (§Build result). Attempt 1 died rc=4 at config validation — see §Build.

## What was built

Two buildroot packages, same wire behaviour, same interface:

| | powstatd (C) | powstatd-rs (Rust) |
|---|---|---|
| D-Bus stack | libdbus | **hand-rolled wire protocol, std only, zero crates** |
| source | `package/powstatd/src/powstatd.c` (298 L, ~224 code) | `package/powstatd-rs/src/main.rs` (729 L, ~574 code; 118 comment lines carry the wire-format record below) |
| runtime deps | libdbus + libc | libc only |
| interface | `org.beetx.Powstat` @ `/org/beetx/Powstat`, `GetState() -> a{sv}`, `Peer.Ping`, UnknownMethod error w/ body | identical |
| sysfs scan | `/sys/class/power_supply` Battery/Mains, keys omitted when unknown | identical port |

Build-only measurement flavour `v01rust` (fragment = sugar-v01os byte-for-byte + WP-16
delta): no SD image, nothing auto-starts; milestone = check-elf PASS + stripped daemon
sizes. Card measurement is a later card item, per B9.

## The Rust wire protocol — five findings (each verified byte-for-byte against libdbus)

Method: a unix-socket proxy (scratch `proxy.py`) between the daemon and the Pi's real
session bus, hexdumping both directions; libdbus's own frames captured the same way
(scratch `n7-capture-c.sh`) as the reference. Five defects found this way, all fixed in
`main.rs` (the file header now documents the format):

1. **SASL leading NUL.** dbus-daemon's auth state machine requires a `\0` before the
   `AUTH EXTERNAL` line; without it the connection is reset with no verdict.
2. **Credential = hex of the DECIMAL uid string.** uid 1000 → `31303030` (hex of
   "1000"), NOT the hex of the binary uid (`03e8`). Wrong form → REJECTED.
3. **Header fields are ARRAY-of-STRUCT-of-(BYTE, VARIANT).** One byte code per field,
   then the value wrapped as a VARIANT (`{u8 sig-len}{sig}{nul}{value}`), every struct
   on an 8-byte boundary. The array length in the fixed header (bytes 12..15) is the
   array's BYTE LENGTH, not a field count, and is not repeated on the wire; the reader
   walks fields until that many bytes are consumed. (My first parser read it as a count
   and tried to walk 61 fields.)
4. **SIGNATURE type has a ONE-byte length** (max 255), unlike STRING's u32.
5. **Replies must be filtered by REPLY_SERIAL.** dbus-daemon broadcasts signals
   (NameAcquired, NameOwnerChanged) to every connection; the NameAcquired for our Hello
   arrived in the same TCP segment as the Hello reply, and a naive client mistakes it
   for the RequestName reply. Fix: capture REPLY_SERIAL, skip everything else
   (`expect_reply()` in main.rs). libdbus does this filtering internally — a hand-rolled
   client cannot skip it.

Also verified: body starts 8-aligned from the message start; dict entries (a{sv}) are
8-aligned structs; BOOLEAN marshals as u32; array lengths exclude trailing padding.

## Test results (Pi, native builds, session bus via DBUS_SYSTEM_BUS_ADDRESS override)

The Pi's system-bus policy forbids uid 1000 owning `org.beetx.*` (correct — on the XO
the daemon runs as root); the smoke harness points both daemons at the session bus so
the full wire path (auth → Hello → RequestName → serve) is exercised identically. The
daemons themselves are unchanged: production = system bus.

* **Smoke parity: FAIL=0.** Both twins: GetState → `Source=unknown` a{sv} (identical
  dbus-send output), Ping → `()`, unknown method → `Error
  org.freedesktop.DBus.Error.UnknownMethod: no such method` (error message body added
  for exact parity after the first run showed only the bare name). Harness: scratch
  `n7-smoke.sh`.
* **Ownership parity: FAIL=0.** Second instance refuses (`already owned (reply 2)`,
  exit 1) — for BOTH the Rust twin against a running Rust twin and the C twin against
  a running Rust twin; name freeable again after kill. Harness: scratch
  `n7-ownership.sh`.
* **Native sizes (x86-64, -O, stripped):** powstatd 67,952 B vs powstatd-rs 461,152 B
  (unstripped: 73,128 vs 11,685,648). The i586-musl numbers from the buildroot build
  are the milestone ones (B9 asks for the target sizes); the Rust figure carries the
  usual std overhead at opt-level 2 with no LTO/panic=abort tuning — same flags on both
  sides of the comparison as shipped.

## Limitations (honest gaps)

* **Battery-rich GetState output is unexercised**: the Pi has no battery, so only the
  `Source=unknown` path ran. The a{sv} encoder itself is wire-verified (dbus-send and
  the bus daemon decoded our dict entry correctly), and the scan logic is a 1:1 port of
  the C twin, but the multi-key b/u/i/s variant paths have no live-data test on the Pi.
  Card measurement (an XO with a battery) is the later card item per B9 — that is where
  Capacity/VoltageNow/CurrentNow/PowerNow get their first real readout.
* Access control is deliberately absent in the pilot (bus policy's job, as with the C
  twin); the daemon is system-bus-only by construction (no session-bus fallback).

## Buildroot integration + build status

* `board/common/sugar-v01rust.fragment`: v01os lineage + delta — `BR2_INSTALL_LIBSTDCPP=y`
  (Buildroot's musl gate for host-rust*; cost: libstdc++ in the rootfs, noted because it
  skews rootfs-size deltas vs v01os but NOT the daemon sizes), `BR2_PACKAGE_HOST_RUSTC=y`
  + `BR2_PACKAGE_HOST_RUST_BIN=y` (prebuilt rustc 1.88; buildroot's rust-bin.mk downloads
  AND installs the `i586-unknown-linux-musl` target std — verified in
  `package/rust-bin/rust-bin.mk` + `RUSTC_TARGET_NAME = $(RUSTC_ARCH)-unknown-linux-$(LIBC)`
  before launch, so the cross target resolves), both daemons.
* `tools/build.sh` gained the `v01rust` flavour (no SD image; check-elf + import probe
  + kernel check as v01os). Config validated on smarty: `.config` carries POWSTATD=y,
  POWSTATD_RS=y, HOST_RUST_BIN=y, HOST_RUSTC_ARCH="i586", TARGET_ARCH_SUPPORTS=y.
* **Attempt 1 died rc=4 before any compile**: build.sh's fragment validator requires
  every `^(BR2_|# BR2_)` line to survive olddefconfig verbatim; one prose comment of
  mine started `# BR2_INSTALL_LIBSTDCPP ...` and was dropped. Fixed by indenting the
  comment (ca7e691); the fragment now carries the lesson inline.
* **Attempt 2 LAUNCHED 09:04:xx PST** (tmux `n7-v01rust`, shared mode -j4 MemoryMax=4G,
  FRESH=1, log `~/Build/Apps/build-logs/n7-v01rust-20261215-0904.log`; launch script
  `~/launch-n7-v01rust.sh` with freshness guards + INLINE postcheck: both binaries'
  ls/file/sha256sum + libstdc++ presence + the check-elf/probe lines). Validator passed
  (0 NOT-IN-.config lines), toolchain configure running at first check. Shared mode:
  the owner is at work and inference may resume; no DEDICATED signal.
* Mirror synced via bundle both times (sha equal both ends; mirror HEAD ca7e691;
  main.rs + fragment sha256 verified on both ends).

## Disk cleanup (A-68, before N7)

Deleted smarty `output/xo1-v01os-lto` (the N5 LTO tree, ~23 GB by du; N5 CLOSED per
A-63/A-68, its evidence preserved in `build-logs/evidence-n5-attempt3/`). `/home` went
from 95% / 50 G free to 93% / 69 G free. No preserved `sdimage-*` dir was touched
(adeb4552, b2013d03, 43701aae, fe19ad9d all still present). This is the only deletion
verifiable after the fact; nothing else in the output tree changed name or vanished.

## Build result (attempt 2 — CLOSED GREEN)

Attempt 2 finished **09:51 PST** (~47 min wall, 09:04 launch; shared mode -j4 MemoryMax=4G).
The launch script's INLINE postcheck wrote `exit 0` + the binary table into the log
(`~/Build/Apps/build-logs/n7-v01rust-20261215-0904.log`, 202,169 lines; tail line
`N7-LAUNCH-DONE rc=0`).

**The B9 milestone numbers — i586 target, stripped:**

| | powstatd (C/libdbus) | powstatd-rs (Rust/std-only) |
|---|---|---|
| size | **13,600 B** | **489,808 B** |
| linking | dynamic, musl PIE (`/lib/ld-musl-i386.so.1`) | **static** (GNU/Linux i386) |
| runtime deps | libdbus + libc on the image | none beyond the kernel (libc carried in-binary) |
| sha256 | `8be39b7e8304…c2b542e12` | `1df694f14144…860582f5` |

Ratio **~36×** (489,808 / 13,600), vs ~6.8× on the Pi's native x86-64 builds (67,952 vs
461,152, §Test results): the gap widens on target because the C twin shrinks to 13.6 KB as
a musl-dynamic PIE while the Rust twin's static binary carries all of std regardless of
arch. Both are opt-level 2 / `-Os`-class buildroot defaults with no LTO or panic=abort
tuning on either side — same flags both sides of the comparison as shipped, per the pilot's
rule. The honest reading for WP-19: **on a 256 MB XO the C twin is ~36× smaller and needs a
D-Bus stack the image already has; the Rust twin buys zero-crate hand-rolled wire protocol
(§findings) at a 476 KB static footprint.** Which matters depends on whether the daemon is
resident or on-demand — a card measurement question, below.

Other checks from the same run: check-elf **PASS** (530 ELF files, 0 SSE / 0 half-float /
0 3DNow!); import probe OK; kernel config check ok. rootfs.tar `d78dc272…`,
rootfs.ext2 `ec3f2c42…` (recorded for reference; **no SD image** — the v01rust flavour is
measurement-only by design, §What was built). libstdc++ present in the rootfs exactly as
predicted (the `BR2_INSTALL_LIBSTDCPP` gate for host-rust*; it skews rootfs-size deltas vs
v01os, NOT the daemon sizes — both binaries above are independent of it).

Evidence preserved: smarty `build-logs/evidence-n7-green/` (both binaries + SHA256SUMS,
shas match the log's postcheck table). tmux `n7-v01rust` killed after the run (rule 7 —
smarty has no tmux sessions left). smarty `/home` 95% / 50 G free; the `xo1-v01rust` output
tree is KEPT (a later card item per B9 may want the daemons from it; nothing deleted this
run).

## What remains for N7

Nothing — closed. The card-side follow-ups B9 defers are **not** N7 rows: a battery-rich
GetState readout and a resident-vs-on-demand footprint measurement on an XO belong to the
later card item B9 names (they need real power_supply data; see §Limitations).