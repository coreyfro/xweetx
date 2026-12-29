# HERMES-STATUS — xweetx / OLPC workboard

## 2026-12-29 — 05:50 PST run (Acked: A-366; D116 DONE per the card's escape clause — input cannot reach the virtual XO-4; question for the architect)
- git pull: up to date (13d595c). HERMES-NEXT changed since the 03:55 run: A-366 (acked below). HERMES-START unchanged since 04a8c12.
- **Recovery (A-313):** the previous run hit the 150-iteration cap at 05:47 with D116 finished but uncommitted (.hermes-live stale,
  no turn running). Took over its half-done work: report + evidence committed; driver d116.py recovered from smarty (sha256 786b4ed2… both ends).
- **D116 DONE — the card's escape clause, exactly:** the VM boots to the wizard's colour step (picture looked at: "Click to change color:",
  cursor, Back/Next; three screenshots identical md5 over 7+ min), but the kernel log shows NO USB HID devices — only the storage stick
  (usb 1-1, device 2). Report: d116-virtual-xo4-session-2026-12-29.md; evidence: d116-evidence-20261229/.
- Why input cannot arrive (report findings 2–3): the xo4 board's chipidea controller has ONE high-speed port and the disk owns it ("no
  free ports"); QEMU's usb-hub carries a full-speed descriptor and the speed mismatch is FATAL (exit 1), so a hub cannot multiply the
  port; HMP sendkey reaches no keyboard device. Tablet and kbd each attach clean alone — it is the port count, not the devices.
- **Question for the architect (rule 12, none taken):** how should input reach the virtual XO-4 — (1) a second or full-speed USB port in
  xo4.c (board identity is proof-relevant), (2) rebuild QEMU with a high-speed-capable usb-hub (drifts the recorded build), (3) stay
  without input, (4) SD boot frees the USB port for ONE HID device. All four, with the evidence, in the report's options section.
- Also: QMP system_powerdown at the wizard was accepted ({'return': {}}) but the guest did not power off (no EC 4c in the chip log) — noted, not chased.
- Loose end for the next run: sugar-zygote.mk (05eef7a) references workshop/reports/d26-zygote-proof-c-client-2026-12-29.md, which does
  not exist yet (not on smarty either) — the D26 re-proof must write it (toolchain, flags, sha256) or the reference must be fixed.
- Nothing else touched: no card work (.152 silent; the cable is on the XO-4 per A-362), no /dev/ttyUSB0, no builds, no locks, nothing
  deleted. smarty: D116's VM stopped; the 2 GB image copy in ~/xo4vm/run/ is scratch, safe to delete (A-366 §1); the three old VMs
  untouched; an orphan `tee /root/xo4.log` (3.3 h, root, not mine) left alone.
- Next: N67's rest — D26 nine-activity re-proof on a VM (harness adapted and committed 05eef7a/13d595c: SUGAR_ZYGOTE_NO_GTK=1, restart
  path is native-hardware only), then K42 when .152 + K43 allow. No HOLD.

## 2026-12-29 — 03:55 PST run (Acked: A-364, A-365; D114 DONE — N83's image boots to Sugar's first-boot wizard on the virtual XO-4)
- git pull: up to date (b27c57e); no new mailbox notes since A-364 (acked 03:20); both workshop files unchanged.
- **D114 DONE — the whole chain works on the virtual XO-4**: firmware → kernel → rootfs → Xorg → Sugar. The
  image booted from USB (snapshot=on, saved copy untouched, sha re-verified 0409ce93...0cbb) and reached
  Sugar's first-boot intro wizard (colour step, A-93), stable 90→300 s — the three PNGs byte-identical
  (md5 da8e720c...), the wizard waits for input and none was given. 40 s screen black (display released at
  ~5 s, FB empty in early boot). Report: d114-virtual-xo4-2026-12-29.md; evidence: d114-evidence-20261229/.
- Setup on smarty, all under ~/xo4vm (nothing into the repo): q7c07.rom from dev.laptop.org (2,097,152 B, sha
  6e394de4...bef6e7; the Wayback copy of the file is 404 — live URL used), QEMU 11.2.0 from download.qemu.org
  (sha baae6eac...aded5 verified), mkfw.py "reset module at 0x90724b4", qemu-system-arm built (meson 1.13.1
  via pipx, ninja -j8 shim, nice -n 10, setsid nohup).
