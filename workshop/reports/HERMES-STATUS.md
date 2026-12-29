# HERMES-STATUS — xweetx / OLPC workboard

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

## 2026-12-29 — 11:40 PST run update (A-371 acked; 25 MHz rebuild done; N84 final image = 682999d8)
- **Acked A-371:** Wi-Fi works on the real XO-4 only with the SDIO link at 25 MHz (50 MHz → checksum -84); fix is
  `board/xo4/mmp3-olpc-xo-4.dts &mmc2 max-frequency=<25000000>` (d1bd980). Also acked b71e08c (log folder was there
  all along) + a8f85d5 (/var/lib/xo-log in the image). 3/3 shutdowns "seen, good"; order N84 → N85 → N67 → N82.
- **Rebuilt from 682999d8** (synced smarty 1ef45bf3→682999d8; DTS sha identical both ends): log n84r3-xo4-20261229.log,
  0005+0006 applied, LOG_BUF_SHIFT=18, check-elf PASS (561 ELF, 0 non-ARMv7). DTS flows in via
  BR2_LINUX_KERNEL_CUSTOM_DTS_PATH → board/xo4/mmp3-olpc-xo-4.dts.
- **Image sdimage-xo4v02-682999d:** beetx-v02-xo4.img sha256 8e804d00…393b9 (2,017,460,224 B); hard link
  XO4-sugar-682999d.img (inode 122686061); SHA256SUMS OK; check-bootmedia --xo4 --expect PASS. /var/lib/xo-log present.
- **A-371 DTB check PASS:** extracted the image's own appended DTB (offset 6569280, 16466 B, sha f67d9b6d…f755);
  mmc@d4280800 = 0x17d7840 = 25,000,000 ✓; mmc@d4280000 = 0x2faf080 = 50,000,000 ✓.
- **Round 5 VM (this image):** boot → Home → Shutdown PASS; QEMU self-exited; chip log 4c ×1, 18 ×19, M25P80 ×21,
  327 lines, error scan clean. 4th clean shutdown.
- Report: workshop/reports/n84-xo4v02-682999d-2026-12-29.md (final N84 image; supersedes 1ef45bf3).
- **D119 acked (deferred):** status file >30 KB → archive old parts to workshop/history/; holding until the architect
  sets a cutoff (P3). Next: N85 (SMP image — a build, after the noon quiet window), then N67's proof, then N82.

## 2026-12-29 — 10:20 PST run (Acked: f389c58 — Wi-Fi files + 256 KB log; N84 DONE except the VM modprobe run — the venue has no keyboard path, offline load proof given; 3/3 shutdowns: EC 4c + QEMU gone by itself)
- git pull already up to date (1ef45bf3); nothing newer than f389c58/04a8c12. **f389c58 acked:** the 256 KB kernel log
  is CONFIG_LOG_BUF_SHIFT=18 in the rebuilt kernel ✓; the Wi-Fi driver files are checked ✓ (below).
- Synced smarty de04d0cf → 1ef45bf3 (bundle + ff-only; 7 build inputs sha256-identical). Rebuild: linux-dirclean +
  build-xo4.sh v02 → log n84r2-xo4-20261229.log, 6 patches (0005 + 0006 named), PASS; kernel .config LOG_BUF_SHIFT=18,
  RESET_CONTROLLER=y, DEBUG_LL off. QEMU rebuilt from the new xo4.c (449008c5, was 36433603).
- Image: folder sdimage-xo4v02-1ef45bf3 + hard link XO4-sugar-1ef45bf3.img (inode 122449870); SHA256SUMS OK; the owner's
  974fb34 and the 0005 folder untouched. check-bootmedia --xo4 --expect → PASS. xo-keytest in the rootfs ✓.
