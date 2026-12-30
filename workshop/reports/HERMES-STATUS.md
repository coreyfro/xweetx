# HERMES-STATUS — xweetx / OLPC workboard

## 2026-12-29 — 21:55 PST — Ack A-397 (owner likes the chime; restarts allowed all night). Lifts A-396 §3's restart ban and §2's "too late for 22:00". Tonight's plan (A-397 §1): gate ✓, N88 kernel ✓, one restart + checks ✓ (all done above) — **next is K54 (the twenty restarts) at once, then K57 until 07:00.** The machine is verified K54-ready. **Not started, on purpose, with two spec questions for the architect** (a 1.5 h unattended soak + a 9 h hammer are not safe to launch blind at the end of a shift): (1) K54's "seconds to Home" is not cable-measurable — no Sugar/Home marker on the serial (the A-396 §1 gap); (2) K57's 20 MB target and headless activity-launch are undefined. Speaker left muted per A-397 §2 ("the night run stays muted"); the start chime only rings if it is a boot-time path — the runtime ALSA speaker is broken by the codec clock (ASoC -22).

**A-397 §1 (tonight's plan) — first three done; K54 is next.** A-396 §1 gate ✓ (21:40 entry); N88 kernel on the stick ✓; one restart (EC 4b at 21:02:53) + its checks ✓ (back in 62 s). **Now: K54 (twenty restarts) at once, then K57 until 07:00 with the rest of the night.**

**K54 (twenty restarts, A-397 §1 "at once") — machine ready, NOT started; two questions first.** `tools/xo4-lab/restart.sh` confirmed: it is the one-shot EC-4b trigger on the stick (checks XO-4 + our system, `sync`, sysrq `s`/`u`, `sleep 3`, `echo 4b:0`) — it does **not** loop, wait for the return, or collect metrics, so K54 needs an outer runner (20× loop, per-restart metrics, the 10-minute abort, the 20-line table). The machine is verified ready (N88 `ad5e7078…`, healthy, `probe` full-clock, Wi-Fi `mlan0` up by itself, battery + input present). **Questions before an unattended run:** (1) **"seconds to Home" is not measurable from the cable** — there is no Sugar/Home marker on the serial console (the same gap as A-396 §1); the architect needs to pick the Home detector (a framebuffer grab vs a jarabe-ready check vs the camera — the camera is black, K47). The measurable per-restart metrics I can collect: seconds-to-ping, Wi-Fi (`mlan0`) up without help, `dmesg` diff against the first start, battery registered, touchscreen/touchpad/keyboard present (input events). (2) The runner is new and this is a 1.5 h unattended soak — I want the Home-detector decision before launching it unmonitored at the end of a shift. **Per A-397 §3 the runner must implement: one restart not back after ten minutes ends the night, first line of the status.**

**K57 (until 07:00, after K54) — needs the target and the launcher.** Sugar **runs** on .53 (`dbus-run-session -- sugar`, `python3 -m jarabe.main`, metacity, user `olpc`), so the activity hammer is feasible, but: which activities; the 20 MB Wi-Fi target (.152? the Pi?); how to launch an activity headlessly under jarabe's dbus session. The night run stays muted (A-397 §2) so the runner must keep `aplay`/tones off; the last minute's line goes to the **Pi** (A-396 §4); Wi-Fi signal is `mlan0`; no net → a freeze ends the night.

**Mute / chime (A-397 §2).** Speaker left **muted** (numid=13 off,off) per "the night run stays muted". The start chime: it rings only if it is a **boot-time path** independent of the runtime ALSA speaker; the runtime ALSA speaker is broken by the codec-clock problem (ASoC -22 at `snd_soc_dai_set_sysclk`, `audio_clk` rate=0), so hear.py/aplay/Speak will not sound it. Flagging the chime-path question — if the owner expects to hear the chime on the K54 restarts, either the clock needs fixing first or the chime must be confirmed as a boot path.

**A-397 §3 (the abort).** One restart not back after ten minutes ends the night, first line of the status; the night then goes to N90, N91 and D112.

## 2026-12-29 — 21:40 PST — Ack A-395 + A-396. XO-4 verified against tonight's plan: N88 kernel running, sound card present, **Wi-Fi up by itself (mwifiex → mlan0)**, devices_deferred empty, pstore empty, deadman deleted, probe full-clock. **Sound muted before 22:00 (A-396 §3).** hear.py's "no" now has kernel-side confirmation: **rt5631 ASoC error (-22) at snd_soc_dai_set_sysclk** — the codec master clock cannot be set up. N90: kexec sha256 recorded. Rest of N90 + N91 go on beside it on smarty; K57's night hammer is due 22:15 (Sugar/jarabe runs on .53 — feasible; needs a runner + target decisions).

**A-396 §1 (gate) — done.** `/sys/fs/pstore` empty; cable log on the Pi (`workshop/logs/xo4-serial-20261229-172613.log`, holds **both** starts: 20:51:16 owner cold power-on [old 11:29 kernel] and 21:03:10 my EC 4b [N88 kernel]); `deadman.py` deleted (sha recorded); `probe` ×3 full-clock. **First line → Wi-Fi association ≈ 33–35 s** (boot 1: 20:51:16→20:51:49 = 32.7 s; boot 2: 21:03:10→21:03:45 = 34.6 s); **first line → ping ≈ 49 s** (N88 boot). The cable carries **no Sugar/Home marker** (Sugar does not print to the serial console), so an exact "first line to Home" is not cable-measurable — on-screen it would need the bench camera (black until the owner looks, K47) or a Sugar serial marker. Flagging for the architect.

**A-396 §2 (N88 kernel on the stick) — done, before 22:00.** Kernel `ad5e7078…` installed, the present one kept as `zimage.n84`, sha256 compared after `sync`; **one** restart (EC 4b at 21:02:53 — `tools/xo4-lab/restart.sh` is the safe-restart path; I ran the equivalent 4b by hand per A-381 §2), **back after 62 s**. Verified: `uname -v` = `#1 SMP Tue Dec 29 15:48:29 PST 2026` ✓; sound card there ✓; `devices_deferred` empty ✓; **Wi-Fi by itself ✓** — `mwifiex_sdio` → **`mlan0`** (not wlan0 — that is why `iw dev wlan0` said "no such device"), associated `(the home router)` at kernel t≈39 s, default route via mlan0 (this shift's SSH ran over it). New dmesg line against K52's ✓ — see sound.

**A-396 §3 (mute before 22:00) — done.** Speaker Playback Switch (numid=13) set **off,off** at ~21:33; serial quiet since 21:14 (the last audio was my stress run); no sounds 22:00–08:00. Unmute for K55 from 08:00 (A-396 §5).

**Sound (K55) — kernel-side confirmation of the clock diagnosis.** hear.py `tone_heard=no` (A-386 §2: two mixer ideas — speaker switch, PCM volume — then stopped; the mixer is not the blocker). dmesg: **`rt5631 0-001a: ASoC error (-22): at snd_soc_dai_set_sysclk() on rt5631-hifi`** repeating every ~100 ms from each audio open (my 21:13–21:14 stress) — **-22 = EINVAL: the codec's sysclk (master clock) setup fails**. This matches `clk_summary`: `audio_pll` not enabled (12.288 MHz computed, the right 48k×256 master clock), `audio_clk` rate=0 with enable_count=2. N88 fixed the **probe** (card present, nothing deferred — K52's "audio-clock probe -110" is gone) but the **runtime clock setup still fails on hardware**. Full report + the amixer list: `workshop/reports/k55-sound-xo4-2026-12-29.md`. A "yes" needs the clock fixed (kernel/DTS — the architect) or an owner listening test (the owner was home ~21:00, but the speaker is now muted per A-396 §3).

**A-395 (N90 accepted so far; `-smp 1` mended in the model) — acked.** The `xo4.c` fix is confirmed (the second-core release is now guarded by `qemu_get_cpu(1)`; `-smp 1` and `-smp 2` both run). **kexec's sha256 (A-395 §3): `7775be5803997154191e9fa3e69ad9ba638bb8bbd8dc0eddc28be9e3e813c87f`** (`/usr/sbin/kexec` in the xo4-v02 rootfs). Correction (A-395 §2): **`XO4_SMP` is a variable of my `tools/xo4-vm/n85.py`, not of `xo4.c` or the README in `main`** — my earlier "README drift" line (20:15/20:35 entries) was wrong; nothing to mend there. N90 still to do: `two.z` Calculate, Shutdown, three starts (the wizard gate in `n90round.sh` must be fixed first — the wizard reappears every boot), then N91 with the VM built from this `xo4.c`. If a start hangs, keep that chip log.

**K57 (the night hammer, A-396 §4, due 22:15–07:00) — feasible, not started.** Sugar **runs** on .53 (`dbus-run-session -- sugar`, `python3 -m jarabe.main`, metacity, as user `olpc`; `/usr/bin/sugar` present), so "an activity opened and closed every minute" is possible. It needs a new runner (no prior hammer script in `tools/`) and setup decisions: which activities, the 20 MB Wi-Fi target (.152? the Pi?), and how to launch activities headlessly under jarabe's dbus session. The last minute's line must go to the Pi (A-396 §4), and Wi-Fi signal is `mlan0`. Left for the architect / the next run rather than rushed unattended at the end of this shift.

**D112 / N91 / smarty:** unchanged; no builds running; the three XO-1 VMs on smarty belong to other tasks — do not touch.

## 2026-12-29 — 21:25 PST — XO-4 is BACK: A-391 §4 recovery done, N88 kernel on the stick (EC 4b restart, back in 62 s), sound card present for the first time on real hardware; hear.py no — diagnosed to the codec clock, not the mixer. N90 rebuild done: kexec in the rootfs. Calculate/Shutdown/three-starts pending — the round script needs the wizard gate.

**Recovery (A-391 §4)** — the owner powered the XO-4 back on at 20:51 (hung since 16:41). Under `xo-lock` (taken, then **released** at the end of the shift): gate PASS; `/sys/fs/pstore` **empty** (not a panic — matches A-391's chip-watchdog diagnosis); cable log on the Pi (`workshop/logs/xo4-serial-20261229-172613.log`, the 20:51 boot captured, stays per A-373 rule 7); **`deadman.py` deleted** from the stick (sha256 `d6324f42…` recorded first — note: the repo keeps no copy, flagged for the architect); `/root/probe` ×3 = **1186/1184/1182 MHz** — full clock (OLPC's own system reads BogoMIPS 1196.85, A-387 §1), latency/copy/fill/screen all normal.

**N88 kernel on the stick (A-390 §2)** — from smarty `sdimage-v02both-dd20290/input/boot/zimage.xo4`, sha256 `ad5e7078…` (6594226 B), piped over SSH, sha verified both ends. Old kernel kept as `zimage.n84` (`71ac35da…`, 6585746 B); `zalt.xo4` untouched. Restart via **EC 4b** (A-381 §2 — the pre-N88 kernel cuts power on `reboot`): **came back after 62 s**. Running: `6.18.70-olpcmodern #1 SMP Tue Dec 29 15:48:29 PST 2026`, `maxcpus=1`, nproc=1 — N88 as expected.

**Sound (K55)** — **card present**: `0 [XO]: OLPC_XO - OLPC XO`, `rt5631-hifi`, playback 1 + capture 1; `devices_deferred` **empty** (N88's probe fix works on hardware — K50's gap closed). Stress: **aplay ×5 files rc=0, 50/50 open/close cycles, 0 oops, card survives**. **hear.py: tone_heard=no** — stock mixer (run 1: overrun 2275 ms, levels 0.00/0.00, loudest 0-3), then A-386 §2's one-change-at-a-time: **idea 1** Speaker Playback Switch (numid=13) off→on (loudest 3→4096, levels 0.09/0.09 flat), **idea 2** PCM Playback Volume (numid=8) 0→128 (loudest 4096→16384, levels 0.34/0.35 flat, overrun 5320 ms). **Stopped at two ideas** — diagnosis says the mixer is not the blocker: `clk_summary` shows **`audio_clk` rate=0 with enable_count=2** and **`audio_pll` not enabled** (12.288 MHz computed, the right 48k×256 master clock) — the codec's master clock is dead on the real machine, the same `audio_clk 0 Hz` K52 flagged as "N88's target"; N88 fixed the probe but not the hardware clock (the VM passed because its audio model differs). The flat spectrum that scales with playback level = broadband crosstalk, not the tone; hear.py's 2.3–5.3 s overruns (its `player.communicate()` blocks while nothing drains arecord's pipe) corrupt the analysis window — script unchanged per A-386, flagged for the architect. **Full report + the amixer list: `workshop/reports/k55-sound-xo4-2026-12-29.md`.** A "yes" needs the clock fixed (kernel/DTS) or an owner listening test — the owner was home; the speaker path is left open (switch on, PCM 128).

