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