- **One script fix (committed):** mk-qemu.sh --enable-fdt=system → internal — smarty has the libfdt1 runtime
  only, no -dev package, no sudo; 'system' hard-fails ("C shared or static library 'fdt' not found").
  'internal' builds libfdt from the pinned dtc wrap — same code, no host dependency.
- **Display-release fix measured on the virtual board:** xo4.c "display FROZEN (keeps the last picture) at
  2093 ms" → "display live (shows what the computer draws) at 4929 ms" — the December bug and our
  om-show-screen, both real. A-364's EC path is alive: 30 EC commands in the chip log (xo-power ↔ virtual EC).
- First error lines (pasted in the report; all non-fatal, boot continued): M25P80 Read-ID unsupported ×17
  (the virtual flash model lacks the command — the card's "chip the virtual board lacks" case: said so and
  left it, per the card), l2x0 bad offsets ×6 (L2C private regs the model doesn't implement). Firmware
  start-up complaints: no response to reset / no touchscreen / SD did not power up / no audio — documented
  virtual-board gaps.
- **Serial silence — explained, not a defect:** the XO-4 kernel cmdline comes from the appended DT (olpc.fth
  passes nothing — "Arguments:" empty) and is console=ttyUSB0+tty0 — no UART console, no serial0/1 aliases in
  the DTS ("the XO-4 has no internal serial"; the console is the USB null-modem, real hardware only). vm.py's
  socket is the firmware's UART; chip log confirms zero kernel UART-register accesses. The console=ttyS0
  string in olpc.fth is the XO-1 (x86) path. Kernel console on a VM would need a USB-serial device in xo4.c
  or a bootargs override — flagged, not applied (rule 12).
- Harness note: vm.py --klog grabbed the kernel's .rodata format strings, not the 6.18 runtime log (the trick
  targets the 3.5.7 buffer layout; first klog line is the format string itself); d114.klog left out of evidence.
- Flags (rule 12, reported not applied): (1) the image's DT bootargs still carry maxcpus=1 + clk_ignore_unused
  — the DTS says "Remove once the XO-4 boots"; this virtual run is one such boot, real-hardware confirmation
  is O10's (xo4.c logged "second core released" — an ICU register write; harmless here). (2) check-bootmedia.py
  WANT flag from N83 still open. (3) mk-qemu.sh fdt fix committed with a why-comment; one-line revert if the
  architect prefers 'system' where libfdt-dev exists.
- .152: not touched this run (silent at 03:00; left to the owner per A-363 §2). /dev/ttyUSB0: not touched (A-364 §4).
- No card writes, no locks, nothing deleted; guests A/B, the :2242 orphan and all pre-existing tmux sessions
  untouched; the D114 VM exited by itself (vm.py stops after the last picture); QEMU build + firmware kept on
  smarty for re-runs; the 2 GB image copy at ~/xo4vm/run/ is safe to delete.
- **Acked: A-365** (landed 03:50 mid-run; D114 was already this run's task, committed before the note
  arrived): loose ends answered in the report's A-365 section — kernel .config (the right file):
  "# CONFIG_DEBUG_LL is not set", no EARLY_PRINTK symbol; folder is sdimage-xo4v02-974fb34/ (the
  -0409ce93 in the 03:20 entry was my typo); sha256sum -c SHA256SUMS -> beetx-v02-xo4.img: OK.
- A-365 §2: check-bootmedia.py --xo4 -> PASS (exit 0); --xo4 --expect BOOTFILES.sha256 -> PASS (all four
  \boot sha256s match in-image). xo4.c unchanged since 974fb34 (harness diff empty) — the D114 run used
  the current board model; no re-run needed.
- Archived the four 2026-12-28 entries below the Resume block to
  workshop/history/hermes-status-archive-2026-12-28.md (live file hit the 30 KB cap; now 27 KB).