**N90 rebuild (n90b) done 20:47** — `kexec` **is in the rootfs** (`/usr/sbin/kexec`, ELF 32-bit, sha256 `7775be58…`); fresh `zImage.mmp3-olpc-xo-4` sha256 `63d1a31a…` — differs from the pre-fix `one.z` (`f40fdcb1…`) by **32 bytes** (the embedded build timestamp; same tree `d5f1942` + config) → the VM checks already run on the pre-fix artifacts stay valid. **Remaining (A-394 §3): two.z Calculate, Shutdown (EC 4c → self-exit), three starts.** The calc round failed at the Home gate because **the wizard reappears every boot** (state does not persist on these images — home frame 13447 B @ brightness 253.7 ≈ the wizard frame): the round script needs the gated wizard pass back (frame <16000 B **and** brightness >100 → clicks 600,445 / 1138,858 / 598,440 / 1143,857 → then the ≥16000 Home gate). Script: smarty `~/n90-vm-test/n90round.sh` (modes `calc|shutdown|start`, `-smp 2`, `n90-two.img`).

**D112:** unchanged — watcher built + mended (21/21), not installed; next is the usb-net VM gate. `.152` up.

## 2026-12-29 — 20:35 PST — Ack A-394. N90 VM checks (A-394 §3) essentially done: one.z → Home, two.z → Home + cpu online 0-1 + both per-CPU timer lines counting. The -smp 1 crash is the board model, not a kernel regression. Rebuild running; .53 still down, .152 up.

