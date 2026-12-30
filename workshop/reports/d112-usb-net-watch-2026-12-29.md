# D112 — the bench XO-1's USB Ethernet hangs; watcher written, logic tested

**Date:** 2026-12-29 (PST) · **Task:** D112 (P1, DESK, ~1.5 h) · **Machine:** .152 (bench XO-1)
**Deliverable this run:** `tools/d112/usb-net-watch.sh` + logic test + install helper. **Not yet installed** (VM hardware test is the task's stated gate before .152).

## Update 2026-12-29 (later run) — A-393 §2 mend: reset the DEVICE, not the interface

A-393 corrected the action. Resetting the asix **interface** (`2-2:1.0`) through
`drivers/asix` just times out again; the cure that worked by hand on 12-28 is
unbind/bind of the whole **device** (`2-2`) through `drivers/usb`. The watcher now:

- **resets the device** — `echo 2-2 > …/drivers/usb/unbind ; sleep 3 ; …/bind`,
  the device derived from the interface at runtime (`${usbif%%:*}`), so the
  bus/port still need not be hardcoded;
- **keeps the name before unbinding** (`USBDEV` in the state file) — the device
  reset makes the net interface vanish, and `find_iface` alone would then never
  bring it back;
- **re-binds a vanished card** on the next tick instead of waiting forever
  (`rebind_stuck`), and **logs the no-NIC case once** until it changes (no 30 s spam);
- tests: **21/21 PASS** — T7 now asserts the *device* (`2-2`) lands in
  `drivers/usb/unbind|bind`; **T9** keeps-name; **T10** NIC-gone → re-bind.

Path forward is A-393 §2's: the smaller usb-net **VM gate** (QEMU `usb-net`,
driver name as a test variable — does the device come back after unbind+bind,
does the script re-bind; ≤30 min), **then** the .152 install (`.orig`, `xo-lock`,
one real try **only over its Wi-Fi address** + a background job that binds again
after 60 s; if .152 has no Wi-Fi up: no try). Still **not installed**.

## The question D112 asks, and the answer

D112 asks: when the bench XO-1's USB Ethernet dies, does the adapter's **register** time out first, or the **USB port**, or **power**?

**Answer: the register (MDIO/control-transfer) path times out first, while the device is still enumerated.** The asix driver's register read/write returns `-110` (ETIMEDOUT); the PHY link check then fails and the interface goes `Link Down` — but the USB device stays attached, so nothing re-probes it and the machine sits offline until a hand replugs it. It is **not** a USB-port disconnect and **not** power. Evidence (k44 capture `~/k44/152-dmesg.txt`, adapter at `1-2`):

```
[23197.801832] asix 1-2:1.0 enp0s15f5u2: Failed to read reg index 0x0001: -110
[23197.971782] asix 1-2:1.0 enp0s15f5u2: Link is Down
[80145.886750] usb 1-2: USB disconnect, device number 3      <- owner's manual replug
[80152.453422] asix 1-2:1.0 enp0s15f5u2: Link is Up - 100Mbps/Full
```

The disconnect only appears at the **replug**, ~57 000 s after the failure. Same signature on the current boot (adapter re-enumerated at `2-2`): `Failed to write reg index 0x0000: -110` → `Failed to enable software MII access` → `Link is Down` at t=37006, recovered only by a replug at t=80986.

## Is it known upstream?

Partially, and **no fix is merged as of 6.18.68/6.18.70**:
- syzbot UBSAN report in `ax88772_bind` (`drivers/net/usb/asix_devices.c:679`, `ax88772_init_mdio`) with `-71` (EPROTO) register errors.
- A separate thread proposes `__must_check` on `asix_read_cmd`/`asix_write_cmd` plus a short-read sanity check in `asix_common.c`.
- Neither confirmed merged. (Search backend was degraded this run — firecrawl refused, keyless tier served thinner results — so this is partial.)

## The cure

