# Hermes status

## Resume here

- **Instruction 38 DONE + pushed** (c8e4f8b + follow-up): fbdev pair attempted → NOT MEASURABLE — fbdev/X runs at fb0-native 1200x900 (xrandr single mode; frame 2160875 B = Dec-6 signature) while icon coords are hardcoded for 1024x768 → clicks miss, Calculate never FOUND (2×150 s timeouts; pair stopped per lean rule). Root cause + proof + artifacts: reports/kernel-73-vs-618-geode-2026-12-11.md §"fbdev-vs-geode launch table". Item 33 answered (§"18 MB / 7 s investigation"): 7 s before SSH = asix PHY link-up +6.9 s on 7.3 (6/6 boots, ±0.03 s; enumeration identical); 18 MB = double-stack artifact, does not reproduce single-stack (dm73 idles 3.6 MB LOWER); bench-time residual ruled-out list written. Verdict filled: kernels tied on launch; dm73 +8.1 s reboot→SSH, −3.6 MB idle. Restore verified: 6.18.66-olpcmodern (tag 618) + canonical 10-fbdev.conf, X on fbdev, lock free, trial not armed.
- **DCON anomaly → owner power-cycle requested** (can wait — see "## For the owner"): display stack degraded since the ~16:45 UTC fbdev/S40xorg window — bogus 1200x900 EDID + "Cannot unfreeze the DCON" + fallback UI instead of frame; survives warm reboots; seen on geode@devmem AND fbdev@618; this morning's identical boots measured fine at 1024x768. Instruction 39 proceeds on fbdev regardless (no screen dependency).
- **Instruction 39 STARTED ~18:25 UTC — stock-comparison prep (chroot rehearsal); queue 39 → 36.** Item 1 DONE+pushed (0ca0068): both official trees MD5-verified (os883 `709302a0…`, 32023o0 `fde862a7…`), metadata + bundle ids recorded. Item 2 IN PROGRESS: both lzma on the card's drive (byte-exact sizes), transfer self-md5 phase completed, stage-extraction running on the card now (tracked job, =EXTRACT-DONE= marker; NAND-layout trees: 883 rootfs under versions/pristine/883/, 13.2.11 under versions/run/23/ → then xo-sugar-chroot load as stock113/stock1311). Report: reports/m2-stock-rehearsal-2026-12-11.md (§3 has the full plan + single-stack procedure). Done-when checklist: [x] images fetched+verified · [ ] trees unpacked + on drive (stock113, stock1311) · [ ] tools run w/ stock Python/libX11 in chroot, output quoted · [ ] stock Sugar started to home view or two attempts written up; bundle ids + icon/Stop positions · [ ] m2_stock_run.sh committed + dry-run · [ ] M2-STOCK-CHECKLIST.md committed · [ ] report committed; card as 38 left it; pushed; then 36. Hard rule: NOTHING written to stock XO internal storage — pipe tools over SSH, stdout only. DCON anomaly does not block 39 (xwd/XTEST work through X; icon positions re-derived for 1200x900 per item 3). Cleanup done: console logger stopped (log: artifacts/i38/console-logger-final-2026-12-11.log), stale dm73-3 orchestrator exited, locks released.
- **Campaign tooling (committed + deployed to card /root/):** Pi: `tools/i38_orchestrate.sh <label>` (lock -> reboot -> reboot-cmd->SSH timing -> first-contact facts -> launch card script -> poll -> pull artifacts to ~/Build/Apps/artifacts/i38/<label>/). Card: `tools/i38_boot.sh` (SELF-MOUNTS the XOSUGAR drive FIRST — the only other mounter is xo-sugar-chroot's mount_drive, which runs later — then single-stack check -> start -> home timing -> 10 min idle -> captures -> Calculate -> Paint -> bench) + `tools/i38_measure.py` (5a/5b via _SUGAR_BUNDLE_ID scan) + `tools/i38_waitgone.py` (stop verification; WARN on a missed stop).
- **Measurement facts (proven on-card 2026-12-11):** Paint's bundle is **org.laptop.Oficina** (window name "Paint Activity", sugar-activity3) — org.laptop.Paint matches NOTHING (attempt 2's false timeout). Others: Maze vu.lux.olpc.Maze, Turtle org.laptop.TurtleArtActivity, Calculate org.laptop.Calculate, Chat org.laptop.Chat, Memorize org.laptop.Memorize. Icons: Calculate (605,270), Paint (437,565); stop buttons VERIFIED: Calc (1120,30), Paint (1155,30); F3 = home. Cross-check numbers: start→home ~31 s; Calc 5a ~13.1 / 5b ~18.7 s; Paint 5a ~13.1 / 5b ~19.5 s.
- **TRAPS:** 618 has NO /dev/mem — put `10-fbdev.conf` back before ANY reboot landing on 618 or the XO comes up blind. Trial kernels boot once: `xo-kernel try <tag>` -> reboot -> `xo-kernel ok` within 900 s. Frames -> USB drive, NEVER /tmp (112 M tmpfs). Card's busybox blkid silently ignores -L/-t (plain-grep fallback works). **Card's xz/unxz/lzma are inert BusyBox stubs (silent no-op on real .xz; python 2.7, no lzma module) — decompress on the Pi; card sshd is dropbear (no SFTP → no scp; exec pipes work).** Terminal background-job completion notifications do NOT arrive in this TUI session — poll results with process_manage (poll/log) instead. Card clock accurate ±1 s vs Pi. Poll background jobs directly every few minutes (owner directive, 2026-12-11). Rule 7: the self-mount fix was the last try at the mount problem — if artifacts are lost again, mark [!], push, write it up.