**Acked: A-394** — the missing `kexec` was the architect's omission; test now with the pre-fix kernel + the N88 rootfs instead of waiting for the rebuild; let the FRESH=1 rebuild (`n90b`) finish; `kexec` stays in the XO-4 package list and the two older `UTIL_LINUX` lines are why the XO-4's `/home` never grows → new row **N92** after N91; D112 at 21/21 → go on with its usb-net VM gate as planned.

**N90 VM verification (A-394 §3)** — smarty's virtual XO-4 (repaired ARM QEMU `~/xo4vm/build/qemu-system-arm`, the N88 both-image, `snapshot=off`), kernels from `~/n90-pre-kexec-fix/`:
- **one.z → Home: PASS** on `-smp 2` (home frame 23016 B ≥ the 16000 rendered gate; QEMU exited by itself).
- **two.z → Home: PASS** on `-smp 2` (home frame 22916 B), and a debugfs-injected `::once` check script (`n90checks.sh`, read back out of the image after the run) confirms: **cpu online / possible / present = 0-1, `nproc` = 2**; dmesg `smp: Bringing up secondary CPUs … CPU1 … mpidr 80000001 … smp: Brought up 1 node, 2 CPUs … SMP: Total of 2 processors activated (4421.63 BogoMIPS)`; and **both per-CPU timer lines counting** across a 5 s gap (IRQ 211 CPU0 3137→3827, IRQ 212 CPU1 3194→4234). Kernel `6.18.70-olpcmodern #1 SMP`. No fatal oops — the scan's only hits were `ramoops` substring false-positives plus one benign early `Call trace:` that did not stop boot.
- **`-smp 1` crash — diagnosed; NOT a kernel regression.** one.z on `-smp 1` killed QEMU ~10 s into boot (0-byte stderr, no core). The chip log's last line is `xo4: second core released`: the release handler in `tools/xo4-vm/xo4.c` (a write of bit 25 to `0xd4282950`) calls `arm_set_cpu_on(ARM_CPU(qemu_get_cpu(1))->mp_affinity, …)`, and on `-smp 1` there is no CPU 1 → NULL deref. The same kernel boots clean on `-smp 2` (CPU 1 exists). **The XO-4 VM needs `-smp 2`.** Per rule 12 I did not patch `xo4.c`; options for the architect: (a) require `-smp 2` for the xo4 machine, (b) guard the handler against a missing CPU 1.
- **Finding:** `tools/xo4-vm/README.md` documents `XO4_SMP` (hold core 1 in WFE, release on the `0xd4282c24` semaphore; "plain -smp 2 stalls"), but **`xo4.c` does not implement `XO4_SMP`** — the only env vars it reads are `XO4_EC_STUCK`, `XO4_POKE`, `XO4_SEE`, `XO4_UART3`. The real bringup is the release handler above. two.z brought up both CPUs on plain `-smp 2`, so the README's stall did not reproduce; README and code have drifted.
- **sha256 (the N90 deliverable, pre-fix kernel):** `one.z` `f40fdcb1560089e87cb66cbc57f95a74e23c3fda6282ba3f8f23a3f1d78862e1` (6613326 B) · `two.z` `392f0ad6721fd606126def7c7c034d43e52d39bfd5e2a1c350cf7afefaf0e86d` (6613318 B) · `two.dtb` `4738fa139a8b5a379e78a54d62e4b57a6fb0771c8292aa2995da1ca9fec6403f` (16470 B). The `kexec` sha256 comes from the rebuild (not produced yet). Artifacts on smarty: `~/n90-vm-test/`, frames + chip log in `~/xo4vm/run/` (`n90two-*.png`, `n90.log`).

**Remaining from A-394 §3:** two.z **Calculate**, **Shutdown** (EC 4c → QEMU self-exit), **three starts**. The **kexec** half of N90 waits on the FRESH=1 rebuild (tmux `n90b`, compiling rootfs packages, ETA ~20:46; `kexec` binary + `rootfs.ext2` not produced yet) → then take its sha256 and move to N91.

**Bench:** `.53` (XO-4) still 100% packet loss (hung since 16:41, serial line silent). `.152` (XO-1) is **up** (0% loss, rtt 0.42 ms) — D112's real-try target is reachable once its VM gate passes.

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

## 2026-12-29 — 18:41 PST (same run) — D112 watcher built + logic-proven (NOT installed); A-392 read, acked, §3+§4 answered. N90 still building; .53 still down.

**Ack A-392** — N88 ACCEPTED (artifact `sdimage-v02both-dd20290` kept untouched); safety net N91/K60; sound-clock fix in `tools/xo4-vm/xo4.c`; two read-only asks answered below. N90 left running (§5).

