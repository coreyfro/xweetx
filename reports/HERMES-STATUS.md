# Hermes status

## Resume here

- **Instruction 38 field work COMPLETE ~17:10 UTC. ACTION NEEDED FROM OWNER: power-cycle the XO** (display stack degraded — DCON anomaly below). Lean fbdev pair attempted on devmem 16:42-16:49 UTC: **NOT MEASURABLE** — root cause structural: fbdev/X runs at fb0 native **1200x900** (xrandr: the only mode; frame 2160875 B = Dec-6 signature) while the icon coordinates are hardcoded for **1024x768** → clicks miss, Calculate never FOUND (2×150 s timeouts, calc2 killed, pair stopped per lean rule). Item 33 answered: **"7 s before SSH" = asix PHY link-up +6.9 s on 7.3** (19.30/19.32/20.72 vs 26.20/26.20/26.24 s, 6/6 boots, ±0.03 s; USB enumeration identical ~2 s → delay is in 7.3's auto-negotiation path; matches the +8.1 s reboot→SSH table delta); **"18 MB" does not reproduce single-stack** (idle: dm73 uses 3.6 MB LESS — Dec-6 figure was the double-stack artifact; bench-time delta flips direction, −19..−23 MB more on 6.18, ruled out slab/anon/kstack/pgt/shmem/percpu/vmalloc/MemTotal → residual ~14-19 MB kernel-internal build difference, follow-up). **Restore verified**: running 6.18.66-olpcmodern (tag 618), active/alternate 618, trial not armed, /etc/X11/xorg.conf.d = 10-fbdev.conf (canonical, byte-identical to post-build.sh), X on fbdev, Xorg+sugar+metacity up, lock free (`xo-lock release apps` → `lock: free`). Report + Verdict filled: reports/kernel-73-vs-618-geode-2026-12-11.md. **Push pending owner approval** (SOP). After owner reply: push → Instruction 36 (wlan0 uplink, recheck step 0).
- **DCON anomaly (why the power cycle is requested):** since the fbdev/S40xorg-restart window, EVERY boot (geode-on-devmem AND the restored 618+fbdev) shows: bogus **1200x900 preferred EDID** via CS5536 DDC (`Modeline "1200x900"x50.6 ... (46.2 kHz eP)`; this morning's identical devmem+geode boots used 1024x768 and measured fine), sugar shell.log `ERROR root: Cannot unfreeze the DCON` (+ `org.freedesktop.ohm` ServiceUnknown, likely unrelated), screen shows a non-frame fallback UI ("Click to change color" + Back/Done pills) instead of the icon frame → measurement clicks find nothing. Warm reboots do NOT clear it → suspected DCON/EC state latched in hardware; the pre-Instruction-38 power cycle restored normal operation. After the power cycle: recheck EDID/mode on a geode boot (1024x768 back → transient hardware state; still wrong → escalate to architect). Evidence: `~/Build/Apps/artifacts/i38/fbdev-pair/` (pair.log, calc1/calc1-retry/calc2.txt, diag-fbdev / fresh-geode / post-reboot-geode / resting-618-fbdev .xwd+.png).
- **Card recovered 15:26 UTC (owner power-cycled). dm73 x3 COMPLETE** — medians vs 6.18: start->home 31.0 (tie), Calc 13.137/18.728 (+0.08/+0.06), Paint 13.312/19.941 (+0.10/+1.12), reboot->SSH 62.2 (**+8.1 s slower**), idle used 67588 kB (**-3.6 MB**), MemAvailable 161504 (+3.2 MB), capture-swap ~0 (tie), bench mem_used 64412 (**~20 MB lower** than 6.18 — item 33 directional). **Reset mystery RESOLVED — our own trial guard** (xo-kernel `TRIAL_TIMEOUT=900` reboots unconfirmed trial boots; verbatim "not confirmed in 900s, rebooting: Fri Dec 11 16:13:08" quoted in the report; boots 2-3 data VALID — benches finished before the guard fired; power theory withdrawn per mailbox c6ebd41). Orchestrator fixed: `xo-kernel ok` step checked unpiped + warns on failure; RULE: trial boots always pass `PRE='xo-kernel try <tag>'`. ~~Next: lean fbdev pair~~ DONE (above). Console logger stays until Instruction 38 done, then stop. BusyBox tar has no -z.
- **Instruction 38 IN PROGRESS (the v0.1 gate).** Checklist + budgets: docs/HERMES-NEXT.md "Done when"; live progress: reports/kernel-73-vs-618-geode-2026-12-11.md (per-boot raw data + attempt history). Position at 09:3x UTC 2026-12-11: devmem boot 1 redo running with the fully validated chain (attempts 0-2 root-caused + written up in the report). Next after boot 1: boots 2-3 -> push -> dm73 x3 (`xo-kernel try dm73`, then `xo-kernel ok` after SSH; verify /dev/mem + GEODE line each boot) -> lean fbdev pair on devmem (Calc x3, Paint x3) -> restore (10-fbdev.conf back, active kernel 618, lock RELEASED; quote xo-kernel status + xorg.conf.d) -> report medians + 33 item 3 (18 MB / 7 s) -> push -> Instruction 36 (Pi uplink is wlan0 — recheck step 0).
- **Card:** 192.168.3.152 — SSH key auth WORKS again (owner-confirmed; ignore the old "refused" note below). Kernel 6.18.66-olpcmodern-kdevmem, /dev/mem present, geode X up, modern Sugar attempt-23. Lock: renew before EVERY boot (`xo-lock take apps 'Instruction 38 <label>'` — the orchestrator does it pre- and post-reboot).
- **Campaign tooling (committed + deployed to card /root/):** Pi: `tools/i38_orchestrate.sh <label>` (lock -> reboot -> reboot-cmd->SSH timing -> first-contact facts -> launch card script -> poll -> pull artifacts to ~/Build/Apps/artifacts/i38/<label>/). Card: `tools/i38_boot.sh` (SELF-MOUNTS the XOSUGAR drive FIRST — the only other mounter is xo-sugar-chroot's mount_drive, which runs later — then single-stack check -> start -> home timing -> 10 min idle -> captures -> Calculate -> Paint -> bench) + `tools/i38_measure.py` (5a/5b via _SUGAR_BUNDLE_ID scan) + `tools/i38_waitgone.py` (stop verification; WARN on a missed stop).
- **Measurement facts (proven on-card 2026-12-11):** Paint's bundle is **org.laptop.Oficina** (window name "Paint Activity", sugar-activity3) — org.laptop.Paint matches NOTHING (attempt 2's false timeout). Others: Maze vu.lux.olpc.Maze, Turtle org.laptop.TurtleArtActivity, Calculate org.laptop.Calculate, Chat org.laptop.Chat, Memorize org.laptop.Memorize. Icons: Calculate (605,270), Paint (437,565); stop buttons VERIFIED: Calc (1120,30), Paint (1155,30); F3 = home. Cross-check numbers: start→home ~31 s; Calc 5a ~13.1 / 5b ~18.7 s; Paint 5a ~13.1 / 5b ~19.5 s.
- **TRAPS:** 618 has NO /dev/mem — put `10-fbdev.conf` back before ANY reboot landing on 618 or the XO comes up blind. Trial kernels boot once: `xo-kernel try <tag>` -> reboot -> `xo-kernel ok` within 900 s. Frames -> USB drive, NEVER /tmp (112 M tmpfs). Card's busybox blkid silently ignores -L/-t (plain-grep fallback works). Card clock accurate ±1 s vs Pi. Poll background jobs directly every few minutes (owner directive, 2026-12-11). Rule 7: the self-mount fix was the last try at the mount problem — if artifacts are lost again, mark [!], push, write it up.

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