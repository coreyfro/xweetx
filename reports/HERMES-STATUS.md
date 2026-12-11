# Hermes status

## Resume here

- **Instruction 37 IN PROGRESS — step 2 geode half DONE (pushed 01:2x UTC). Next: step 2 fbdev half, then step 3, step 4.** Card: devmem kernel (6.18.66-olpcmodern-kdevmem), geode X up, modern Sugar (attempt 23) at home view, lock=apps (re-took 00:52 UTC, **expires ~04:52 UTC — renew at the fbdev phase**). **GEODE FINDING: activity windows are created (xolaunch FOUND ×6) but the UI never draws — launch placeholder on screen for the whole capture window; 5b unmeasurable under geode.** Geode numbers: start→home ≤34.3/39.98/49.86 s; Calculate 5a 47.4/63.1/42.3 s; Paint 5a 56.7/56.5/53.1 s; Xorg RSS 6944→6996 kB. Details + hypothesis in the 01:2x section and the geode-report addendum.
- **NETWORK CHANGE ~23:35 UTC:** card is now **192.168.3.152**/24 (DHCP; USB-eth ASIX `enp0s15f5u2`, MAC 10:9a:dd:42:c6:4d; carrier up). 192.168.0.152 unreachable; Pi eth0 NO-CARRIER (Pi now wlan0 192.168.3.147). Ping to .3.152 OK, but **SSH key auth to .3.152 is refused** (dropbear; not investigated — approval gate blocked key inspection). **Working card channel: serial console** — Pi `/dev/ttyUSB0` (FT232 115200, root shell, use pyserial). File transfers: busybox `httpd` on the card + wget from the Pi.
- **TRAPS:** 618 has NO /dev/mem — `cp /root/10-fbdev.conf.geode-devmem /etc/X11/xorg.conf.d/10-fbdev.conf` before ANY reboot landing on 618, or the XO comes up blind. Trial kernels boot once: `XO_LOCK_AS=apps xo-kernel try <tag>` → reboot → `xo-kernel ok` within 900 s. Check /dev/mem exists before X-under-geode. Frames → USB drive `/mnt/xosugar-drive/ab37/`, NEVER /tmp (112 M tmpfs). busybox `ps -p` lies — use /proc/<pid>/status.
- **Ops constants:** F3 = home. Icons: Calculate (605,270), Paint (437,565). Stop button: Paint (1155,30), most others (1120,30). 5a = xolaunch FOUND − click epoch. 5b = first frame whose gzip -1 size jumps over ~1.8x the pre-launch baseline (UI draws 7-19 s after FOUND). Bundle ids: Paint org.laptop.Oficina, Maze vu.lux.olpc.Maze, Turtle org.laptop.TurtleArtActivity, Calculate org.laptop.Calculate, Chat org.laptop.Chat, Memorize org.laptop.Memorize.
- **Measurement tools (Pi, ~/.hermes/cache/scratch/xweetx-ab/):** `xwd2png.py` — VERIFIED pixel-exact (32bpp: LE, no flip, masks 0xff0000/0xff00/0xff; 16bpp: 565; bpl@48, masks@56/60/64, image at EOF−h*bpl). Home-view detector: viewport(y150-800,x100-1100) mean >200 AND bar(y30-80) p50 <100 (calibrated: home 251/40-65, activity UI 147). Card-side: xolaunch.py + xo-xtest.py (python2, card root); frame dirs on the drive.
- **Step 2 method:** same attempt-23 tree for every run. Per driver (geode / fbdev): Calculate+Paint ×3 (5a, 5b via gzip frames), plus start→home-view (xo-sugar-chroot start, xwd poll 5 s) and Xorg RSS. fbdev = conf back + `S40xorg restart`; geode = conf removed + restart. Discard the interrupted chat's partial numbers.
- **Step 3:** Instruction 33 under geode — devmem ×3 boots, dm73 ×3 boots (reboot → SSH/console up → S90 stop → chroot start → hv timing → 10 min idle → capture meminfo/RSS/vmstat/zram/bench to the drive → power-on-to-SSH). **Step 4:** restore per item 5, then Instruction 36 (Pi uplink is wlan0 now — re-evaluate 36 step 0).
- **For the owner:** (1) workshop network changed ~23:35 UTC — Pi eth0 down, card on 192.168.3.152, SSH keys refused by the card's dropbear; needs a physical/dropbear look (I worked around it via the serial console). (2) Keep the FT232 console cable (ttyUSB0) plugged in — it is the only working card channel right now.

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