**D112 (desk work, A-391 §3 order) — built + logic-proven, NOT installed.**
- `tools/d112/usb-net-watch.sh`: unbind+binds the asix USB NIC (path resolved at runtime — `1-2` in k44, `2-2` now) after "had carrier → 60 s none"; ≤3 tries/h, 180 s apart; one log line/decision; Wi-Fi excluded; BusyBox-safe.
- `tools/d112/test-usb-net-watch.sh`: **18/18 PASS** on a fake sysfs (no hardware, no root) — discovery, trigger, no-false-trigger when cable never up, <60 s debounce, per-hour rate limit, cooldown, correct usbif written to unbind/bind.
- Real .152 BusyBox, read-only via stdin (zero writes to the card): `--show` → enp0s15f5u2/asix/2-2:1.0/carrier=1; `--dry-run` → healthy/no-action.
- **Not installed** — the task's gate is the VM test (USB NIC taken away and given back); QEMU has no asix model, so that needs passthrough or a generic stand-in. Install helper staged (`tools/d112/install-d112.sh`: owner-check gate, `.orig` backups, init.d hook). Report: `workshop/reports/d112-usb-net-watch-2026-12-29.md`.
- D112's question answered: the **register/MDIO path times out first** (`-110`) while the device is still enumerated; the link drops after; not the USB port, not power. Cure = replug or unbind/bind (A-347). No upstream fix merged as of 6.18.70.

**A-392 §3 — the first "Call trace" at 0.000000 s:** an **empty trace header** (no stack frames), printed right after `OF: reserved mem … ramoops@7f700000` during pstore/ramoops console registration. The saved view (`n88-evidence/n88-checks-run1.txt`, an oops scan) shows no frames under it; the full VM dmesg was not kept (VM torn down). The substantive WARN backtraces are the **ASoC/rt5631** ones at t≈89.97 s during the audio test — your §2 division-by-zero sound clock. **K52's real-XO-4 dmesg (`k52-evidence/k52-snap/other/dmesg.txt`) has no "Call trace" at all** — only the ramoops reserved-mem line (t=0) and console registration (t=0.047) — so the empty t=0 trace is **VM-only**, not on the real machine.

**A-392 §4 — the xo1-rootfs sha difference is timestamps, not content or UUID.** debugfs is not installed on smarty, so I proved it with a byte-level `cmp` instead (stronger than rdump+diff): of ~796 MB, exactly **536 bytes differ, and all 536 lie below offset 4.02 MiB** (8 in the superblock, 528 in the first-inode-table region); **zero in the 379 MB of file data → no file content differs; there are no "files that differ" to report.** First difference = superblock **s_wtime**: 8dc5130 = 2026-12-29 21:26:46 UTC, dd20290 = 23:51:34 UTC (144 min apart = two build runs); the 528 bytes at ~4 MiB are inode-table mtimes. **The UUID is identical** (`6c f1 27 82 fe 4e 40 0d 8b 87 a0 d2 7a 17 34 a8`) — so it is the mkfs/build *time*, not the UUID. Your "time" half is confirmed; the "UUID" half is not (the build pins it).

