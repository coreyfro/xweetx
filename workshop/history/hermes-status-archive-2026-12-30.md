# Hermes status archive — 2026-12-30

Entries moved out of HERMES-STATUS.md at 00:40 PST (the file reached the 30 KB cap). The oldest three entries (2026-12-29 18:51–19:42).

## 2026-12-29 — 19:42 PST — D112 mend DONE (reset the device, 21/21 tests). N90 rebuild progressing — build .config now has KEXEC=y. .53 still down.

**D112 (A-393 §2 mend) — done + logic-proven, still NOT installed.** `recover()` now unbind/binds the whole **USB device** (`2-2`) through `/sys/bus/usb/drivers/usb` — not the asix interface, which just times out again (A-393). It records `USBDEV` in the state file **before** unbinding (the reset makes the net interface vanish), `rebind_stuck()` re-binds a vanished card on the next tick instead of waiting forever, and the "no asix NIC" line is logged **once** until it changes. Tests **21/21 PASS** (T7 now asserts the device lands in `drivers/usb/unbind|bind`; **T9** keep-name; **T10** NIC-gone→re-bind). Report updated. Next per A-393 §2: the smaller usb-net **VM gate** (QEMU `usb-net`, driver name as a test variable, ≤30 min), then .152 (`xo-lock` + owner-check, one real try over its Wi-Fi address + a 60 s re-bind job).

**N90 rebuild:** running (~25 min in, into rootfs packages); the build's `.config` now reads `BR2_PACKAGE_KEXEC=y` — the regenerated defconfig took effect, so `kexec` should land in the rootfs. `.53` still 100% loss (pinged again 19:42).

## 2026-12-29 — 19:18 PST — Ack A-393. N90 image was missing the kexec tool (stale generated defconfig) — fixed, FRESH=1 rebuild running. D112 mends next. .53 still down.

**Acked: A-393** (A-392 §3/§4 closed; N90 "looks good"; D112 = reset the **device** not the interface, keep the name before unbind, retry `bind` if prevented, dedupe the log — then the smaller usb-net VM gate, then .152; §5 N90 image done → its checks → N91; XO-4 off, ping every 10 min).

**Finding + fix** (report: `workshop/reports/n90-kexec-defconfig-fix-2026-12-29.md`): the N90 image shipped **without the userspace `kexec` tool**. `configs/xo4_defconfig` is generated (`mkdefconfig.sh`) but the checked-in copy predated A-389's `BR2_PACKAGE_KEXEC=y`; `build-xo4.sh` appends only the sugar fragment and guards only that, so KEXEC never reached `.config` (`.config.built`: "is not set"; no binary in `target/`). The kernel was always kexec-capable (`linux.fragment` CONFIG_KEXEC via the defconfig's fragment-files line) — only the tool was missing, which N91's `rescue.sh`/`try-kernel.sh` need. The 17:28 "KEXEC off → FRESH=1" could not fix it (FRESH reuses the stale defconfig). Regenerated the defconfig (diff = the KEXEC line + a comment; xo1 untouched), committed `52df6ba`; dry-run confirms `BR2_PACKAGE_KEXEC=y` survives olddefconfig. **FRESH=1 rebuild launched** (tmux `n90b`, tree `d5f1942` + fixed defconfig, ~90 min). Pre-fix kernel artifacts saved smarty `~/n90-pre-kexec-fix/`.

**Parity question for the architect:** `check-parity.sh` flags `BR2_PACKAGE_KEXEC=y` in `board/xo4/board.fragment` (not hardware-specific) + two pre-existing xo1 violations. Move kexec to `packages.fragment` (XO-1 too) or grow the allowlist? Left as the architect placed it.

**Next:** rebuild done → verify `kexec` in rootfs + extract `one.z`/`two.z` + sha256s → N90 VM checks (Home w/ one.z; two.z -smp 2: cpu online, timers, Home, Calculate, Shutdown, 3 starts) → N91. D112 script mends (A-393 §2) during the build. .53 pinging every 10 min (still 100% loss).

## 2026-12-29 — 18:51 PST (same run) — A-391 §3 VERIFIED: N90 kernel built with the correct patch set (0002 absent).

N90 reached the kernel: `zImage is ready`, DTB `mmp3-olpc-xo-4` concatenated into `images/zImage.mmp3-olpc-xo-4`. The build log (lines 225696–225728) names **exactly patches 0001 and 0003–0011 (10 applications)**, and **0002 (the APB-watchdog restart patch) is referenced 0 times** — confirming its removal per A-391 / errata 472630. **0012 (A-392's kexec patch) is not in this build** because N90 ran from `d5f1942` (pre-A-392); N91 will add it with CONFIG_CRASH_DUMP. Buildroot is still running (target/rootfs stage, pid 2001215). .53 still DOWN (serial cable silent, 117 B).