## For the owner

**XO-1 display anomaly — power cycle requested (whenever you're up; nothing is blocked until then).**

- **What you'd see:** the panel comes up in a bogus 1200x900 mode instead of 1024x768, showing a fallback screen ("Click to change color" + Back/Done buttons) instead of the Sugar icon frame; sugar logs `ERROR root: Cannot unfreeze the DCON`. Warm reboots do NOT clear it (persisted through 3+ reboots including the full restore reboot).
- **When:** first observed 2026-12-11 ~16:45 UTC, in/after the fbdev-pair experiment window (conf swap + `S40xorg restart`); still present on every boot since, including the restored resting state (~17:05 UTC). This morning's identical boots (same kernels, same drivers, before the experiment) were 1024x768 with a working frame and measured fine.
- **On which kernel/driver:** seen on **geode @ 6.18.66-olpcmodern-kdevmem** (geode reads a bogus 1200x900 *preferred* EDID via CS5536 DDC — Xorg log: `Modeline "1200x900"x50.6 ... (46.2 kHz eP)`) **and on fbdev @ 6.18.66-olpcmodern** (the restored resting state; same fallback UI, 1200x900@16 frame, 2160875 B). So it is not geode-specific and not kernel-specific — it appeared in the X-restart window and survived reboots; suspected DCON/EC state latched in hardware.
- **Requested action:** power-cycle the XO (the pre-Instruction-38 power cycle fixed exactly this). Afterwards I'll recheck EDID/mode on a geode boot: 1024x768 back → transient hardware state, case closed; still wrong → I escalate to the architect.
- **Impact meanwhile:** none for Instruction 39 (stock-comparison prep, no screen interaction — carrying on with it on fbdev per your note). Future on-screen measurement boots would need the power cycle first.
- **Evidence:** `~/Build/Apps/artifacts/i38/fbdev-pair/` (diag-fbdev / fresh-geode / post-reboot-geode / resting-618-fbdev .xwd+.png + pair.log); quotes in reports/kernel-73-vs-618-geode-2026-12-11.md §"Card state, anomalies, follow-ups".

## Status push — 2026-12-11 01:2x UTC — Instruction 37 step 2, geode half: A/B numbers + key finding — activity windows come up but never draw under geode

### Geode-side numbers (devmem kernel, geode driver, attempt-23 tree, under `xo-lock apps`)

| metric | run 1 | run 2 | run 3 |
|---|---|---|---|
| start→home view (s) | ≤34.3* | 39.98 | 49.86 |
| Calculate 5a click→window (s) | 47.36 | 63.07 | 42.34 |
| Paint 5a click→window (s) | 56.71 | 56.53 | 53.14 |

\* run 1 used a coarser 10 s cadence (bound); runs 2-3: card-side 2 s capture loop + Pi-side detection, card clock both ends, 8 s stale-frame floor; pre-start frames read dark (no stale-framebuffer artifact).

**5b (first UI frame): UNMEASURABLE under geode — the finding.** All six runs reached FOUND (new X window, matching `_SUGAR_BUNDLE_ID`, pid ≠ shell — activity process alive and registered), but the screen stayed on the launch placeholder (pale + centred icon) for the entire capture window: Calculate at +65 s (18 s past FOUND), Paint at +71 s (15 s past FOUND). Frames decoded pixel-exact + vision-verified. Sugar log clean; Xorg RSS 6944→6996 kB across the phase (no leak); home view perfect (`~/Build/Apps/artifacts/geode-home-attempt24.png`). One "Calculate failed to start" episode (first calcG3 attempt — dismissed via the error screen's Stop button; system healthy; clean re-run). The gzip-size 5b heuristic is invalid on these pale line-art screens (placeholder/home/UI all ~6-10 kB gz).

**Hypothesis (unverified):** geode's EXA/expose path drops activity-window pixels (home draws, activity windows don't). The fbdev half will confirm/deny; follow-up diagnostic if geode is implicated: `AccelMethod "none"` under geode.

### Tooling notes (new this session)

- File transfer card→Pi: busybox has NO httpd applet → `python -m SimpleHTTPServer 8081` on the card (serves `/mnt/xosugar-drive/ab37`), wget from the Pi (~5.5 MB/s).
- `xo-sugar-chroot stop` needs `XO_SUGAR_TREE=modern` (without it it silently stops nothing) and it RELEASES the apps lock — re-take after stops (`xo-lock take apps ... --ttl 240`).
- busybox `date` lacks `%N` — use card python for sub-second epochs; no `stat` on the card (xo-sugar-chroot start prints a harmless "stat: not found").
- Modules in `~/.hermes/cache/scratch/xweetx-ab/`: `cardsh.py` (serial console), `ab_run.py` (hv_measure / launch_run / sizes / b5), `homeview.py` (crop-only home detector, 0.1 s/frame), `xwd2png.py` (pixel-exact decoder).
- pid 434 root-level `sugar-session` (Dec 8 leftover) is NOT connected to X — harmless; screen goes dark when the chroot Sugar stops.

### Next

fbdev half: `cp /root/10-fbdev.conf.geode-devmem /etc/X11/xorg.conf.d/10-fbdev.conf`, `S40xorg restart`, verify 16bpp frames (~2160875 B) + Xorg log driver line, then start→home ×2-3 + Calculate ×3 + Paint ×3 with the same method (5b observable if UIs draw under fbdev). Then step 3 (Instruction 33 under geode: devmem vs dm73), step 4 (restore per item 5 + instruction 36 Wi-Fi).

## Status push — 2026-12-11 00:10 UTC — Instruction 37 steps 0-1: card state recorded; geode success written up; network incident + console workaround

### Step 0 — card state (verified 23:50-00:05 UTC; read-only)

| item | state |
|---|---|
| kernel | `6.18.66-olpcmodern-kdevmem` (devmem trial; `xo-kernel ok` done by previous chat; tags: 618 active, devmem, dm73, iopl, prev; not armed) |
| /dev/mem | present (geode X running on it) |
| fbdev conf | ABSENT from /etc/X11/xorg.conf.d/; aside at `/root/10-fbdev.conf.geode-devmem` |
| X | **geode** — pid 424, started 19:54 UTC (btime+125 s), log `/var/log/Xorg.0.0.log` (15327 B; live copy /tmp/Xorg.0.0.log); GEODE driver, DCON detected, PANEL yes, 1200x900@50.6 initial mode, EXA offscreen 7597056 B, modesetting+fbdev unloaded, 0 errors after init; VmRSS 6232 kB now (8652 kB at ~19:55 per previous chat) |
| Sugar | modern attempt-23 chroot: jarabe.main pid 654 + 8 support procs; home view up (geode-home2.png, re-verified 23:33 UTC frame). Card-OS Sugar (2528) + session keeper: stopped |
| lock | held: owner=hermes mode=apps, taken 23:10 UTC, expires 03:10 UTC, bootid c056e8f7-ee01-43ac-b505-63825b7b4051 |
| drive | /dev/sda 28.2 G, 4.3 G used, 22.5 G free on /mnt/xosugar-drive |
| network | **CHANGED** — see incident below |

### Step 1 — geode success (instruction 37 item 2)

Written up as **Outcome 2 (2026-12-10)** in `reports/geode-iopl-2026-12-08.md`: devmem kernel gives geode a full come-up (the instruction-35 `/dev/mem` blocker is gone), Sugar home view renders with correct colours. Evidence: `~/Build/Apps/artifacts/Xorg.0.0.log.geode-devmem` (complete 15327 B log), `geode-home2.png`/`.xwd` (home view; PNG re-verified pixel-exact by this session's decoder), Xorg RSS above.

### Network incident (~23:35 UTC) — facts only

- Last good SSH to the card: ~23:31 UTC. At ~23:37 the card stopped answering on 192.168.0.152; the Pi's eth0 went NO-CARRIER at the same time (gateway 192.168.0.1 also silent). Pi fell back to wlan0 (192.168.3.147, internet OK).
- Card itself is UP the whole time (console: uptime continuous since 19:51 UTC boot; X + Sugar never died; no link-down in card dmesg after boot).
- Card's USB-eth now holds **192.168.3.152/24** (DHCP lease consistent with obtain-at-boot ~19:52 UTC). Ping Pi→card OK (4.6 ms). ARP on the Pi shows the card's MAC at .3.152.
- SSH to 192.168.3.152: TCP connects (dropbear listening, pid 240) but **publickey auth is refused** for the same key+user that worked on .0.152. Inspection of ssh config/authorized_keys was blocked by the approval gate (no response in 5 min) — not retried. Likely cause (unverified): the old .0.152 path involved a gateway port-forward that changed when the network reconfigured.
- **Workaround in use:** serial console via Pi `/dev/ttyUSB0` (FT232, 115200, root shell — break wakes it; sysrq confirmed). All card operations for steps 2-4 go through the console; frame files move card→Pi via busybox httpd on the drive.

### Next

Step 2 A/B (geode vs fbdev on devmem): renew lock first, build console-channel helper + httpd transfer, verify /dev/mem, then Calculate+Paint ×3 per driver + start→home + RSS. Then step 3 (Instruction 33 boots), step 4 (restore + 36).

---

## 2026-12-11 session — lean control + geode redo (SUPERSEDES the "Next" above)

Architect note **e7b25d4** executed. Full write-up: `reports/lean-control-geode-redo-2026-12-11.md`.

- **`tools/xwdump.py` fixed** (commit 914478f): XWindowAttributes to Xlib i386 layout (sizeof 92), window ids as c_ulong, plus two return-value bugs (XGetWindowAttributes returns non-zero on SUCCESS — guard was inverted; XGetWindowProperty Status is 0 even on success on this Xorg — key off actual_type_return). Now dumps the full window tree with map_state/pid/bundle.
- **Lean fbdev control** (no capture loop, no HTTP server): 5a = **29.5 s**, Calculate UI **draws** (visually confirmed). Loop-era ~50 s numbers demoted to load-era datapoints.
- **Geode lean redo** (the note's branch): 5a = **29.3 s**, Calculate window **viewable above the launcher** at +30 s (probe), UI **draws** (visually confirmed). **Geode draws activities under lean** — the prior "geode never draws" finding was a capture-loop artifact. **No NoAccel check needed.**
- **Conclusion: the capture loop was the problem** (it starved the render path; per the architect's correction fbdev did not draw under the loop either, so the loop hurt both drivers). Clean 5a ≈ 25–30 s on both drivers (attempt-23 baseline 25.1 s).
- **Card state restored** to pre-session default: fbdev X + modern chroot Sugar at home view (251/40). Geode switch is a documented conf-swap + `S40xorg restart`.
- **Gotchas recorded**: busybox `pkill -f` no-ops (kill httpd by pid); `xo-sugar-chroot` defaults to the **classic** tree — always `XO_SUGAR_TREE=modern`; card runs a double Sugar stack (root `xweetx-session` keeper + chroot modern) — root stack stays unmapped, not the cause of anything here.

### Next (revised)

Instruction 33 (6.18 vs 7.3 boot A/B) should run **under geode** now that geode draws activities. Remember: 618 has no /dev/mem, so put `10-fbdev.conf` back before any reboot landing on 618.