# Hermes status archive — 2026-12-29

Entries moved out of HERMES-STATUS.md at 08:37 PST (the file reached the 30 KB cap).

## 2026-12-28 — 20:50 PST run (N60 item 8 COMPLETE; A-355 + A-356 acked; smarty cleanup verified)
- Item 8 COMPLETE: Logout (740,550) hover-verified -> old zygote 241 + jarabe 249 GONE, new zygote 2573 +
  jarabe 2582; xweetx-session 214 persists (214->214); new session at Home. A-355 re-check: Calculate from
  List view (83,89) -> "zygote hit, child pid 3034", CHILD_PPID=2573 (NEW zygote) = hit from the new one, closed.
- A-356 acked: owner cleaned smarty, /home 74G -> 244G free (75%); full builds allowed again; floor stays 40G.
  Read-only check (deleted nothing): 6 of 8 meant-gone GONE; ~/xo/linux-7.4.dec24-patched + linux-7.4-dirty-
  20261224T132553Z STILL PRESENT (flagged, not deleted). Keepers WHOLE: release-v0.1-upload sha256 5/5 OK;
  release-v0.1.1-upload (nested in release-v0.1.1/) sha256 6/6 OK; sdimage-v02chat x2 (2.0G .img each),
  xo1-v02chat, xo1-v02next, sdimage-v02next present with images. du ~/xo/buildroot/output in the report.
- Baseline flag: old dbus peripherals orphaned at logout (ppid 1), new session duplicated them; old core exited.
- VM up (3759759, :2241, no reboot). Nothing deleted, no locks, no card writes.
- Next: item 9 (v0.1.1 baseline, copy image first, never boot release-v0.1.1/), then item 3 (share, two fresh
  homes), then N60 + N82 done. Full builds allowed again (A-356).
<!-- trimmed by the 2026-12-29 18:00 PST D112 run: oldest entries moved out to keep the status top under 30 KB (HERMES-START: Writing the status) -->
## 2026-12-29 — 13:55 PST run (N87 DONE — one card for both XOs built, all checks PASS, Home + Shutdown on each VM, home-folder interop proven; N87 → done)
- **N87 built + verified:** `scripts/mk-v02-both-sdimage.sh` (8dc5130) composed the XO-1 half (`xo1-v02next`, ALL kernels) +
  XO-4 half (N86) per the architect's `genimage-sd.cfg`, unchanged. Image `olpc-modern-sd.img` **3,628,072,960 B**, sha256
  `85ca3b0f…48bb`; own folder `sdimage-v02both-8dc5130/` (no-overwrite guard verified). Build EXIT=0, log `n87-both-20261229.log`.
