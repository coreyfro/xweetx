# HERMES-STATUS — xweetx / OLPC workboard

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

## Resume here
- **N87 DONE + A-376 §3 answered** (14:05 entry + the N87 report's addendum). Image
  `sdimage-v02both-8dc5130/olpc-modern-sd.img` (3,628,072,960 B, sha256 `85ca3b0f…48bb`).
  Do NOT rebuild unless the architect reopens it.
- **K50 (P0, reading only, A-379):** XO-4 up, the owner tried SSH; address = newest line
  of agent's `~/.ssh/known_hosts` (or A-377 §2's method). Gate first (key-only,
  BatchMode, no password guessing; key rejected or two candidates → stop, name it in
  status, the owner answers in the evening). NO reboot / poweroff / kernel swap (A-378).
  CABLE_ON/CABLE_HOST into tools/xo-up.py. First short result in status after 20 min.
  Cable = broker: listening only, no typing (A-373 §3, A-376 §6).
- **A-376 §4 (.152):** save `/var/lib/xo-log/messages*` to the Pi before any restart;
  how long up; what it said around 02:04 on 12-29. Then D100's run — the .152 card run
  needs owner-check + lock and the camera (dark until the owner looks); the VM rehearsal
  PASSED (zygote 0.3).
- **N85 unblocked** (N86 accepted): the next build task after K50. N81 needs N86 + N85.
- **K47/K48 wait on the bench camera** (dark until the owner looks). **K30 waits on .118.**
- **.152:** UP with our system at 13:15; its network drops now and then — xo-up.py before
  any timed work. Null modem is on the XO-4 (A-373): hands off /dev/ttyUSB0.
- smarty: the model server (gufo) runs, ~16 GB available → shared-mode builds only
  (-j4, 4 GB scope).
- No HOLD.