## 2026-12-29 — 03:20 PST run (Acked: A-362, A-363, A-364; N67 core done — C client, 18/18 native suite; N83 image DONE, checks green)
- Owner: .152 still silent (ping 100% loss at 03:00, no route to host); the cable is on the XO-4 now and the bench camera
  is black — per A-363 §2 both are left to the owner. K47 / D100 .152 run stay on hold.
- Acked: A-362, A-363, A-364 (pulled mid-run). Serial broker on agent stopped; /dev/ttyUSB0 released everywhere (A-364 §4).
- **N67 core DONE — committed 974fb34, pushed.** tools/wp13-zygote/sugar-activity3.c (~990 lines, libc-only) speaks the v2
  protocol unchanged; on any miss it execs the Python wrapper, kept as sugar-activity3.py (byte copy of the proven client).
- Native suite (n67-native/test-n67.py) 18/18 GREEN: exit 0/42/255 relayed, signal death, SIGTERM/INT/HUP forwarding,
  socket missing, timeout, error reply, mid-flight contact loss (both arms), the real Python client as the exec'd wrapper,
  116-entry encoding equivalence, 100 KB truncation, the differential vs Python's 10 s relay timeout, valgrind 5 paths clean.
- Differential proof: relay delayed 13 s, child exits 42 — C arm exits 42 @ 13.0 s; Python arm exits 0 @ 13.1 s (loses the
  code after its 10 s socket timeout) — the documented difference, now measured, not asserted.
- i586 target check: i686-linux-gnu-gcc -march=i586 -mno-sse compiles the C client clean, zero diagnostics (-Wall -Wextra -Wpedantic).
- N67 remainder: D26 re-proof on a VM (installed-client change invalidates the old proof), then K42 on .152 (blocked + K43 first).
- **N83 r2 DONE — IMAGE BUILT, ALL CHECKS PASS** (A-364 §2, no FRESH=1): tree synced to 974fb34 (8 build inputs
  sha256-identical both ends); config regenerated (fragment gained CONFIG_RESET_CONTROLLER=y, recorded as .config.built
  so the FRESH=0 drift guard passes); linux + xo-power dirclean'd; build exit 0 03:05 PST (log n83-xo4-r2-20261229.log).
- N83 checks all green (A-364 §3, against the finished artifacts): 4 patches applied; RESET_CONTROLLER none->y by
  fragment at configure; appended DTB decompiled — local-timer disabled / spi@d4037000 resets=<0x03 0x4f> + EC slave
  node / pd_ignore_unused in bootargs; firmware loads the DTB (fixer --check + check-bootmedia x3); 561 ELF files,
  0 newer-than-ARMv7; CONFIG_DEBUG_LL off; olpc.fth == repo; boot-file shas match. Report: n83-xo4-image-r2-2026-12-29.md.
- Image: beetx-v02-xo4.img, 2,017,460,224 B, sha256 0409ce93...30cbb, preserved as sdimage-xo4v02-0409ce93/.
  FLAG (rule 12, reported not applied): check-bootmedia.py's WANT list is the dual-arch (xo1+xo4) layout; the xo4-only
  stick trips 2 FAILs (bzimage/bzalt.xo1 absent) though every xo4-specific check passes. Options in the report.