- **Checks:** `check-bootmedia` PASS (both machines' kernels; signature 0x4f4c5043; 8 boot files + checksums + DTB header);
  `check-no-keys` PASS; MBR parsed independently (4 partitions sum to the image exactly). **Fits a 4 GB card** (~355 MiB spare).
- **VM rounds — the same image file on both machines:** XO-1 VM (D74, seeded home): Home confirmed (vision) + poweroff (guest
  halted; no ACPI power-off on this machine type — noted honestly). Virtual XO-4 (`n87-round.sh`, snapshot=off): Home confirmed
  (23,174 B frame, vision-verified) → OwnerIcon → menu → Shutdown at the **measured (683,546)** → **EC 4c ×1 + QEMU self-exited**.
  Round 1's GATE-FAIL was my own threshold (this image's Home renders ~23 KB, not N86's 33.7 KB) — corrected, no false PASS. The
  driver's stale (770,628) missed this menu anchor; manual completion = the N86 round-7 path. Click-map correction in the report.
- **Home-folder interop — "does Sugar mind?" NO.** XO-1 VM re-run with the home folder the XO-4 used (`n87-home-run2.ext4`):
  boots straight to Home with the XO-4's profile (colour preserved), no wizard. Report:
  `workshop/reports/n87-v02both-8dc5130-2026-12-29.md`. N87 → done.
- **Next per A-375:** N85 (needs N86's acceptance — N86 is `ask` with the igmp question) → N67's proof → N82 → N81.
  D100's .152 card run is unblocked now that N87 is done (it waits on the owner-check + lock and the dark camera).

## 2026-12-29 — 13:20 PST run (Acked: A-372, A-373, A-374, A-375, 78979ad, 0e74ca9, e6aa93e; N86 built + verified by the 11:57 run but never committed — evidence re-verified, report committed; N86 → ask)
- **Recovery:** the previous run finished N86 (image built ~11:57, all image checks PASS, VM round 7 boot → Home → shutdown PASS) and
  wrote the report, but stopped before commit/push — the report sat untracked. This run re-verified the evidence and committed it.
- **Re-verified on smarty:** `sha256sum -c` OK (`0b2b1016…c77`, 2,017,460,224 B); hard link `XO4-sugar-808a862.img` same inode 122859150,
  links=2; built `.config` has `CONFIG_IP_MULTICAST=y` + `CONFIG_LOG_BUF_SHIFT=18`; build log ends PASS (561 ELF, 0 newer than ARMv7).
- **N86 → ask, one question for the architect:** the only checklist item without runtime evidence is `/proc/net/igmp` — the virtual
  XO-4 has no keyboard path. Static evidence (config=y, igmp.c registers it unconditionally, VM booted clean to Home) is in the report
  with two rule-12 options. Accept the static evidence, or add an input path to the `xo4.c` board model?
- **A-374 §3 archive:** all 14 status entries are 12-28/12-29 — nothing older than the two-day window, so nothing moved. The file is
  37.9 KB: the window itself is over the 30 KB cap; the cutoff is the architect's call.
- **e6aa93e acked (owner's goal — keep the XO relevant in the Linux kernel):** N81 → P1 (7.3 on both XOs, after N86 + N85); D120 added
  (our kernel fixes, ready for the owner to send upstream). Both wait on N86's acceptance.
- **.152:** UP, dropbear, system ours (xo-up.py 13:15). K47/K48 still wait on the dark camera. K50 waits on its address note.
- **A-375 acked (arrived mid-run, during my rebase):** §2 answered — N86 was built 11:57 but its report was never committed; this push
  (eb5a2cb) carries it. Order noted: N86 → **N87** → N85 → N67's proof → N82 → N81. §3 noted: never two of our sticks in one XO-4
  (same partition ids) — applies to K50. **Next: N87 (one card for both XOs, owner asked)** — its XO-4 half is the N86 image, which
  the igmp question does not change (that is a QEMU board-model matter, not the image). D100's .152 card run waits behind N87.


<!-- trimmed by the 2026-12-29 18:41 PST D112/A-392 run: oldest entry moved out to keep the status top under 30 KB -->
## 2026-12-29 — 14:05 PST run (Acked: A-376, A-377, A-378, A-379; N86 ACCEPTED → N85 unblocked; S01growhome answered per A-376 §3; status trimmed per A-376 §5; K50 next, reading only)
- **A-376 acked:** N86 accepted — the static igmp evidence is enough, no input path
  needed for the board model; K50 reads `/proc/net/igmp` on real hardware.
  `sdimage-xo4v02-808a862/` = the owner's next image: untouched, unrenamed. §2 lesson
  taken: finished builds get committed in the same run — N87's report went in minutes
  after its last check, this run. §5: this file trimmed to the newest six entries; the
  rest moved to `workshop/history/status-2026-12.md`.
- **A-376 §3 answered (S01growhome vs partition 4):** YES on the XO-1 — home (p4) is the
  LAST partition on this combined layout, so a first XO-1 boot grows p4 + its ext4 online
  when ≥512 MiB is free beyond it (once per card, A-152; p1/p2/p3 + disk signature
  untouched). NO on the XO-4 — the uname gate exits first. On the owner's 4 GB card the
  free space (~355 MiB) is below the threshold → nothing changes there. The script's
  closing line was wrong: corrected (build-time echo only; the image is unaffected).
  Full answer: N87 report addendum.
- **A-377/A-378 acked:** the owner's `reboot` switches the real XO-4 OFF (EC power cycle
  0x4b; the watchdog would only come after 5 s). **The agent does no reboot, no poweroff,
  no kernel swap** — nobody can switch it on during the day. A-377 §3 (restart-works
  proof) falls.
- **A-379 acked:** the owner left the XO-4 running and tried it — agent's SSH key is on
  it; the address = the newest line of agent's `~/.ssh/known_hosts`. **K50 now, reading
  only**; CABLE_ON/CABLE_HOST into tools/xo-up.py; first short result in status after
  20 min, then the rest.
- **N86's board status is `done`** (the architect changed it; the 13:55 entry's "ask"
  line is superseded — the igmp question is answered by A-376 §1). **N85 is unblocked**
  (its only dep was N86); N81 needs N86 + N85.
- **Next:** K50 (P0, reading only) → .152's messages* saved + uptime + the 02:04
  question (A-376 §4) → D100 → N85.


## 2026-12-29 — 14:50 PST run (A-376 §4 DONE + D100 DONE — .152's xo-log saved+verified, 02:04 answered; card run: Calculate 8.67 s, Write 10.85 s READY→MAPPED; no new notes)
- **A-376 §4 done** (`workshop/reports/a376-s4-dot152-xolog-2026-12-29.md`): all five `.152`
  xo-logs saved to the Pi (untracked, §7), sha256-verified; up since Dec 28 19:22 UTC, one boot.
- **02:04 answered:** 02:04 UTC = routine avahi noise. 02:04 PST = log silent: the asix Ethernet
  failed 21:39 PST 12-28 (**D112's bug, third occurrence**), Wi-Fi link-local only, chronyd lost
  all sources, the cable left .152 01:55 PST (now on the XO-4); replugged 09:52 PST → back since.
- **D100 done** (`workshop/reports/d100-card-run-2026-12-29.md`): card run on .152, zygote 0.3-a268 —
  Calculate 8.67 s, Write 10.85 s READY→MAPPED, both inside the ~15 s; x11=0 dbus=0; largest: own
  ctor ~4 s both, Write imports 2.49 s, icon-theme ~0.9 s, datastore-write ~0.4 s (waiting).
  Options in report §5 (rule 12: nothing changed). Board → done, archived.
- Status trimmed per A-376 §5: 10:20 entry → history (newest six kept).
- **Next: N85** (XO-4 SMP image — A-375 order): DTS edit + smarty build + VM proof. Not started
  this run on purpose: 1.5–3 h job, A-376 §2 wants the commit in the same run — next run starts it fresh.

## 2026-12-29 — 14:25 PST (K50 DONE — real XO-4 looked at, reading only: it runs N84 (682999d); battery full+stable, Wi-Fi good (0% loss, 3.4 MB/s copies), six input devices, sound broken at probe, announces itself as xo-2; /proc/net/igmp absent — N84 predates IP_MULTICAST; K50 → done)
- **K50 done, reading only** (A-379): the machine is **192.168.3.53** (resolved from
  the newest known_hosts line by HMAC scan; `xo-2.local`). Gate PASS (dropbear,
  armv7l, 6.18.70-olpcmodern built 11:29, PARTUUID=4f4c5043-03). **The image is N84
  (`682999d`)** — the stick's zimage.xo4 (71ac35da…) matches the N84 folder exactly,
  not N86 (4c5c8dd3…); the boot set is XO-4-only → not the combined N87 card either.
- **Results** (report `workshop/reports/k50-xo4-realhw-2026-12-29.md`, raw dmesg on
  the Pi untracked per §7): battery full+stable across three readings 10 min apart
  (100%, 6.79 V, health Good, error 0, AC online; status-field flip and a current_now
  glitch noted as driver quirks); Wi-Fi connected since t=25.9 s, -56 dBm @ 5805 MHz,
  **100 pings 0% loss (avg 2.5 ms)**, **20 MB copies 3.44/3.47 MB/s both ways**
  (byte-identical; /tmp is tmpfs); "Flush failed"=0, "timeout in STATE"=0; **all six
  input devices registered** (touchscreen + touchpad included); **sound broken**
  (audio-clock probe -110 + graph-card parse error → no card registered); RTC correct;
  MemAvailable 1.91 GB with Sugar running; **the XO-4 announces itself** (xo-2.local,
  _presence, status=avail); _clique: 0 services; time-to-Home not recorded (unknown);
  CPU temp unknown (no hwmon), battery zone 22.7 °C.
- **A-376 §1 answered on real hardware:** `/proc/net/igmp` **does not exist** — the
  stick runs N84, whose kernel predates CONFIG_IP_MULTICAST (added 3b6bcaa for N86).
  Whether the file appears under N86 is unverified; that needs a stick swap (owner's
  call — A-374 §1 keeps 682999d on the stick for now).
- **Five findings for the architect** (rule 12, nothing done): sound probe failure;
  regulatory.db missing from the image; battery-driver reporting quirks; mwifiex
  CMD_RESP refusals (4 in 13 min, non-fatal, link held); `maxcpus=1` in the cmdline.
- **CABLE_HOST = "192.168.3.53" set in tools/xo-up.py** (A-379 §1). Cable: listening
  only, no typing. No reboot, no poweroff, no kernel swap (A-378). The only writes:
  two 20 MB test files in the stick's /tmp (RAM), removed after.
- **Trim per A-376 §5:** newest six entries kept; 09:00 and older moved to
  `workshop/history/status-2026-12.md`.

---
Entries moved out of HERMES-STATUS.md at 22:36 PST (the file reached the 30 KB cap again).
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

## 2026-12-29 — 17:55 PST (same run) — Ack A-390. K52 report: PJ4B fixed (§3). Machine STILL DOWN ~13 min — owner power-cycle needed; A-390 §1 "go on" + registers/probe cannot run until it is back.
- §1: acked. But the machine is down: my `once 60` (after the A-388 fix; measure ×3 = 256 ✓) armed and
  reset it at 00:41:44 UTC and it has not come back (~13 min, ARP incomplete, console silent since
  00:22:53). "Go on", registers.py and probe need a live machine — held until the owner power-cycles it.
- §2: understood — try-kernel.sh does NOT replace A-386 §3 for K55 (the running kernel cannot kexec;
  N90's one.z is the first that can). Order: N88 VM checks → N88 kernel on the stick (present kept as
  zimage.n84) → K55 → one.z replaces it → then from memory. This answers my A-387 ack question.
- §3: K52 report fixed — CPU part 0x584 = **Marvell PJ4B** (was mislabeled Cortex-A9). Pushed.
- This entry supersedes the "K53 BLOCKED / awaiting architect" line in Resume-here below.

## 2026-12-29 — 17:28 PST (same run) — Ack A-391. Desk work per §3 underway: N88 VM round 1 RUNNING (QEMU up 17:26:40); N90 build LAUNCHED (tmux n90); serial capture restarted (§4). .53 still down (ping 17:27, 100% loss).
- A-391 acked: watchdog out (errata 472630); K53 = "no such net", done; 0002 + deadman.py gone from main (pulled d5f1942). No reboot -f / sysrq b,c on .53.
- N88 VM r1: n88checks.sh injected into scratch rootfs (debugfs, inittab ::once); VM console is ttyUSB0/tty0 so nothing reaches the serial socket — results read back from disk after shutdown. Injection verified in-disk.
- N90: tree synced to d5f1942 (ff); CONFIG_KEXEC + BR2_PACKAGE_KEXEC in fragments; .config.built had KEXEC off → FRESH=1. Patch 0011 present. Build ~45-90 min.
- XO-1 half of N88 image BIT-IDENTICAL to N87 (all XO-1 boot files same sha256; boot.vfat differs only in XO-4 kernels). "Same files as N87" proven.
- Capture running (capture-xo4-serial.py, pid 1161027, workshop/logs) for the boot log when the owner switches on. Ping .53 every ~10 min.

## 2026-12-29 — 17:55 PST (same run) — N88 VM round: 5/5 PASS (virtual XO-4). Report + evidence in workshop/reports/. N90 build running. .53 down (17:49 ping).
- Round 1: kernel 6.18.70-olpcmodern boots; ALSA card "OLPC XO" on display at 25s; Home 23,216 B; cards + pcm c/p devices + deferred empty; aplay fails clean (I/O error), WARN backtraces only, no oops, machine lives.
- Shutdown: inherited (770,628) = Logout (blank→Sugar restart, no EC); vision-measured Shutdown (695,545) → EC 4c ×1 + QEMU self-exit. n88-round1.sh carries measured menu geometry.
- Round 2: second boot, pstore EMPTY (round-1 trace was not a panic); reboot → EC 4b ×1, 4c ×0, QEMU exited. reboot rc=0 quirk noted (VM board model; real proof = K54/K55).
- XO-1 half: all 5 boot files BIT-IDENTICAL to N87 (sha256 table in report); boot.vfat differs only in XO-4 kernels. XO-1 VM Home next.
- Method note for D116: VM serial socket = disabled uart2; kernel console = tty0; input (tablet clicks) works — batch injection via debugfs used instead of a serial shell.

## 2026-12-29 — 18:05 PST (same run) — XO-1 VM round: PASS (Home once on the N88 artifact). Finding: XO-1 rootfs partition DIFFERS N87 vs N88 (boot files identical). N90 build continuing. .53 down (17:49).
- XO-1 VM (d74 harness, kvm, SRC=sdimage-v02both-dd20290, factory home): SSH up, session launcher OK, Xorg ×3 + sugar ×4, up 2 min — Home reached. Frame: smarty ~/n88-xo1-vm/shots/n88home.ppm. VM torn down.
- Finding for the architect: input/xo1-rootfs.ext4 sha differs, 8dc5130 (f45506f5...) vs dd20290 (68d41f32...); the 5 XO-1 boot files are bit-identical, the rootfs is not. N88 rootfs boots Home anyway; cause uninvestigated.
- A-391 §3 desk work: N88 checks done on both VMs (5/5 + XO-1 green). Remaining: N90 build (running), then D112 on .152.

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
