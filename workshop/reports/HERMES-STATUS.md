# HERMES-STATUS — xweetx / OLPC workboard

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

## Resume here
- **A-376 §4 DONE** and **D100 DONE** (14:50 entry + both reports). **K50 DONE**, **N87
  DONE** — do NOT rebuild those unless the architect reopens them.
- **Next: N85** (the XO-4 SMP image — A-375's order: N86 ✓, N87 ✓, N85 next): remove
  `maxcpus=1` from `XO_BOOTARGS` in `board/xo4/mmp3-olpc-xo-4.dts`, build
  `sdimage-xo4v02smp-<commit>` on smarty (shared mode, -j4, 4 GB scope), prove on the
  virtual XO-4 (two processors in /proc/cpuinfo, Home, Calculate, Shutdown, three
  starts). Start it at the beginning of a run — the commit must land in the same run
  (A-376 §2). Then N67's D26 re-proof, N82, N81.
- **.152:** UP, our system, Sugar running (pid 905), lock free; Ethernet is its only link
  (Wi-Fi link-local); no ttyUSB (cable on the XO-4). D112's asix bug struck overnight
  12-28 (~12 h offline), replugged 09:52 PST — watch for a fourth occurrence.
- **K47/K48 wait on the bench camera** (dark). **K30 waits on .118.**
- **Cable:** agent /dev/ttyUSB0 → the XO-4 (.53); listening only, no typing (A-373 §3,
  A-376 §6); CABLE_HOST set in xo-up.py. **No reboot/poweroff/kernel swap on the XO-4**
  (A-378) — nobody can switch it on during the day.
- **Evidence on the Pi, untracked (§7 hygiene, now in .gitignore):**
  `workshop/reports/d100-evidence/` (.152 messages*), `workshop/reports/k50-evidence/`
  (XO-4 dmesg).
- smarty: the model server (gufo) runs, ~16 GB available → shared-mode builds only
  (-j4, 4 GB scope).
- No HOLD.