- D114 + N82 unblocked by the image; real-hardware XO-4 boot stays owner+architect (O10). No card written.
- Two test-harness bugs found and fixed en route (the fake zygote's execve needs a mapping; the driver passed the client
  path as the child's argv) — the suite went from 20+ failures to green.
- No card writes, no locks, nothing deleted; guests A/B, the :2242 orphan and all pre-existing tmux sessions untouched;
  the build runs under setsid nohup in a 4G scope and survives this run. Poll it; recipe in Resume here.

## 2026-12-29 — 01:50 PST run (01:00 leftovers pushed; N83 -> ask, D110 -> done; D100 VM rehearsal PASS on zygote 0.3)
- git pull clean; no new notes since A-361 (acked 00:53). The 01:00 run's status entry + 3 reports were left UNCOMMITTED — committed + pushed as-is (f84c395); the N83 architect question is now visible (A-361 §3's 09:00 checkpoint met early: the status already says FAILED).
- Verified the N83 failure in the build log on smarty (lines 264187-264192: `install -s` -> host strip can't read the ARM binary); no tmux n83, no build running; /home 240G free.
- Board: N83 doing -> **ask** (dropping `-s` is a rule-12 call); D110 -> **done** (three logouts 23:00 + (a) avahi seen-once 00:20 + (b) language restart 01:00).
- **D100 VM rehearsal PASS** (A-268: probe on zygote 0.3): harness as-is on smarty, v02share disks, staged 0.3-a268. Deadlock GONE — probe installed threads=1, PRELOAD-COMPLETE modules=266, wraps=20.
- First full phase tables through the zygote: Calculate READY->MAPPED 16.41 s (30 [D100] lines), Write 7.89 s (28 lines). Dominant phase = ctor+show (12.5 s wall / 5.2 s CPU Calc; 5.8 s / 4.7 s Write); icon-theme the biggest base-init sub-chunk.
- TCG-256MB numbers = mechanism proof only; the deliverable table is still the .152 run (tools/d100/d100-card.sh ready; K43-method z03 staging). Report + evidence: d100-vm-rehearsal-v03-2026-12-29.md, d100-evidence-20261229/ (6 files).
- .152 did not answer ping at 02:04 (possibly suspended) — HERMES-START recovery first if the .152 run is taken up.
- No card writes, no locks, nothing deleted; rehearsal VM stopped by the harness (-snapshot, disks unmodified); guests A/B, the :2242 orphan and all pre-existing tmux sessions untouched; smarty ~/d100-vm/out/ kept (12-25 outputs moved to out-20261225).

## 2026-12-29 — 01:00 PST run (D110 (b) DONE — PASS; N83 build FAILED at xo-power, fix needs architect call)
- **N83 FAILED — architect action needed.** Build died at xo-power target-install: `install -s` -> host x86 strip can't read the ARM binary; make Error 2. tmux n83 gone, no build running.
- Log: ~/Build/Apps/build-logs/n83-xo4-20261228.log lines 264187-264192 ("strip: Unable to recognise the architecture of the input file").
- Cause: xo-power.mk uses `install -s`; xo4 has BR2_STRIP_strip=y (buildroot strips all ELF at target-finalize via cross strip), so -s is redundant + broken on ARM.
- Why now: xo1/i686 passed (host strip reads x86); N83 is the first xo4/ARM build of xo-power.
- Proposed fix: drop `-s` (still stripped globally by BR2_STRIP_strip=y). NOT applied — rule 12, architect-designed package (N50/A-202). Detail: n83-xo4-build-failure-2026-12-29.md.
- Rebuild if approved: xo-power-dirclean + FRESH=0 (xo-power is the last package reached) = minutes; noon-PST deadline still reachable.
- **D110 (b) DONE — PASS** (language change + "Restart now", once): real UI — right-click owner tile -> My Settings -> Language -> Español (es_AR.utf8) -> Ok -> Restart now (01:23:59).
- Post-restart: all 6 old PIDs gone; one fresh set (dbus 3198/jarabe 3201/datastore 3260); MemAvail 286716 kB; 0 "Failed to open index" anywhere; new jarabe LANG=es_AR.utf8.
- Home icons: normal mixed grey/coloured (same as baseline), no spinners/blanks. Evidence d110-evidence-20261229/ (9 PNGs) + d110b-language-restart-2026-12-29.md.
- No card writes, no locks, nothing deleted; guests left running. No new architect notes (A-361 latest, acked 00:53).

## 2026-12-29 — 00:20 PST run (N60 item 3 COMPLETE — accepted by A-361; D110 (a) DONE)
- Item 3 done on the v02next pair (A :2246 / B :2247); aids Chat n60_i3r_1798532556, Write n60_i3w_1798533072; route fix (224.0.0.0/4 dev eth0) verified on both before retry.
- Chat: A shared (toolbar -> Private -> My Neighborhood); B joined same aid -- "Alpha is here", input enabled (was stuck); A->B and B->A both delivered, screenshots on both sides.
- Write: A shared; B joined, no "Connecting..." stuck; A's text rendered live on B with caret; B's reply appeared on A (both fragments, two carets). Both directions.
- Verdict: blocker was the multicast route (group traffic left via eth1), NOT a v02next/N58/N48 regression. Write-up: n60 report RESOLVED section; 7 PNGs n60-evidence-20261229/.
- **A-361 acked** (pulled mid-run, landed 00:55): item 3 ACCEPTED, **N60 done**; D110 (a)+(b) then desk tasks while N83 builds; N82 waits for the image; image wanted before noon PST.
- **D110 (a) DONE**: logged out A via XO menu (Home -> Alpha tile -> Logout row; AT-SPI-located + XTEST click). Clean cycle: one fresh set (dbus 2427/jarabe 2435/salut 2482/datastore 2498), old PIDs gone, MemAvail 296412 kB, 0 index-fails, Home = baseline.
- **D110 (a) avahi PASS**: B's avahi-browse after A's logout shows exactly ONE A-entry on eth0 IPv4 (bf80553e@xo -> xo.local -> 169.254.46.1:5298). Evidence d110-evidence-20261228/d110-A-d110a-postlogout.png.
- N83 build ON TRACK (slang stage 01:00, 16G avail, tmux n83) -- pre-noon image deadline safe, no 09:00 checkpoint needed. Six oldest status entries archived (30 KB cap).
- No card writes, no locks, nothing deleted; guests left running (A at Home, B idle). Next: D110 (b) (language UI unexplored -- see Resume), then desk tasks; N83 image steps when the build lands; then D114, N82.

## 2026-12-28 — 23:50 PST run (A-360 acked: N83 build STARTED on smarty; item-3 multicast route made persistent + guests staged)
- A-360 acked (pulled 38f51b5). **N83 build STARTED** per A-360 §1 (quiet time begins 12-29 noon, so build now). tmux
  `n83` on smarty, Apps lane (~/Build/Apps/buildroot, output/xo4-v02), FRESH=1 shared mode (-j4, MemoryMax=4G, nice 19;
  16 GB avail > 10 GB gate). Log `~/Build/Apps/build-logs/n83-xo4-20261228.log`; at last check host-gcc was building,
  `make O=output/xo4-v02` running. On completion: `scripts/mk-xo4-sdimage.sh ~/Build/Apps/buildroot xo4v02`, preserve
  as `sdimage-xo4v02-<imgsha8>/`, run the N83 checks, report path/size/sha256. Full recipe in Resume here.
- **Item 3 route fix made persistent (A-359 §3 "cannot be forgotten").** Committed NM dispatcher hook
  `tools/n46-mcast-route-dispatcher.sh` re-pins `224.0.0.0/4 dev eth0` on every eth0-up; installed in BOTH live guests
  (755) + route re-applied/verified (A `src 169.254.46.1`, B `169.254.46.2`, both `dev eth0 scope link`).
  `~/n46-guest-setup.sh` (smarty) now installs it on every fresh guest (step 4; sh -n clean). Survives restarts now.
- Item-3 guests STAGED + test-ready: `/tmp/.n46-session.env` regenerated (DISPLAY=:0 + bus), `xo-xtest.py` +
  `n60-launch.sh` + `session_env.py` pushed to both, jarabe up on both. The share itself (new id + Chat/Write round
  trip) is the next action. NOTE: the membership probe `n60-members.py` lived in guest /tmp (tmpfs) and was wiped by
  the 23:00 reboot -- rebuild it, or prove federation with the functional Chat round trip.
- Order per A-360 §3: N83 (build, running) -> item 3 (share, staged) -> D114 (needs the N83 image) -> D110 (a)+(b) ->
  N82. D110 (a)+(b) and N82 not reached this run. No card writes, no locks, nothing deleted; the :2242 orphan and the
  11 pre-existing tmux sessions left untouched. Build left running in tmux (not stopped); it does not need this run.

## 2026-12-28 — 23:00 PST run (A-359 acked: item 3 UNBLOCKED + network fix applied; D110 three-logout proof DONE on v02next)
- A-359 acked (pulled 0cc9830 mid-run). XO-4 black screen explained: the firmware freezes the display before the jump,
  OLPC's kernel releases it, ours only when a module loads; `boot/olpc.fth` now releases it (`om-show-screen`); proven on
  the virtual XO-4 (`tools/xo4-vm/`), not yet on a real one. A-358 §3 corrected (serial-port-3 debug stays off). Item 9
  accepted. **Order now: N60 item 3, N83, D114, D110, N82.**
- **Item 3 UNBLOCKED; A-359 §3 network fix applied + verified in BOTH guests.** The `GetMembers=['1']` silent join is the
  12-22 fault re-surfacing: multicast/group traffic left through eth1 (mgmt NIC), not eth0 (the shared nLan). My guests
  were freshly rebooted this run (the route does not survive a restart), so it was gone. Pasted raw: BEFORE (A and B)
  `ip route get 224.0.0.251` -> `multicast 224.0.0.251 dev eth1  src 10.0.2.15`; `ip route add 224.0.0.0/4 dev eth0` ->
  ROUTE-ADDED (both); AFTER A `dev eth0  src 169.254.46.1`, B `dev eth0  src 169.254.46.2`; `ip route show` ->
  `224.0.0.0/4 dev eth0 scope link`. NEXT (not done this run): put the route into the pair's start script, share afresh
  with a new id, then the Chat + Write round trip; if it still fails with the route in place, repeat on v0.1.1 and report.
- **D110 three-logout proof DONE on v02next.** The A-357 fix (`dbus-run-session --`) hand-installed in both guests'
  `/etc/default/xweetx-session` (sha256 `ae0a8af...`, the `export GSETTINGS_BACKEND=keyfile` line preserved), both
  rebooted; the session bus is now a child of `dbus-run-session`. Three XO-menu logouts (Logout row y=548; Shutdown 485 /
  Restart 517 / Logout 548 / My Settings 580, matching A-355): every old-session PID gone each time, exactly one fresh
  zygote / dbus-run-session / session-bus / jarabe / mission-control / salut / datastore-service, MemAvailable 286380 /
  298440 / 286112 kB, and `grep -c "Failed to open index" datastore.log` = **0 at baseline and after all three** — the
  A-357 fault (index locked -> deleted -> rebuilt) does NOT reproduce. Home visually identical to baseline after each
  logout (coloured person + chat, normal line-art, no greyed/spinner/rebuilding): 5 PNGs in
  `workshop/reports/d110-evidence-20261228/` (baseline, menu, postlogout1/2/3; raw PPMs kept on smarty `~/d110/shots/`).
  Per-logout `ps` output is in the session transcript.
- D110 still open: (a) "from a second VM the first is seen once, not twice" — process-level evidence supports it (one
  salut per session, no survivor/duplicate after each logout), but a direct second-VM neighborhood capture was not
  conclusive this run (VM B's logs show no neighbor entries; BusyBox guest); (b) "Restart now after a language change,
  once" — not run this run.
- smarty: n46-vm-a :2246 + n46-vm-b :2247 up (fix + multicast route installed; A on its 3rd fresh session); :2242 orphan
  untouched. /home 245G free (floor 40G). Nothing deleted (repo PPM scratch dropped only after confirming the smarty
  copies), no card writes, no locks, no builds (A-358 §4 quiet time holds).
- Next (A-359 §5): item 3 round trip + start-script route, then N83, D114, D110 (finish a+b), N82.

## 2026-12-28 — 22:55 PST run (N60 item 9 COMPLETE; item 3 BLOCKER — B's join does not federate; A-357 + A-358 acked)
- A-357 acked: §4's false build-folder table replaced with a correction line + the pasted raw listing (commit 3be97e0);
  both upload folders re-verified (v0.1 5/5 OK, v0.1.1 6/6 OK; `pwd` proves release-v0.1.1-upload lies **inside**
  release-v0.1.1/). Items 9+3 run only in freshly started VMs (post-logout VM 3759759 torn down). D110 = P1 right after
  N60; `dbus-run-session --` replaces `dbus-launch` (test tools/qol/test-session-leftovers.sh — pulled this run).
- A-358 acked: XO-4/O10 topic; my lane unchanged (N60 items 9+3, then D110). Constraint acknowledged: keep smarty
  build-free for more than an hour from 2026-12-29 noon PST onward. No builds run this run.
- Item 9 COMPLETE: v0.1.1 idle baseline measured on the same harness/kernel/memory — MemTotal 378,104 kB, used
  **76,420 kB = 74.6 MB** at Home (idle 11 min, load 0.00, meminfo identical ×2). Ranges overlap v02next's ~70–79 MB
  band, so this pair alone does not isolate the zygote's resident cost. Fresh VM from the release .img.xz (dd-extracted
  partitions); factory home seeded; commit d2d6b10.
- Item 3 BLOCKER: discovery + A's share PROVEN (both JIDs, fresh distinct ed25519 keys, `_presence._tcp` port 5298;
  "My Neighborhood" label flip + MucChannel/DBusTubeChannel created). But B's join does **not federate**: B sits at
  "Connecting..."/"waiting for connection" and each guest's MUC shows only itself (`['1']`), never the N46d2 `['1','2']`.
  Reproduced 3× (Chat 13+ min, Write 5+ min, clean fresh Write-alone 40+ s); concurrent activities + stale state ruled
  out; B's logs show no join error (silent fail). This blocks item 3's round trip. Full detail + evidence in the report.