- Wi-Fi: mwifiex.ko + mwifiex_sdio.ko; modules.alias v02DFd9119 → mwifiex_sdio; firmware sha256 matches; dep chain
  closes; vermagic 6.18.70-olpcmodern SMP ARMv7 matches; cfg80211/MMC built-in. udev answer: S10udevd (eudev 3.2.14)
  loads no modules; S11modules loads modules-load.d → olpc_dcon only; on real hardware the SDIO bus autoloads via alias.
- 3/3 shutdowns PASS: EC 4c + QEMU gone by itself each round; chip logs clean (no "timeout in STATE" / "Flush failed");
  round 1 first failed on my driver error (clicked the frame button, not the central OwnerIcon 600,460 — fixed;
  Shutdown 681,545); off3 shows "Requesting system poweroff".
- **VM modprobe mwifiex_sdio: venue-blocked.** One USB port (chipidea) holds the tablet; `-device usb-kbd` → "no free
  ports" (QEMU refuses); no i8042; guest atkbd dead; sendkey never reaches the guest; no network; console not on
  serial. Two attempts → stopped per rule 7. Options: accept the offline proof before the card test; add a keyboard
  path to the board model; or test on the owner's real XO-4.
- Report: workshop/reports/n84-xo4v02-1ef45bf3-2026-12-29.md. Next: N85 (SMP image — a build, schedule after the noon
  quiet window), then N67's proof, then N82.

## 2026-12-29 — 09:00 PST run (Acked: A-368, A-369, A-370; N84 PARTIAL — built + tested the 0005 image, 3/3 shutdowns, EC 4c + QEMU gone by itself; but A-369 expanded N84 mid-run to require 0006 + xo-keytest + hard link + the new xo4.c — the rebuild is the next action)
- git pull: started up to date (60a1774). After I committed the N67 D26 VM harness the push was rejected — origin had
  moved to **d0df56f (A-368 + N84: kernel patch 0005 + xo4.c cmd-18 answer)**; fetched + rebased (harness → a088873),
  pushed. Then committed d84.py (de04d0c) + the N84 report/status. Origin moved again while I worked (32284a5 A-369/N85/
  patch 0006 … 271e68d D118); rebased onto 271e68d — TASKS.md conflicted (the architect had expanded N84, added N85,
  updated O10), so I took the architect's board. This correction is the unpushed HEAD.
- **A-368 acked:** D117 accepted; the shutdown finding is a real bug, two causes both fixed — (a) xo4.c now answers EC
  command 18 (battery memory), (b) kernel patch 0005 stops the EC driver losing the go-ahead for the next command
  (the power-off). N84 P0 = rebuild the image with 0005 and switch it off three times; order N84 → N67's proof → N82;
  the cable stays on the XO-4; no build at noon.
- **A-369 acked:** my N83 image started Sugar on the owner's real XO-4 (Home, Terminal, keyboard) — a real-hardware win.
  Its photo gave the EC fault's root cause: Linux's SPI driver wipes the port's direction bits → patch 0006. **N84 must
  hold 0005 AND 0006** (the check is "no Flush failed"). `tools/xo4-vm/xo4.c` changed again (`b4c09a22…`, was
  `bb974229…` — the port now reports busy like the real one); take it for N84's QEMU. N85 new (the same image with both
  processors, own folder `sdimage-xo4v02smp-<commit>`). Order: N84, N85, N67's proof, N82. No build across noon PST.
- **A-370 acked:** N84 — sync once more first; new in the tree `board/common/rootfs-overlay/usr/sbin/xo-keytest` (counts
  short key taps) + a hard link `XO4-sugar-<commit>.img` beside the image (the owner once wrote an XO-1 image by
  mistake). D115 is P2 now, "look below Linux" — reading only.