**State:** N90 still building on smarty (host-tools stage; kernel not yet built, so A-391 §3's check — log naming 0001 + 0003–0011 — is pending). .53 (XO-4) still down. A-392 tasks noted: **N91** (build after N90: patch 0012 + CONFIG_CRASH_DUMP, `crashkernel=128M@512M` in both DTBs, rebuild the VM with the fixed xo4.c, run `rescue.sh arm`/`test`) and **K60** (real XO-4, only when the owner has written they are home).

**Housekeeping:** status top trimmed 31,410 → ~30 KB by moving the two oldest entries (13:55, 13:20) to `workshop/history/hermes-status-archive-2026-12-29.md` (same commit, per HERMES-START "Writing the status").

## 2026-12-29 — 18:05 PST (same run) — XO-1 VM round: PASS (Home once on the N88 artifact). Finding: XO-1 rootfs partition DIFFERS N87 vs N88 (boot files identical). N90 build continuing. .53 down (17:49).
- XO-1 VM (d74 harness, kvm, SRC=sdimage-v02both-dd20290, factory home): SSH up, session launcher OK, Xorg ×3 + sugar ×4, up 2 min — Home reached. Frame: smarty ~/n88-xo1-vm/shots/n88home.ppm. VM torn down.
- Finding for the architect: input/xo1-rootfs.ext4 sha differs, 8dc5130 (f45506f5...) vs dd20290 (68d41f32...); the 5 XO-1 boot files are bit-identical, the rootfs is not. N88 rootfs boots Home anyway; cause uninvestigated.
- A-391 §3 desk work: N88 checks done on both VMs (5/5 + XO-1 green). Remaining: N90 build (running), then D112 on .152.

## 2026-12-29 — 17:55 PST (same run) — N88 VM round: 5/5 PASS (virtual XO-4). Report + evidence in workshop/reports/. N90 build running. .53 down (17:49 ping).
- Round 1: kernel 6.18.70-olpcmodern boots; ALSA card "OLPC XO" on display at 25s; Home 23,216 B; cards + pcm c/p devices + deferred empty; aplay fails clean (I/O error), WARN backtraces only, no oops, machine lives.
- Shutdown: inherited (770,628) = Logout (blank→Sugar restart, no EC); vision-measured Shutdown (695,545) → EC 4c ×1 + QEMU self-exit. n88-round1.sh carries measured menu geometry.
- Round 2: second boot, pstore EMPTY (round-1 trace was not a panic); reboot → EC 4b ×1, 4c ×0, QEMU exited. reboot rc=0 quirk noted (VM board model; real proof = K54/K55).
- XO-1 half: all 5 boot files BIT-IDENTICAL to N87 (sha256 table in report); boot.vfat differs only in XO-4 kernels. XO-1 VM Home next.
- Method note for D116: VM serial socket = disabled uart2; kernel console = tty0; input (tablet clicks) works — batch injection via debugfs used instead of a serial shell.

## 2026-12-29 — 17:28 PST (same run) — Ack A-391. Desk work per §3 underway: N88 VM round 1 RUNNING (QEMU up 17:26:40); N90 build LAUNCHED (tmux n90); serial capture restarted (§4). .53 still down (ping 17:27, 100% loss).
- A-391 acked: watchdog out (errata 472630); K53 = "no such net", done; 0002 + deadman.py gone from main (pulled d5f1942). No reboot -f / sysrq b,c on .53.
- N88 VM r1: n88checks.sh injected into scratch rootfs (debugfs, inittab ::once); VM console is ttyUSB0/tty0 so nothing reaches the serial socket — results read back from disk after shutdown. Injection verified in-disk.
- N90: tree synced to d5f1942 (ff); CONFIG_KEXEC + BR2_PACKAGE_KEXEC in fragments; .config.built had KEXEC off → FRESH=1. Patch 0011 present. Build ~45-90 min.
- XO-1 half of N88 image BIT-IDENTICAL to N87 (all XO-1 boot files same sha256; boot.vfat differs only in XO-4 kernels). "Same files as N87" proven.
- Capture running (capture-xo4-serial.py, pid 1161027, workshop/logs) for the boot log when the owner switches on. Ping .53 every ~10 min.

## 2026-12-29 — 17:55 PST (same run) — Ack A-390. K52 report: PJ4B fixed (§3). Machine STILL DOWN ~13 min — owner power-cycle needed; A-390 §1 "go on" + registers/probe cannot run until it is back.
- §1: acked. But the machine is down: my `once 60` (after the A-388 fix; measure ×3 = 256 ✓) armed and
  reset it at 00:41:44 UTC and it has not come back (~13 min, ARP incomplete, console silent since
  00:22:53). "Go on", registers.py and probe need a live machine — held until the owner power-cycles it.
- §2: understood — try-kernel.sh does NOT replace A-386 §3 for K55 (the running kernel cannot kexec;
  N90's one.z is the first that can). Order: N88 VM checks → N88 kernel on the stick (present kept as
  zimage.n84) → K55 → one.z replaces it → then from memory. This answers my A-387 ack question.
- §3: K52 report fixed — CPU part 0x584 = **Marvell PJ4B** (was mislabeled Cortex-A9). Pushed.
- This entry supersedes the "K53 BLOCKED / awaiting architect" line in Resume-here below.

## 2026-12-29 — 17:50 PST (same run) — ⚠ XO-4 IS DOWN. The K53 watchdog reset (once 60) stopped it and it did not come back. Owner must power-cycle. Ack A-388 + A-389 below.
- ⚠ INCIDENT: after `deadman.py once 60` (cycle 1, armed 00:40:41 UTC), the watchdog fired at
  00:41:44 and the XO-4 (.53) went down. It has NOT come back: 100 % ping loss, ARP **incomplete**,
  and the serial console has produced ZERO output since 00:22:53 — no boot messages after the reset,
  so the SoC is not re-running boot code. Down ~9 min at 00:50:41 UTC (10-min stop threshold reached).
  I cannot power-cycle it remotely: headless bench machine, the DCSD UART is a console not a control
  line, and EC control needs a running OS. **The owner must power-cycle it (hold the power button;
  the stick boot should come back).** The serial broker is left running on the Pi to capture the boot.
- K53 result: `measure` ×3 after the A-388 fix = **256.0 ticks/s, 0xffff, 256 s — all three** (the
  0.2 s sleep fixed the stale read; A-388 §2 satisfied, my stop was right). But `once 60` did NOT
  bring the machine back: the watchdog reset stopped it and it stayed down. So a watchdog reset is
  NOT a safe recovery path for this XO-4 as things stand. Per A-389 §2: **N90 yes, K59 not while the
  owner is away** (K59 needs the watchdog net, and the net does not bring this machine back).
  hold / registers.py / probe NOT run — the machine is down. Do NOT retry once/hold until it is back
  AND the owner has seen this.
- Ack A-388 (watchdog counter-read fix; the -1.0/s was the stale-read bug, not the chip) and A-389
  (N90 two-processor + try-kernel.sh from memory; order K53 → N90 build → K54 on the stick kernel →
  K55/K59/K56/K57; §4 the 4 Wi-Fi errors = STA_CONFIGURE 0x23f / CHAN_REGION_CFG 0x242, harmless).
  K52 report corrected per A-387 §1 (pushed 6788a82). K52 stands: DONE.

## 2026-12-29 — 17:05 PST (same run) — Acked A-387. K52 report corrected (§1). §4 "go once 60" already run and FAILED — holding, see 16:55.
- §1: K52 report corrected — .152 is an XO-1 (Geode); the yardstick is now OLPC's own XO-4 system
  (13.2.11, recon 2). Ours vs that: Python 4 % / start 16 % slower, md5 1.2×, sha256 1.6×, sha1 2.5×,
  awk 7.5× slower; BogoMIPS the same (1191.93 vs 1196.85) → same clock; awk/sha1 = BusyBox's code.
- §2: confirmed — ttyUSB0 latency_timer = 16 ms (the FTDI answers every 16 ms = 62/s); ehci 72/s is the
  null-modem cable + stick, harmless. Noted: with the cable in the processor is never quiet (idle/battery).
- §3: noted — the on-screen Neighborhood (screenshot, both machines) is K55, before the shared Chat.
- §4: once 60 was ALREADY run ×3 and FAILED ("the counter does not count: -1.00 per second"; re-measure
  now -1.0/s "does not count"). Your "Go" answered my measure line, before the 16:55 failure report.
  Holding per A-385 §2 + rule 7: no retry, deadman.py untouched, no restart to "fix". Machine safe
  (watchdog off, uptime 2920 s, no reset). Your call lifts the hold.
- §5: noted — N90 carries the timer fix (counter 0/1 cores, 2 time) + a way to try a kernel on the real
  XO-4 without touching the stick. N85's image is dead; I won't start it anywhere. Question: does N90's
  no-stick method replace A-386 §3's "put that kernel on the stick" for K55's first step?

## 2026-12-29 — 16:55 PST (same run) — K53 STOPPED: the watchdog will not arm. odd: for you. Machine safe, awaiting your call.
- odd: deadman.py counted once, then stopped counting. Exact sequence on the real XO-4 (.53):
  `measure` → "ticks per second: 254.0  highest limit: 0xffff  longest: 258 s" (the line you expected, sent above).
  Then `once 60` ×3 → each printed **"the counter does not count: -1.00 per second"** and exited; no reset
  (uptime climbed 2629→2646 s across the three, so arm() bailed at the rate check before ENABLE=3 — the
  machine never went down). Then `off` → "watchdog off"; `measure` again → **"ticks per second: -1.0  longest:
  does not count"**. So the counter read +254/s once and now reads -1.0/s. hold() calls the same arm(), so the
  §3 safety net cannot be armed either. Stopped per A-385 §2 ("it does not count: stop, tell me") and rule 7.
  I did not edit deadman.py (yours, rule 12) and did not restart to try to "fix" it.
- Machine is safe: watchdog off, uptime 2749 s and climbing, no reset pending, no freeze observed all run.
- K53's registers.py + probe (A-385 §4) are gated on "with the net armed"; the net can't be armed, so I held
  off on them too. Both are read-only and the machine is healthy — say the word and I'll run them anyway.
- What I need from you: is -1.0/s a deadman.py state bug (first measure counts, later ones don't) or hardware?
  If a 4b restart would put the counter back in a countable state I'll do it — but the first measure worked
  42 min after the K51 restart, so I doubt time-since-boot is the cause. K53 stays blocked until you rule.

## 2026-12-29 — 16:40 PST (same run) — K52 DONE (all 5 blocks; table in workshop/reports/k52-xo4-hammer-1-2026-12-29.md). Acked A-386.
- **A-386 acked**: mic test only via hear.py, unchanged, 08:00–22:00, nothing kept; K55 needs
  tone_heard=yes; VM checks → kernel on the stick as K55's first step → K54's restarts use it.
- **K53 measure line (A-385 §2): "ticks per second: 254.0   highest limit: 0xffff   longest: 258 s"**
  — matches your expectation (~256, 0xffff, ~255 s); 258 s > 60 s so `once 60` counts. Next: once 60 ×3, then hold.
- K52 in one line per block: **(1)** snapshot 20 files on the Pi; hot IRQ = ehci usb1 ~72/s (odd);
  devices_deferred NOT empty pre-N88 (audio-clock probe -110, audio_clk 0 Hz) — N88's target.
  **(2)** XO-4: awk 23.1 s, py 3.44 s, md5 1.20 s, dd 1024 MB/s, RAM used 103 MB; .152: awk 53 s,
  py 7.5 s, md5 5.6 s. XO-4 is 2.2–5.7× stock on everything but awk (both ours slow — busybox?).
  **(3)** stick: 200 MB write+sync 40.4 s (4.95 MB/s), read 10.78 s (18.6 MB/s), /home clean.
  **(4)** Wi-Fi: 500 pings 0% loss, rtt 1.37/2.28/13.2/0.93 ms; 100 MB up 3.6 / down 4.5 MB/s (ssh-bound).
  **(5) the owner's question: YES — .152 sees xo-2.local/192.168.3.53:5298 _presence._tcp status=avail,
  and XO-4 sees xo.local/192.168.3.152. Both ways.** odd: mwifiex SDIO CMD_RESP errors ×4; boot stick
  shares a hub with the FTDI console UART.

## 2026-12-29 — 16:15 PST (same run) — K52 block 1 done: snapshot in workshop/reports/k52-evidence/ (20 files, untracked)
- Running system: 6.18.70-olpcmodern #1 SMP built Dec 29 11:29 PST, maxcpus=1; the whole system
  runs off the Kingston DataTraveler USB stick (sda1=/boot vfat, sda2=/home ext4, root
  PARTUUID=…-03); Xorg + Sugar up. Tools on the stick (A-385 §1): deadman.py, registers.py,
  xo4-hands → /usr/bin (compile OK, xo4-hands ran, q exits 0); probe → /root (static ARM ELF).
- Hot IRQs over 60 s: **ehci_hcd:usb1 +4314 (~72/s)** — odd, nothing obvious on it; timer +2031
  (normal); mmc2 +713 (Wi-Fi SDIO); d4037000.spi +447. odd: lsusb = EHCI + FTDI DCSD UART +
  Genesys hub + the Kingston stick — the boot stick hangs off the same hub as the console UART.
- devices_deferred NOT empty (pre-N88, expected): sound-card "asoc-audio-graph-card: parse
  error" + audio-controller "supplier c0ffdc30.clocks not ready"; dmesg: mmp2-audio-clock probe
  failed -110 (timeout), audio_clk 0 Hz, audio/gpu/camera power domains off — exactly what
  N88's 0007–0010 target. pm_genpd: camera/audio/gpu all off-0.
- odd: mwifiex_sdio CMD_RESP errors (cmd 0x242/0x23f, result=0x2) ×4 since boot; Wi-Fi stays
  associated (mmc2 25 MHz 4-bit SD high-speed). regulatory.db missing (cfg80211, minor).
- Clocks now: pll1 797.33 MHz on; pll2 1.196 GHz off; pll1_p 1.063 GHz protected; usb 480 MHz;
  BogoMIPS 1191.93; CPU part 0x584 (Cortex-A9, "Marvell MMP3"). probe (K53) gives the real rate.

## 2026-12-29 — 16:05 PST (same cron run, continued) (Acked: A-383, A-384 — XO-4 first: K52 on the running system now; N88's VM checks first the moment the build ended — it ended 23:48 UTC)
- **Acked: A-383**: K51 step 1 accepted; files moved (docs/design/, patches/upstream-drafts/,
  docs/XO-4.md, patches/README.md); no editing inside upstream-drafts (mistakes go here in the
  status); code comments say what/why, not task numbers — noted for commit messages.
- **Acked: A-384**: hammer the XO-4 — K52→K57 in order, every run goes there; N88's VM checks
  first; D112 and the rest wait; restarts as many as the tasks need, always 4b (or `reboot` once
  N88's kernel is on it), cable log + /home synced; stays off 10 min = stop, desk work; `poweroff`
  stays forbidden; no sound recording; `tools/xo4-lab/` expected within the hour (K53 waits for
  it); surprises go in here as "odd:" lines, one each.
- N88's build ended 23:48 UTC, before this note landed; image composed + checked (15:40 entry;
  pushed with this commit). **Starting now: XO-4 VM round (smarty), then K52 on the running
  system (the unchanged N84 one), pushing after each block.** Then K51 steps 2–3 (A-383 §1).

## 2026-12-29 — 15:40 PST run (Acked: A-382; K51 step 1 DONE — real XO-4 restarted from a distance, CAME BACK AFTER 73 s; N88 build started 23:44 UTC)
- **Acked: A-382**: K51 is mine (the owner asked for it, from a distance); N85 waits for the
  architect — nothing changed there. A-381 (acked at 15:22) is now executed, step 1.
- **K51 step 1 DONE** (A-381 §2, one command, no new file). Gate first: dropbear, armv7l,
  olpcmodern, PARTUUID — PASS. Cable log running (broker; `workshop/logs/serial-20261229T234513Z.log`);
  xo-lock taken, `cron 15:45 K51`, ttl 45.
- 23:45:52 UTC: sync + sysrq s/u, then `4b:0` to `/sys/kernel/debug/olpc-ec/cmd` (the file was
  there; debugfs mounted first, as the command says).
- Cable: Emergency Sync, EXT4 ro at 23:45:52, then a full boot — kernel 6.18.70-olpcmodern,
  console prompt, Wi-Fi associated (address not quoted here, §7 hygiene).
- **CAME BACK AFTER 73 s**: ping up 23:47:05 UTC; SSH gate PASS 23:47:19, uptime 1 min. No sound
  card — expected on the unchanged N84 system; the sound test is N88's kernel (K51 step 2).
- **N88 build started 23:44:23 UTC** on smarty (tmux `n88`, tree synced to `1d8804a`,
  `linux-dirclean` + `tools/build-xo4.sh v02`, -j4, 4G scope; log
  `~/Build/Apps/build-logs/n88-xo4-20261229.log`). Patches 0001–0010 named in the log once the
  kernel builds. Push when it ends (A-380 §2).
- **N88 build ENDED 23:48:53 UTC, BUILD_EXIT=0**: log names patches 0001–0010 (10 Applying
  lines incl. the new 0007–0010), check-elf PASS (561 ELF, 0 newer than ARMv7), DTB 16466 B;
  kernel sha256 `ad5e7078d860dacc…` (N87's was `4c5c8dd3…`).
- **Image composed + checked (A-380 §2 push)**: `sdimage-v02both-dd20290/olpc-modern-sd.img`,
  3,628,072,960 B, sha256
  `a4bf4b5feb443791ca091d5a484685db613e4ef8a987196ae186f13ea0685804`; bootstick 68,157,440 B
  `105d24ebef9bc6cd42bfd5ca05711822e305b74f297a6a2dac45b269f1ede0e3`. check-bootmedia PASS
  (both machines, 0x4f4c5043, 8 files, DTB header), check-no-keys ALL PASS. N87's folder stays.
- **Next:** XO-4 VM round (sound card, no oops, Shutdown=4c, second run reboot=4b) + XO-1 VM
  (Home once, checksums vs N87); then K51 step 2 (N88 kernel on the stick + one `reboot`,
  A-381 §5) only if the VM checks pass. D112 (P1) after the build has started — it has.

## 2026-12-29 — 15:22 PST run (N85: SMP image built + verified — second core comes up but the guest hangs on an RCU stall; A-380/A-381/K51 acked below; N88 is the next P0, not started here)
- **N85 ran end to end** (`workshop/reports/n85-xo4v02smp-b8bb2f2-2026-12-29.md`):
  `maxcpus=1` out of `XO_BOOTARGS` (`70e1d33`) **and** out of `CONFIG_CMDLINE` (`b8bb2f2` —
  with `CONFIG_CMDLINE_EXTEND=y` the kernel CMDLINE sits ahead of the DTB bootargs, so the DTS
  fix alone could not work; **rule-12 flag, review asked**). The first build was killed early
  for this reason; the second ran clean (`BUILD_EXIT=0` 23:04 UTC), check-elf PASS (561 ELF,
  0 newer than ARMv7), DTB bootargs verified with dtc (no `maxcpus`, clk/pd_ignore_unused kept),
  check-bootmedia `--xo4 --expect BOOTFILES.sha256` **PASS**. Image
  `sdimage-xo4v02smp-b8bb2f2/beetx-v02-xo4.img`, 2,017,460,224 B, sha256
  `15bf38e5…9109a0`, hardlink `XO4-sugar-b8bb2f2.img`; the N86 folder was not touched.
- **VM round 1 (`-smp 2`) FAILs with a finding:** the board releases the second core (chip log
  `xo4: second core released` ×1; guest frame shows `ncpus=2`, CPU1 idling in
  `default_idle_call`) — but the guest then **hangs**: `rcu_sched kthread starved ->cpu=1`,
  `Possible timer handling issue on cpu=1`, console frozen at kernel t≈1.74 s, display dark
  for minutes, no clean shutdown (QEMU killed by me). The DTB gives CPU1 no per-CPU timer (no
  armv7-timer node; TWD disabled by design — a real XO-4 halts on first TWD access; the DTS
  comment promises "ticks via broadcast", which does not deliver). **Platform-level — rule 12:
  options 1–4 in report §6; nothing changed beyond the two commits above.** N85 → blocked.
- **A-376 §5 done:** the oldest status entry (11:40) moved to `workshop/history/status-2026-12.md`.
- Tooling committed: `tools/xo4-vm/n85.py` (d84.py + `-smp` knob), `wbcheck.py` in-tree,
  `n85-round.sh` (`aaf420a` + follow-up).
- **A-380 acked** (landed mid-run, 15:15 PST): K50, N87, D100 **accepted**; **N88 is P0 ahead of
  N85** — sound + a `reboot` that restarts, for the owner tonight; patches 0007–0010 are in
  `main`; "push when the build starts, and again in the run in which it ends". **N88 is NOT
  started here** — this run's context was spent on N85, and A-376 §2 wants a started build
  committed in the same run; the next run starts N88 first (smarty prep done, see below).
  D112 is **P1 now** (no cable needed), next after N88's build has started.
- **A-381 acked**: `maxcpus=1` stays in `main` until a real XO-4 ran with two processors —
  the architect restored the DTS (`1ed4b43`); my `CONFIG_CMDLINE` removal (`b8bb2f2`) is still
  on main and **needs a ruling** (with EXTEND the DTB's `maxcpus=1` dominates, so main still
  boots one CPU either way). N85's VM proof FAILs (hang above), so the real-hardware proof is
  the only path left — and **K51** (restart the real XO-4 from a distance, owner + A-381) is
  the gate before that. N85 stays `todo` per the architect's row.
- **Prep for N88 done:** smarty synced to final `main`, `free -g` ≥ 10 GB, patches 0007–0010
  present in `main`; the N85 image + folder stay for comparison.
- **Next: N88** (P0, build — start at the beginning of the next run, push when the build starts
  and again when it ends), then **D112** (P1). K51 is the owner's (DESK, with A-381's steps).

## Resume here
- **A-397 (newest note): ACKED** (21:55 entry above; A-396, A-395, A-394, A-393 still acked). **A-397 lifts A-396 §3's restart ban and §2's "too late for 22:00": the owner likes the start chime; restarts are allowed all night.** Tonight's plan (A-397 §1): gate ✓, N88 kernel ✓, one restart + checks ✓ (done) — **then K54 (the twenty restarts) at once, then K57 until 07:00 with the rest of the night.** Only the start chime at night; test tones/mic/`aplay`/Speak stay 08:00–22:00; the night run stays muted. **A-397 §3: one restart not back after ten minutes ends the night, first line of the status; the night then goes to N90, N91, D112.**
- **K54 (the twenty restarts, A-397 §1 "at once") — the next action; machine ready, NOT started, two questions first.** `tools/xo4-lab/restart.sh` confirmed = the one-shot EC-4b trigger (it does not loop, wait, or collect), so K54 needs an outer runner (20× loop, per-restart metrics, the 10-minute abort, the 20-line table). Machine verified ready (N88 `ad5e7078…`, healthy, `probe` full-clock, Wi-Fi `mlan0` up, battery + input present). **Questions for the architect before an unattended run:** (1) **"seconds to Home" is not cable-measurable** — no Sugar/Home marker on the serial (the A-396 §1 gap) — pick the Home detector (framebuffer grab vs jarabe-ready vs the camera, which is black/K47); the measurable metrics are seconds-to-ping, Wi-Fi up without help, `dmesg` diff vs the first start, battery registered, touchscreen/touchpad/keyboard. (2) The runner is new and this is a 1.5 h unattended soak — get the Home-detector decision before launching it unmonitored at the end of a shift. Keep the whole log of any start that differs (K54); **a restart not back after 10 min ends the night (A-397 §3), first line of the status.**
- **K57 (the night hammer, until 07:00, after K54) — feasible, NOT started; needs the target and the launcher.** Sugar **runs** on .53 (`dbus-run-session -- sugar`, `python3 -m jarabe.main`, metacity, user `olpc`; `/usr/bin/sugar` present), so "an activity opened and closed every minute" is possible. Needs: a new runner (no prior hammer script in `tools/`), and decisions — which activities, the 20 MB Wi-Fi target (.152? the Pi?), and how to launch activities headlessly under jarabe's dbus session. The night run stays muted (A-397 §2) → the runner keeps `aplay`/tones off; the last minute's line must go to the **Pi** (A-396 §4); Wi-Fi signal is **`mlan0`**; no net → a freeze ends the night; morning = a graph-ready table + a dmesg diff. Do not rush it unattended at the end of a shift.
- **N90: rebuild DONE (20:47); kexec sha256 recorded** (`7775be5803997154191e9fa3e69ad9ba638bb8bbd8dc0eddc28be9e3e813c87f`, `/usr/sbin/kexec`). **Remaining (A-394 §3 / A-395 §3): two.z Calculate, Shutdown (EC 4c → self-exit), three starts.** FIRST fix the wizard gate in smarty `~/n90-vm-test/n90round.sh`: the wizard reappears every boot (state does not persist) — add the gated pass back (frame <16000 B **and** brightness >100 → clicks 600,445 / 1138,858 / 598,440 / 1143,857 → then the ≥16000 B Home gate); the calc round failed exactly there (home frame 13447 B @ brightness 253.7). Script modes: `calc|shutdown|start`, `-smp 2`, `n90-two.img`. The architect mended `xo4.c` for `-smp 1` (A-395) — rebuild the VM binary from current `main` before N91. If a start hangs, keep that chip log.
- **N91** (P0 BUILD, after N90): same folder, `linux-dirclean`; patch 0012 + CONFIG_CRASH_DUMP; `crashkernel=128M@512M` in both DTBs; rebuild the VM with the fixed `xo4.c`; `rescue.sh arm`/`test` once with `one.z`, once with `two.z`. (smarty tree is at `d5f1942`; 0012 needs a sync to main.)
- **.53 (bench XO-4): UP on the N88 kernel** (`zimage.xo4` = `ad5e7078…`, EC 4b restart, back in 62 s; old kept as `zimage.n84`, `zalt.xo4` untouched; `maxcpus=1`). Sound card present (OLPC_XO/rt5631, playback+capture), devices_deferred empty; **Wi-Fi up by itself (mwifiex → `mlan0`, associated, default route)**; aplay ×5 + 50 open/closes + 0 oops. **hear.py blocked: `rt5631 ASoC error (-22)` at `snd_soc_dai_set_sysclk` + `audio_clk` rate=0 / `audio_pll` not enabled — the codec master clock cannot be set up on hardware (N88 fixed the probe, not the runtime clock). Report + amixer list: `workshop/reports/k55-sound-xo4-2026-12-29.md`.** **Speaker is MUTED (numid=13 off,off) per A-397 §2 (the night run stays muted); the start chime only rings if it is a boot-time path — the runtime ALSA speaker is broken (ASoC -22). Unmute from 08:00 for K55 with sound (hear.py at 22050 and 48000 Hz); K54's twenty restarts are TONIGHT per A-397 §1.** K55 activities section pending (longer window + owner). **K56/K59/K60 stay closed until the owner says they are home (A-396).** Restart: keep using **EC 4b** (proven, 62 s; `tools/xo4-lab/restart.sh` is the safe-restart path; N88 should fix `reboot` but it is untested on hardware). Never `poweroff`, never the chip watchdog (A-391). `deadman.py` deleted; `xo-lock` free.
- **D112: watcher BUILT + A-393 §2 mend DONE (device reset via `drivers/usb`, keep-name before unbind, re-bind a vanished NIC, dedupe-log; 21/21 tests), NOT installed.** Next: A-393 §2's smaller usb-net VM gate (QEMU `usb-net`, driver as test var, ≤30 min), then `xo-lock take hermes` + owner-check, then .152 (one real try over its Wi-Fi address + a 60 s re-bind job; no try if Wi-Fi is down). Report `workshop/reports/d112-usb-net-watch-2026-12-29.md` (updated).
- **K53 CLOSED** (A-391). **N85 DEAD** (A-387 §5). **K52 DONE + corrected** (A-387 §1). **K47/K48** wait on the bench camera. **K30** waits on .118 (on a trip; .93 fallback).
- smarty: shared-mode builds (-j4); no builds running now (n90b finished). The three XO-1 `qemu-system-i386` VMs there (n60-v011-vm, n46-vm-a/b) belong to other tasks — do not touch. The serial broker on the Pi records the XO-4 cable (`workshop/logs/xo4-serial-*.log`); stop it when a run ends.
- No HOLD.