**unbind + bind the whole USB device from the usb bus driver** (A-347's finding — the register times out while the device is still enumerated — and the cure the owner proved with the 12-28 replug; `nmcli` alone does **not** fix it). A-393 §2 corrected this from the *interface* to the *device* — see the update above. The watcher does this automatically.

## What was built — `tools/d112/usb-net-watch.sh`

POSIX `/bin/sh`, BusyBox-safe (no bash/timeout/stat on the card). Design:

| | |
|---|---|
| **trigger** | the wired NIC **had carrier** and has now had **none for 60 s** (`DOWN_SECS`). A `-110` in the kernel log is logged as evidence, not required. |
| **action** | `echo <usbdev> > …/drivers/usb/unbind ; sleep 3 ; …/bind` — the whole **device** (`2-2`), resolved at runtime from the interface (the USB bus/port changes between boots: `1-2` in k44, `2-2` now). A-393 §2. |
| **limit** | at most `MAX_PER_HOUR=3` attempts/hour, spaced `ATTEMPT_COOLDOWN=180 s` apart. |
| **logging** | one line per decision to `/var/log/usb-net-watch.log` + syslog (tag `usb-net-watch`). |
| **scope** | **NOT for Wi-Fi** (`wlp0s15f5u1`) — only the asix-handled wired NIC is touched. |
| **no false trigger** | if the NIC never had carrier (no cable at boot), it does nothing. |

`SYSROOT`/`LOG`/`STATE` are overridable by env so the logic can be tested against a fake tree without touching hardware.

## Verification done this run

1. **Logic test — `tools/d112/test-usb-net-watch.sh`, 18/18 PASS at the time — now 21/21 after the A-393 device-reset mend (update above).** Fake sysfs tree under `/tmp`, no hardware, no root. Covers: interface discovery; healthy→no-action + `LAST_UP` recorded; had-carrier-then-down-120 s→**would act**; cable-never-up→**no false trigger**; down-30 s→**debounce**; 3 attempts in last hour→**rate-limited**; condition met under limit→**acts**, writes the right USB **device** (`2-2`) to `drivers/usb` unbind/bind (T9 keep-name + T10 re-bind added by the mend); immediately after→**cooldown suppresses** the second attempt (one TRIGGER logged).
2. **Real-machine read-only check on .152 (BusyBox).** Piped via stdin, nothing written to the card:
   - `--show` → `iface=enp0s15f5u2 driver=asix usbif=2-2:1.0 carrier=1`
   - `--dry-run` → `healthy/no-action` (state untouched). Confirms BusyBox compatibility (`readlink -f`, `awk`, `date`, `printf`) and correct discovery on the live target.

## What is NOT done (the remaining steps)

- **VM hardware test** (the task's gate): "test on a VM with a USB NIC taken away and given back." Not done this run — QEMU has no asix device model, so this needs either USB passthrough of a real adapter on smarty or a generic-USB-device stand-in. The watcher's *logic* is tested (above) and the *mechanism* (unbind/bind recovers) is A-347's proven finding; the VM test would confirm the mechanism on a real (virtual) USB device.
- **Install on .152**: helper is staged (`tools/d112/install-d112.sh`) — owner-check gate, `.orig` backups, `/usr/local/sbin/usb-net-watch` + `/etc/init.d/S91usb-net-watch`, starts the daemon, verifies with `--show`. **Not run** (VM test first). Take the lock + run owner-check before installing.
- After install: it is **dormant** until the NIC had carrier and loses it for 60 s; then it self-heals and logs one line. "Wait for the next failure" is the real-hardware proof.

## Hardware note (corrected mid-run)

`lsusb` on .152 prints the adapter as `05ac:1402 "Apple USB Ethernet Adapter"`, which first read as a hardware swap away from the ASIX. **That was wrong**: the bound driver is `asix`, dmesg names it **AX88772A**, and the MAC (`10:9a:dd:42:c6:4d`) matches the k44 capture. The `05ac:1402` label is branding on an asix-handled adapter — **D112 applies unchanged.** The interface is `enp0s15f5u2`, on **usb 2-2** this boot (`1-2` in the k44 capture) — which is why the watcher resolves the path at runtime instead of hardcoding it.

## Evidence / paths

- Watcher: `tools/d112/usb-net-watch.sh` · Test: `tools/d112/test-usb-net-watch.sh` · Install helper: `tools/d112/install-d112.sh`
- Failure history + timeline: `workshop/reports/a376-s4-dot152-xolog-2026-12-29.md` §4 (third occurrence 12-28 21:39 PST, ~12 h offline, 8-hour log gap; "D112's cure … would have kept the bench up through the night")
- Primary dmesg/log evidence: `~/k44/152-dmesg.txt`, `~/k44/152-xo-log-messages.txt` (on .152; 13 MB total)
- .152 identity: hostname `xo`, i586, kernel `6.18.70-olpcmodern` (serial deliberately not committed — pre-push guard); NICs `enp0s15f5u2` (asix, wired) + `wlp0s15f5u1` (Marvell usb8xxx, Wi-Fi — out of scope)