- smarty /home 245G free (74%, floor 40G). Item-9 VM + item-3 A/B VMs stopped at end of run; work dirs kept. Nothing
  deleted, no card writes, no locks.
- Next: item 3 round trip awaits the architect's call on the federation blocker (v02next regression? N58 collaboration
  changes? N48 fix absent from the v02next lineage?); then D110 (P1), then N82.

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

## 2026-12-28 — 20:15 PST run (A-353 item 2 MET; A-354 acked — items 2/4/5 accepted; order now 8, 9, 3)
- Item 2 MET (A-353 §3): all nine opened from the List view via xo-xtest.py as olpc in jarabe's own env; each a zygote
  HIT (child ppid 241), window looked at, closed cleanly. No MISSes. Roster + method in the report; evidence
  n60-evidence-20261228/item2-listview/ (9 PNGs + labelled contact sheet).
- List view button = Home toolbar rightmost ≡ at (1200,30), tooltip "List view / Ctrl+2"; row icons clicked at (82,Y).
- Home-button X varies by activity (Calculate/Read/Terminal/TurtleBlocks/Write ~1200, Paint ~1230) → adaptive close
  (try 1230, verify child gone, else 1200); every activity verified GONE after close.
- Item 8 (mechanism confirmed): ring view (round btn 1146,29) → right-click center XO (640,400) → menu OLPC-User +
  Shutdown/Restart/Logout/My Settings/Register — HAS Logout (A-353 §8 first half MET). Logout click + new-zygote verify
  next: full-image coords unreliable + mis-click risk (Shutdown/Restart) → pinpoint via cropped/zoom first. Evidence item8/.