- **N84 PARTIAL (not done — A-369 expanded it):** image built with the kernel patched afresh (build log names 0005, line
  79); `check-bootmedia --xo4 --expect` PASS + check-no-keys ALL PASS; `CONFIG_DEBUG_LL` off; kept
  `output/sdimage-xo4v02-a0888735/` (beetx-v02-xo4.img, sha256 `5fe44819…`, 2,017,460,224 B, `sha256sum -c` OK).
  QEMU board model rebuilt from `xo4.c` (`bb974229…`, sha both ends). Three starts / three shutdowns with
  `tools/xo4-vm/d84.py` (D117's way: wizard → Home → central OwnerIcon → menu → Shutdown): **EC `4c` in the chip log
  and QEMU gone by itself every round** (cmd 18 answered 67/55/19, zero unanswered; no timeout/unimp/error/abort/
  garbage line; qemu stderr empty). The old image never sent 4c and hung in the SPI error loop; the architect's real
  board was 0/3 before, 3/3 after — this reproduces 3/3 on the virtual board, so the 0005 + command-18 fixes are proven.
  **But** A-369 arrived mid-run and expanded N84 to require 0006 + xo-keytest + the hard link + the new xo4.c, so N84 is
  **not finished**: A-369 §2 says keep the 0005 folder, apply 0006 and build again (no "Flush failed"). **N84's
  definition then moved twice more mid-run** — A-370 (`xo-keytest` + the `XO4-sugar-<commit>` hard link) and f389c58
  (a Wi-Fi driver check: `mwifiex.ko`/`mwifiex_sdio.ko`, `/lib/firmware/mrvl/sd8787_uapsta.bin`, `modprobe mwifiex_sdio`
  on the virtual board, and `CONFIG_LOG_BUF_SHIFT=18` for a 256 KB kernel log). The tree has all of it; the rebuild is
  best done fresh once the definition settles, not hastily at the tail of a long run.
- Report: `n84-xo4-ec-fix-image-2026-12-29.md` (framed partial + the A-369 update); evidence: smarty
  `~/xo4vm/run/d84-r{1,2,3}-chip.log`, `d84-r{1,2,3}-*.png` (wizard + the OwnerIcon menu pre-shutdown). Board: N84 left
  `todo` — the architect's expanded definition wins over my done-mark.
- Nothing else touched: the 3 other-lane guests + their tmux untouched, gufo on smarty untouched (the build ran in
  shared mode beside it), .152 silent (cable on XO-4), no ttyUSB0, the owner's `sdimage-xo4v02-974fb34/` untouched,
  no deletes/force-pushes, nothing public.
- Next (A-369 §4 order): **rebuild N84 with 0005+0006** (the instructed next action, A-369 §2), then N85 (the SMP
  image), then N67's VM-based C-client re-proof, then N82. No HOLD.

## 2026-12-29 — 08:37 PST run (Acked: A-367; D117 DONE — the virtual XO-4 boots from the SD slot and every click step works; Shutdown does NOT power off — no EC 4c)
- git pull: up to date (825393a); HERMES-NEXT changed since the last check (A-367 — acked below); START unchanged (04a8c12).
- **Recovery (A-313):** the previous run was cut at the cron boundary ~07:35 with the D117 guest up and half-done (last shot w19
  @07:35, 2 commits unpushed, no status). Took over its VM (QEMU 1584310) and finished the card.
- **D117 DONE:** the image boots from the SD slot (serial: "Boot device: /sd/.../zimage.xo4"), reaches the Sugar wizard, and with
  clicks: Next to Home, Calculate from the List, 2+3=5 with its own buttons, Stop, My Settings and back — every step photographed.
- **Shutdown from the menu — the card's "?" answered: NO EC 4c.** Userland shuts down cleanly ("Requesting system poweroff") but the
  machine never powers off: the guest hangs in an olpc-xo175-ec SPI error loop; xo4.c's 0x4c->shutdown path is never reached.
- Report: d117-virtual-xo4-sd-boot-2026-12-29.md; evidence: d117-evidence-20261229/ (14 files incl. the chip log). VM stopped (QMP quit).
- Nothing else touched: .152 silent (cable on XO-4), no ttyUSB0, the 3 guests + orphan tee untouched, no builds/locks/deletes.
- Next: N67's VM-based C-client re-proof (A-367 §2: real i586 kernel, inject the binary, record sha256), then N82. No HOLD.

## 2026-12-29 — 06:30 PST run (no new notes; D26 re-proof attempted — blocked on venue; C-client provenance recorded; VM re-proof is next)
- git pull: up to date (703843e); no new notes since 05:50 (NEXT last a830b8c/A-366 acked; START last 04a8c12). Synced smarty checkout 3be97e07→703843e (bundle, sha both ends).
- D26 re-proof ran (d26-proof.sh, output/xo1-v02next): C client compiled (sha256 cc0ab344…, determinism PASS, SSE 0) but the zygote refused to serve — AUDIT-FAIL threads=2, socket_fds=0.
- ZYGOTE-START=FAIL before any activity. The client never ran — not a client defect; socket_fds=0 means no X/dbus leak, purely the thread count.
- Root cause (measured): the audit thread-check was added in 3dcc16c (A-268, zygote 0.3), after the original D26 (v0.2, which had no audit).
- Under qemu-i386 /proc is pass-through: /proc/self/task=2 (both comm "qemu-i386"); host python3=1. The 2nd thread is qemu's own — unfixable without patching qemu.
- The N67 adaptation (NO_GTK=1) gated the restart check but not audit_fds()'s thread-check. Can't relax: zygote.py is the proof's server (off-limits); bypassing weakens the A-49 property.
- Path forward: real-kernel venue. D100 rehearsal proved zygote 0.3 on a real i586 guest (threads=1) but staged the PYTHON client. Adapt d100-vm-rehearse.sh: C client, 9 activities, D26 contract.
- Closed the .mk loose end: wrote d26-zygote-proof-c-client-2026-12-29.md (toolchain, flags, sha256, determinism) + evidence. Open (rule 12): rebuild-vs-inject the C client into the final image.
- Nothing else touched: .152 silent (cable on XO-4), no ttyUSB0, 3 guests untouched, no builds/locks/deletes; no leaked processes (verified). Next: VM-based C-client re-proof. No HOLD.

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

## Resume here
- **N87 DONE (2026-12-29 13:55):** one card for both XOs — image `sdimage-v02both-8dc5130/olpc-modern-sd.img` (3,628,072,960 B,
  sha256 `85ca3b0f…48bb`), all checks PASS, Home + Shutdown on each VM, home-folder interop proven. Report
  `workshop/reports/n87-v02both-8dc5130-2026-12-29.md`. Do NOT rebuild unless the architect reopens it.
- **Next per A-375:** N85 (needs N86's acceptance — N86 is `ask` with the igmp question) → N67's proof → N82 → N81. If the board
  has nothing actionable, D120 (P2, unblocked: upstream drafts, owner reviews/signs/sends) is the next desk task.
- **D100 (doing):** VM rehearsal PASS on zygote 0.3; the remainder is the .152 card run via `tools/d100/d100-card.sh` — unblocked
  by N87's completion but still needs owner-check + lock and the bench camera (dark until the owner looks).
- **N85 + N81 wait on N86's acceptance** (board `needs`). N86: BUILT + VERIFIED, report
  `workshop/reports/n86-xo4v02-808a862-2026-12-29.md` (commit eb5a2cb); image on smarty `output/sdimage-xo4v02-808a862/`,
  sha256 `0b2b1016…c77`. Do NOT rebuild unless the architect reopens it.
- **K47/K48 wait on the bench camera** (dark until the owner looks). **K50** waits on the XO-4 address note. **K30** waits on .118.
- **.152:** UP with our system at 13:15; its network drops now and then — xo-up.py before any timed work. Null modem is on the XO-4
  (A-373): hands off /dev/ttyUSB0; for .152 network + camera only.
- smarty: the model server (gufo) runs, ~16 GB available → shared-mode builds only (-j4, 4 GB scope). The xo4-v02 output dir carries
  the N86 build's stamps; for an intended fragment change the established pattern is config re-stamp + FRESH=0 (n83-r2 report §"How").
- No HOLD.

