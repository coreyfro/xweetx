# N7 — WP-16 Rust pilot: powstatd (C/libdbus) vs powstatd-rs (Rust/std-only)

Instruction 43 B9 / Instruction 44 N7 (A-68 build lane). 2026-12-15.
Status: **code complete + parity-tested on the Pi; buildroot v01rust build RUNNING**
(launched 09:04 PST, shared mode; attempt 1 died rc=4 at config validation — see §Build).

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
  comment (8f9d228); the fragment now carries the lesson inline.
* **Attempt 2 LAUNCHED 09:04:xx PST** (tmux `n7-v01rust`, shared mode -j4 MemoryMax=4G,
  FRESH=1, log `~/Build/Apps/build-logs/n7-v01rust-20261215-0904.log`; launch script
  `~/launch-n7-v01rust.sh` with freshness guards + INLINE postcheck: both binaries'
  ls/file/sha256sum + libstdc++ presence + the check-elf/probe lines). Validator passed
  (0 NOT-IN-.config lines), toolchain configure running at first check. Shared mode:
  the owner is at work and inference may resume; no DEDICATED signal.
* Mirror synced via bundle both times (sha equal both ends; mirror HEAD 8f9d228;
  main.rs + fragment sha256 verified on both ends).

## Disk cleanup (A-68, before N7)

Deleted smarty `output/xo1-v01os-lto` (the N5 LTO tree, ~23 GB by du; N5 CLOSED per
A-63/A-68, its evidence preserved in `build-logs/evidence-n5-attempt3/`). `/home` went
from 95% / 50 G free to 93% / 69 G free. No preserved `sdimage-*` dir was touched
(adeb4552, b2013d03, 43701aae, fe19ad9d all still present). This is the only deletion
verifiable after the fact; nothing else in the output tree changed name or vanished.

## What remains for N7

1. Build completes (ETA hours; shared mode): expect `build.sh exit 0` + check-elf PASS
   + the INLINE postcheck's binary table in the log.
2. Record the i586 stripped sizes (powstatd vs powstatd-rs) — the B9 comparison numbers.
3. TASKS.md N7 → done; report the candidate-free result (no SD image from this flavour).
4. If red: diagnose per the N5/N3 precedent (evidence dir; rule 7 attempt counting —
   attempt 1 never compiled, so it does not count as an in-scope build attempt).