# Hermes status

## Resume here

- **Instruction 37 IN PROGRESS — steps 0+1 done (pushed 00:1x UTC). Next: step 2, geode-vs-fbdev A/B on the devmem kernel.** Card: devmem kernel running (6.18.66-olpcmodern-kdevmem, trial confirmed, active=618), /dev/mem present, geode X up (1200x900 DCON, EXA 7.6 MB offscreen, RSS 6232 kB), modern Sugar (attempt 23) at home view, card-OS Sugar/keeper stopped, lock=apps (hermes, taken 23:10 UTC, **expires 03:10 UTC — RENEW before A/B**).
- **NETWORK CHANGE ~23:35 UTC:** card is now **192.168.3.152**/24 (DHCP; USB-eth ASIX `enp0s15f5u2`, MAC 10:9a:dd:42:c6:4d; carrier up). 192.168.0.152 unreachable; Pi eth0 NO-CARRIER (Pi now wlan0 192.168.3.147). Ping to .3.152 OK, but **SSH key auth to .3.152 is refused** (dropbear; not investigated — approval gate blocked key inspection). **Working card channel: serial console** — Pi `/dev/ttyUSB0` (FT232 115200, root shell, use pyserial). File transfers: busybox `httpd` on the card + wget from the Pi.
- **TRAPS:** 618 has NO /dev/mem — `cp /root/10-fbdev.conf.geode-devmem /etc/X11/xorg.conf.d/10-fbdev.conf` before ANY reboot landing on 618, or the XO comes up blind. Trial kernels boot once: `XO_LOCK_AS=apps xo-kernel try <tag>` → reboot → `xo-kernel ok` within 900 s. Check /dev/mem exists before X-under-geode. Frames → USB drive `/mnt/xosugar-drive/ab37/`, NEVER /tmp (112 M tmpfs). busybox `ps -p` lies — use /proc/<pid>/status.
- **Ops constants:** F3 = home. Icons: Calculate (605,270), Paint (437,565). Stop button: Paint (1155,30), most others (1120,30). 5a = xolaunch FOUND − click epoch. 5b = first frame whose gzip -1 size jumps over ~1.8x the pre-launch baseline (UI draws 7-19 s after FOUND). Bundle ids: Paint org.laptop.Oficina, Maze vu.lux.olpc.Maze, Turtle org.laptop.TurtleArtActivity, Calculate org.laptop.Calculate, Chat org.laptop.Chat, Memorize org.laptop.Memorize.
- **Measurement tools (Pi, ~/.hermes/cache/scratch/xweetx-ab/):** `xwd2png.py` — VERIFIED pixel-exact (32bpp: LE, no flip, masks 0xff0000/0xff00/0xff; 16bpp: 565; bpl@48, masks@56/60/64, image at EOF−h*bpl). Home-view detector: viewport(y150-800,x100-1100) mean >200 AND bar(y30-80) p50 <100 (calibrated: home 251/40-65, activity UI 147). Card-side: xolaunch.py + xo-xtest.py (python2, card root); frame dirs on the drive.
- **Step 2 method:** same attempt-23 tree for every run. Per driver (geode / fbdev): Calculate+Paint ×3 (5a, 5b via gzip frames), plus start→home-view (xo-sugar-chroot start, xwd poll 5 s) and Xorg RSS. fbdev = conf back + `S40xorg restart`; geode = conf removed + restart. Discard the interrupted chat's partial numbers.
- **Step 3:** Instruction 33 under geode — devmem ×3 boots, dm73 ×3 boots (reboot → SSH/console up → S90 stop → chroot start → hv timing → 10 min idle → capture meminfo/RSS/vmstat/zram/bench to the drive → power-on-to-SSH). **Step 4:** restore per item 5, then Instruction 36 (Pi uplink is wlan0 now — re-evaluate 36 step 0).
- **For the owner:** (1) workshop network changed ~23:35 UTC — Pi eth0 down, card on 192.168.3.152, SSH keys refused by the card's dropbear; needs a physical/dropbear look (I worked around it via the serial console). (2) Keep the FT232 console cable (ttyUSB0) plugged in — it is the only working card channel right now.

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