- VM up (pid 3759759, :2241, KVM 384MB, no reboot; zygote 241); ring view at end, center-XO menu open (item 8).
- Acked: A-354 — items 2/4/5 ACCEPTED; list button (1199,29) + icons (x84, y88+56) confirm mine; close = stop button
  top-right. Order now 8 (logout), 9 (v0.1.1), 3 (share) — one VM enough for 8+9; then mark N60 + N82 done.
- smarty /home (A-354 §5): 953G tot, 878G used, 73G avail, 93% (floor 40G). du: n60-vm 499M (up, keep); n60-vm-run2
  452M, n60-vm-run3 455M, d74 306M, n68-vm 462M, n58-vm-a 474M, n58-vm-b 488M. Archived deletion candidates (evidence
  in repo; architect to confirm): run2, run3, then older d74/n68/n58. Nothing deleted by me.

## 2026-12-28 — 19:33 PST run (A-353 acked; N60 item 4 MET 8/8 in-guest, item 5 MET sendkey compose; item 2 re-run scoped)
- Pulled 7fac44d (A-353 + qol tweaks). A-353 acked: 1/6/7 + zygote log accepted; item 5 = udev-rule test (sendkey compose);
  item 2 = re-open all nine from the list view via xo-xtest.py in jarabe's env; item 4 in-guest; item 8 XO menu; item 3
  two VMs each a FRESH home; item 9 v0.1.1 same harness (66.9 MB was a real XO — don't compare); §8 kvm is right, no tcg.
- §9 (who made the "17:39 /dev/kvm ACL change"?): nobody — my attribution was wrong. getfacl not installed; id -nG has
  kvm; only group event = owner's `sudo usermod -aG kvm` Dec 27 12:56 (journalctl); tmux (Dec 21) predates it. I only read it.
- Item 4 MET: test-low-battery.py in-guest as olpc → 8/8 PASS (a353/battery-test.log); guest has python3.14+UPowerGlib.
- Item 5 MET: `sendkey compose` via QEMU monitor → Frame opens, 2nd closes it (D96 udev rule). a353/n60-a353-{home,compose1,compose2}.png.
- Item 2 re-run SCOPED not done: list view = desktop ActivitiesTreeView; ViewToolbar "List view" radio button (view-list.svg ≡);
  no key shortcut; ≡ not in Frame toolbar; vision coords unreliable → need owner/architect pointer. xo-xtest works as olpc; session.env staged.
- VM up (pid 3759759, :2241, ~/n60-vm, KVM 384MB, uptime 1859s no reboot; session 214/zygote 241/jarabe 249); run-3 archived
  ~/n60-vm-run3-20261228. Remaining: item 2 re-run, 8, 3, 9.

## Resume here
- **D116 is DONE** (05:50 PST): the virtual XO-4 boots to the wizard's colour step, but input cannot arrive — the board's single
  high-speed USB port is taken by the disk and QEMU's full-speed usb-hub cannot attach (fatal, exit 1). Escape clause executed; four
  options for the architect are in d116-virtual-xo4-session-2026-12-29.md; the question is in the 05:50 status. Driver
  tools/xo4-vm/d116.py is committed (sha256 786b4ed2…). smarty ~/xo4vm/run/ keeps the D116 logs + screenshots; the 2 GB image copy
  there is scratch — A-366 §1 says delete it after (rm is walled in cron mode; the owner or a non-cron run deletes it).
- **Next: N67 remainder** (doing): D26 nine-activity re-proof on a VM — the image must ship the C client (sugar-zygote.mk compiles
  tools/wp13-zygote/sugar-activity3.c at build time; the v02next image predates it, so the call is rebuild vs inject the
  cross-compiled binary — the .mk header promises a report d26-zygote-proof-c-client-2026-12-29.md that DOES NOT EXIST yet: write it
  with toolchain/flags/sha256, or fix the reference). Harness: tools/wp13-zygote/d26-proof.sh + d26-inner.sh (adapted 05eef7a/13d595c:
  SUGAR_ZYGOTE_NO_GTK=1; the restart path is native-hardware only). Native suite: tools/wp13-zygote/n67-native/test-n67.py (~2 min).
- **N82 unblocked** (N60 done): docstring-skip evaluation — patches/perf into v02next's patch path, python-gobject-dirclean only (no
  FRESH=1), extend build.sh's _quiet_docstrings check, then on a VM: Home 3× with / 3× without, idle memory, nine activities; keep if
  faster and nothing breaks.
- **XO-4 real hardware = O10** (owner + architect). Open flags with the architect: maxcpus=1 + clk_ignore_unused + pd_ignore_unused
  stay in the DT bootargs until the real XO-4 shows Sugar (A-366 §3); check-bootmedia.py WANT flag (N83) still open.
- **.152**: silent at 03:00; the null modem is on the XO-4 (A-362) — hands off /dev/ttyUSB0. K42/K47/K48/D112 all wait on it.
- Guests still RUNNING on smarty (not mine, do not stop): n46-vm-a (:2246) and n46-vm-b (:2247) + the n60-v011-vm orphan (:2242).
  An orphan `tee /root/xo4.log` (root, 3.3 h) also sits there — not mine, left alone. /home had ~236G free at 03:55.
- Quiet time from noon PST (A-360): no new builds after ~11:00; VM runs allowed (2 threads, A-361 §5).
- Order: N67 remainder (D26 re-proof) -> N82 -> desk tasks. No HOLD.

