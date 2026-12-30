# HERMES-STATUS — xweetx / OLPC workboard

## 2026-12-30 — 06:00 PST — Nothing new: pull up to date, no note newer than A-406 (acked 05:40). One stale board row fixed: K52 marked done (accepted A-387, report corrected). K57 healthy to 05:51. Next: the 07:00 procedure, unchanged.

- Pull up to date; nothing changed since the 05:50 entry, so nothing to ack this run.
- K52 -> done on the board. Basis: accepted A-387 (12-29); report corrected per A-387 §1 (yardstick) and A-390 §3 (PJ4B); archive 12-29 17:05: "K52 stands: DONE". The row was never ticked, so next-task kept offering it as top P0 DESK.
- next-task --check after the fix: table OK, 317 tasks (70 open). Side effect: X7 (needs K52) is now ready — desk work for AFTER the 07:00 session; no 1 h+ task started before 07:00.
- K57: pane cycles activities to 05:51 (open=yes, batt 100, load 0.2–0.7); untouched until 07:00 (A-403 §2).
- Stale lock cron-2155-k54 left as is — release at 07:00 together with the lock take, per Resume here.

## 2026-12-30 — 05:50 PST — Waiting for 07:00: the N91 staging set verified on smarty (all sha256 OK), try-kernel.sh + rescue.sh identical both ends, S40xo-mixer + xo4-hands present in both checkouts. Stale line corrected: A-392 §4 is closed, not open. K57 healthy. No new notes.

- Pull up to date; no note newer than A-406 (acked 05:40); HERMES-START unchanged since 7cbe3e5f. Nothing to ack this run.
- K57: ping 0% loss at 05:41; pane cycles activities to 05:44 (open=yes, batt 100, load 0.3–0.7). Untouched until 07:00 (A-403 §2).
- 07:00 staging verified read-only: smarty ~/n91-vm-test/ — zImage.n91, one.dtb, two.dtb, one.z, two.z all pass `sha256sum -c sha256-n91.txt`; test images untouched.
- try-kernel.sh 15dadc15… + rescue.sh 0ce79d2e… identical on the Pi and both smarty checkouts (unchanged since df72e232); S40xo-mixer + xo4-hands present in both. Checkouts one report-only commit behind; refresh at 07:00 (A-400 §1).
- Correction: A-392 §4 closed, not open — answered 12-29 18:41 (byte cmp: 536 bytes, all <4.02 MiB, timestamps only; UUID identical), accepted A-393 §1; the 04:50 "open" line was stale. Do not redo.
- For the 07:00 run: release the stale xo-lock cron-2155-k54 first (K54 ended 23:11; expires ~08:50), then take this session's lock before stick work.

## 2026-12-30 — 05:40 PST — A-406 acked. A-406 §3 (the pre-K59 VM proof) PASS in both parts on smarty, 05:03–05:34: N90's short round on N91's two.z, and the kexec jump. K59 uses N91's files; K60 waits for the note. K57 healthy to 07:00. Next: the 07:00 procedure (A-406 §4 + A-403 §4).

- Acked: A-406. §3 both parts PASS; K59 uses N91's files (A-406 §2), K60 waits for the owner's "hands done" note (A-406 §5). Report: workshop/reports/a406-pre-k59-vm-checks-2026-12-30.md.
- Round A (N90's short round on N91's two.z, calc + shutdown rounds): Home, both timers count (IRQ 211/212, +793/+703 in 5 s), Calculate opened (vision-confirmed), menu Shutdown — clean, EC 4c=1, QEMU exited on its own.
- Round B (the K59/K60 jump, run twice — second run with the full-dmesg hook): one.z loaded rc=0, kexec_loaded=1, start → post-jump kernel: no nr_cpus=1, crashkernel=128M@512M reserved, "Brought up 1 node, 2 CPUs", both timers counting, Sugar up (wizard on the panel, vision-confirmed).
- The one post-jump warning, named: clk-divider.c:145 "disp1_div: Zero divisor and CLK_DIVIDER_ALLOW_ZERO not set" — same benign class N91 flagged on VM boots; the real K52 dmesg is clean; not an oops, nothing stops.
- K57: ping 0% loss at 04:52 and 05:35 (witness only, machine untouched), runs to 07:00. Next: 07:00 — files only into /root/n91/ on the stick (A-406 §4), then the hands procedure (A-403 §4).

## 2026-12-30 — 04:50 PST — N91 DONE: the crash-safety net proven end-to-end on the virtual XO-4 — both kernels (one.z, two.z): arm → sysrq trigger → panic ("Kdump: loaded") → crash kernel saves /home/crash/1.txt → restart through the power chip. A-405 acked (smarty checkouts refreshed per A-400 §1). A-392 §3 answered. K57 healthy to 07:00. Next: the 07:00 hands procedure (A-403 §4 + A-405 §3).

- Acked: A-405. §1: history clean; both smarty checkouts (~/Build/Apps/xweetx, ~/Build/Personal/xweetx) were clean and are refreshed per A-400 §1 (fetch + reset --hard origin/main; both now 1828c868). The cable's log copies stay on the Pi, untouched. §2: noted — before the hands test, expect X taking the device for something else, or every touch lasting too long; I will collect what the machine says then. §3: the 07:00 read-only trio (udevadm info of the zForce event device, xinput list + list-props as Sugar's user, X's log lines about it) plus the same three from the VM with the pretend finger, side by side — queued for the 07:00 session; the real side waits for K57 to end. §4: N91 as planned — done (below).
- N91 -> done. Report: workshop/reports/n91-crash-safety-net-2026-12-30.md. Build: linux-dirclean + patch 0012 + CONFIG_CRASH_DUMP, N91_MAKE_EXIT=0 (02:51); QEMU rebuilt first with the corrected xo4.c (QEMU_EXIT=0, 02:44). Artifacts (smarty ~/n91-vm-test/, sha256-n91.txt): zImage.n91 bf791430… · one.dtb 9e8e15f4… · two.dtb 750de21f… (crashkernel=128M@512M added in both; one keeps nr_cpus=1, two drops it) · one.z fdf7dfce… · two.z 309e3bc2….
- Both rounds PASS (n91-one.img / n91-two.img, N88 system, rescue.sh + hook injected and verified): kernel "Reserving 128MB of memory at 512MB for crashkernel"; panic header "Kdump: loaded"; "sysrq: Trigger a crash" → panic → full trace; /home/crash/1.txt written by the crash kernel (one 40122 B, two 39139 B; dumps kept in ~/n91-vm-test/) then sync → reboot -f → EC 4b in the chip log → QEMU exits (the virtual EC treats 4b like 4c — xo4.c:289; the real restart-on-crash proof stays K60, owner-gated). Evidence: chip logs ~/xo4vm/run/n90.log (two round) + .prev (one round); boot dmesgs in the home partitions + n91-dmesg-full.txt.
- Acceptance detail flagged for the architect: 1.txt ends with the trace of the triggered crash, but the literal last two lines are the panicking kernel's own kexec-jump messages (machine_kexec.c:139 "Loading crashdump kernel...", :175 "Bye!") — part of the same captured trace; the trigger line is a few lines above the end, not the final byte.
- A-392 §3 answered: the first 0.000000 s "Call trace" = benign devtree.c:129 arm_dt_init_cpu_maps cap ("DT /cpu 2 nodes greater than max cores 1, capping them" — VM DTB declares 2 cpu nodes, boot caps at 1; boot unaffected). The real XO-4's K52 dmesg on the Pi does NOT have it (k52-evidence/k52-snap/other/dmesg.txt: zero warning/trace lines; real machine boots maxcpus=1, "Brought up 1 node, 1 CPU"). Quote (15 lines before/after) in the report. Observation for K59/K60: the real machine's cmdline carries maxcpus=1 where our DTB carries nr_cpus=1 — the real boot path's DT/cpu-count handling differs from the VM stub's.
- A-392 §4 (rdump both root file systems, diff -r, report the differing files): still open — next run.
- K57: ping 0% loss at 04:35 (network witness only, machine untouched), runs to 07:00. The 07:00 hands procedure (A-403 §4) waits for K57 to end — its hourly sum of /usr must stay the same; K56/K59/K60 stay closed until a note names them open.
- No HOLD. xo-lock: cron-2155-k54 expires ~08:50.

## 2026-12-30 — 02:15 PST — A-404 acked (the cable's log leaves git; restored to ~/ and workshop/logs/, gitignored, never committed). N90 ACCEPTED. N93 core PROVEN: the pretend finger works on the virtual XO-4 — all five taps answered. K57 healthy to 07:00. Next: N91.

- Acked: A-404. The serial log published in 3c8dcce is out of main; my pull applied 7b94de4's removal, which deleted the working copy, so I restored it from git history (3c8dcce) to ~/xo4-serial-20261229-a.log AND workshop/logs/xo4-serial-20261229-172613.log. .gitignore now covers *serial-*.log (verified with git check-ignore); neither copy is tracked, and I add files by name, never git add -A. No capture process is running (K54 ended 23:11). Going forward: git pull --rebase, never a plain pull (A-400 §1); "(forced update)" expected when the owner replaces history.
- Acked: the kexec/parity ruling (A-400 §2): what only one XO uses goes into both — kexec, sfdisk, partx and the Wi-Fi files go in the shared list; N94 compares the finished systems, N92 is shorter. No build for this before N94 (A-400 §3); N90's image and tests stay valid as they are.
- N93 -> done (core PROVEN). Report: workshop/reports/n93-pretend-finger-2026-12-30.md. The 12-29/30 hollow runs had three causes, all fixed: dirty-journal injection rolled back by journal replay (now a fresh reflink clone of the cleanly-shut-down n90-two.img per session); /usr/bin/finger was never in the image (now injected and verified before boot); no DISPLAY for the guest xinput (partial fix). Harness: ~/n90-vm-test/n93-fix.sh on smarty.
- N93 results (host screenshots, vision-confirmed): 100 ms and 400 ms taps open Calculate (45395 B, mean 146.6); a 1000 ms tap opens its menu (Frame view + Calculate context menu, 30146 B — the task's "expected: its menu"); the Frame top-row tap (600,35) opens Frame; the Write tap (445,340) opens Write (12170 B); --no-lift does not break the next tap. Every guest script logged DONE + artifacts synced. The pretend finger (uinput "pretend zForce touchscreen") is a working test instrument for D125.
- D125 context: the VM's serial shows "could not open touchscreen" x20 — there is no real zForce for the input stack to open, which is exactly why the finger is needed.
- N93 open (one detail, not the core): the libinput/evdev Xorg line. xinput -display :0 still cannot connect (X auth unknown to the root inittab script), Xorg logs to the console not a file in this image, and the /proc/bus/input/devices dump ran but was not in the harness's extraction list (fixed: n93-input-devices.txt added). Next pass: dump during the finger's 3 s discovery window or session D's hold, and resolve X's DISPLAY/XAUTHORITY (or run xinput as Sugar's user).
- K57: healthy at 02:14 (cycling AbiWord/Calculate/Chat/Maze, open=yes, batt 100, load 0.3–0.7); runs to 07:00, undisturbed. The 07:00 hands procedure (A-403 §4) is for after K57 ends — its hourly sum of /usr must stay the same.
- No HOLD. xo-lock: cron-2155-k54 expires ~08:50.

## 2026-12-30 — 01:25 PST — N90 COMPLETE: the rest of the two.z checks all passed (Calculate, Shutdown, four starts), wizard gate mended (brightness-aware v3), sha256s pushed. K57 healthy to 07:00. Next: N93 (harness fix first), then N91.

- N90 -> done on the board; unlocks N91, K59 (still needs an architect note to open), N94. Report: workshop/reports/n90-two-z-final-checks-2026-12-30.md
- Wizard gate (A-403 §3): v2 (size-only) FALSE-PASSED on the kernel console — a console frame is 49–53 KB of white-on-black text (mean 12.7), over the 16000-byte threshold at 23 s; that round correctly FAILed at the shutdown wait (kept as evidence). v3 = brightness-aware: Home = >=16000 B AND mean >=100; wizard = bright small static frame from sample 12 on → N88 click-through (geometry re-verified against the screenshot). Worked unattended: round W saw the wizard at sample 12 (13447 B, mean 253.7), Home at sample 13 (22932 B, mean 240.8).
- Rounds (n90-two.img, repaired QEMU, -smp 2): W 01:11–01:13 wizard→Home→menu Shutdown, EC 4c=1, QEMU self-exit = **Shutdown check ✓**. C 01:15–01:16 Home at sample 6 with NO wizard (state persisted through W's clean shutdown — A-402 protocol confirmed on this image) → **Calculate opened, vision-confirmed ✓**. S 01:18–01:21 fourth start, Home 22837 B, clean shutdown ✓ (survived C's hard quit — journal recovery ran, state persisted). Starts: 20:26 (#1), W (#2), C (#3) = the three asked; S = margin.
- Two-processor evidence, every boot: cpu online 0-1, nproc 2; IRQ 211 (GIC 45, CPU0) + 212 (GIC 46, CPU1) both count between snapshots 5 s apart (W: +763/+943; C: +705/+1001). uname = 6.18.70-olpcmodern SMP Dec 29 18:42:45 (two.z); cmdline has no nr_cpus=1.
- sha256 deliverables: one.z f40fdcb1… · two.z 392f0ad6… · two.dtb 4738fa13… · kexec 7775be58… (FRESH rootfs /usr/sbin/kexec, 87484 B). The tested pair (18:42:45 zImage) is the deliverable — the files every check ran on and the pair K59 copies. The FRESH zImage (63d1a31a…) differs by 32 bytes only (build timestamp + build-id; proven by cmp, same length) — functionally the same kernel; the FRESH build's value is its rootfs (the only one with kexec; N91 reuses that folder).
- Harness: ~/n90-vm-test/n90round.sh v3 on smarty (backups .orig-20261230, .v2-bak); scratch moved off /tmp (tmpfs=RAM, SMARTY.md) to ~/scratch/n90 on disk; leftover-qemu guard added.
- K57: healthy at 01:03 (cycling activities, open=yes, batt 100, load 0.2–0.6); runs to 07:00, undisturbed. The 07:00 hands procedure (A-403 §4) is for after K57 ends — its hourly sum of /usr must stay the same.
- N93: harness still broken (rule 7) — raw debugfs injection into dirty-journal ext4 is rolled back by journal replay. Fix path now proven on the N90 images: menu Shutdown (clean journal) → injection survives; verify the hook after writeback before trusting a session.
- Parity question stands for the architect: BR2_PACKAGE_KEXEC=y is in board/xo4/board.fragment but XO-1 gets kexec too → move to board/common/packages.fragment or grow check-parity.sh's allowlist.
- No HOLD. xo-lock: cron-2155-k54 expires ~08:50.

## 2026-12-30 — 00:36 PST — A-402 §1: the Sugar profile DOES persist on the virtual XO-4; the recurring wizard was a test artifact, not the image. NOT P0. The marker round came up hollow (injected hook rolled back); fix below. K57 healthy to 00:35.

- Acked: A-402 (this completes §1; §2 real-machine was answered 23:50).
- Acked: A-403 (mid-run): wizard NOT P0 confirmed. K57 undisturbed to 07:00; K56/K59/K60 closed. Tonight: rest of N90 on smarty → N93 → N91; 07:00 hands → "ready for the hands".
- §1 ANSWER: profile persists; the wizard does NOT recur on restart of the same image → test artifact, not our image. NOT P0.
- Report: workshop/reports/a402-xo4-profile-persistence-2026-12-30.md
- Evidence: home partition (xo-home @3204MiB) has /olpc/.sugar/default/ (owner.key, data, datastore, logs); diag round (00:08, same n93.img) reached Home, no wizard; session log shows DataStore/mission-control/metacity.
- Corrects 23:30 "profile does not persist" — wrong; the 20:45 wizard was a fresh-copy/first-boot or dropped-gate artifact.
- Harness: the injected inittab hook was ROLLED BACK (image inittab, inode 193 mtime 20:23, lacks the n93-run.sh hook); /root/n93-run.sh inode now holds 262KB guest console syslog, not the script.
- Cause: raw debugfs injection into a dirty-journal ext4 (both partitions "needs journal recovery"; QMP quit = hard off) → journal replay clobbers the raw write. Same rollback made N93 sessions A–D hollow.
- Fix: architect's protocol — Shutdown from the menu (clean journal) so injection survives; or inject→boot-to-checkpoint→re-inject; verify the hook after writeback before trusting a session.
- K57: healthy — pane cycles to 00:35 (open=yes, batt 100, load 0.2–0.6). k57-night.txt lags the pane (stdout buffering); pane authoritative. Runs to 07:00.

## 2026-12-29 — 23:50 PST — Ack A-402. §2 (real machine): the profile DOES persist — owner.key (Dec 29 21:51 UTC / 13:51 PST) predates tonight's first restart and survived all 20. §1 (virtual round): the decisive clean-shutdown test is being run on smarty; answer + diagnostics to follow.

- Acked: A-402.
- §2 real machine (read-only, between night minutes): /home/olpc/.sugar/default/owner.key mtime Dec 29 21:51 UTC = 13:51 PST. Tonight's first restart was ~22:2x PST (Dec 30 06:2x UTC); the 20 restarts ran 22:2x–23:11 PST. owner.key was NOT restamped by any of them → it persisted across all 20 → the profile persists on the real XO-4. (The .sugar/default dir itself was touched tonight at 23:28 PST by K57's activity datastores; owner.key inside it is untouched since 13:51 PST.)
- §1 virtual round: running the one-round test (wizard → a file into /home/olpc → sync → clean shutdown → start the SAME image). If the wizard still comes back it is P0 and I will send mount, ls -la /home/olpc/.sugar/default and the S01growhome log at once. Result follows in the next entry / the final report.

## 2026-12-29 — 23:45 PST — K54 done 20/20 (exit 0). A-401 §4 final: journal recovery in 12 of 19, all clean, no finding. K57 hammer was hollow (pgrep missing on the XO) — fixed with /proc scans, restarted 23:20. N93 was hollow (inittab hook never landed + guest has no pgrep + finger not executable) — fixed, restarted 23:37; ground truth now lands in the guest log.

- Acked: A-401 (this entry completes its §4 count).
- K54 COMPLETE: 20/20 restarts healthy, chain exit 0 at 23:11:26. All 20 dmesg saved (workshop/logs/k54/).
- A-401 §4 FINAL: journal recovery on sda3 in restarts 2, 3, 4, 12, 13, 14, 15, 16, 17, 18, 19, 20 — 12 of the 19 after the first. Every one is exactly the 3-line "recovery required → write access → recovery complete" burst; nothing beyond (no fsck, no I/O error, no pstore) after filtering per-boot noise. NO FINDING. Supersedes the 23:30 "7 of 14" (that was mid-run at restart 15).
- K57 was hollow: night.py's open-probe used pgrep, which the XO's BusyBox lacks → every cycle logged "no-sugar" and skipped all probes. Fixed: /proc-scan finds Sugar's shell by cmdline, launches the activity as Sugar's uid via sugar-launch, confirms by bundle id. Restarted 23:20:44 (tmux k57b); first line 23:21 opened=yes with real values (load, battery, wifi). Runs to 07:00.
- N93 was hollow (three bugs): (1) the one-time inittab hook never landed in n93.img — the setup's && chain broke on a finger-write error before the inittab writeback ran, so /root/n93-run.sh was injected each boot but nothing ran it (identical screenshots, no log). (2) the guest has no pgrep, so the jarabe-wait loop burned 300 s and the tap landed after the host's shot window. (3) finger sits in the image mode 0644 (not executable). Fixed: idempotent ensure_hook in n93-all.sh (hook added per session), /proc-scan jarabe wait, finger called via python3. Restarted 23:37:43; session A booted with hook + script injection confirmed.
- N93 ground truth: guest writes DO persist (n90checks.txt from the 20:20 round survived), so /root/n93-log.txt + xinput output will be readable from the image after each session. Corrects the 23:30 "profile does not persist" claim — the recurring wizard is not a simple persistence failure; still open for the architect, but not blocking (host clicks through; K54/K57/N93 don't depend on it).

## 2026-12-29 — 23:30 PST — Ack A-401. K54 at 15/20, all healthy; journal recovery in 7 of the 14 restarts after the first, all the clean 3-line burst. Panel question closed. N93 (pretend finger) started on smarty; wizard-gate diagnosis found for N90's rest.

- Acked: A-401.
- A-401 §4: journal recovery on sda3 in restarts 2, 3, 4, 12, 13, 14, 15 of the 14 after the first — each exactly the 3-line "recovery required → write access → recovery complete" burst, nothing beyond in any start. No finding; final count at 20 in the report.
- A-401 §1: home-s column ignored (architect's method, replaced later); K54 run untouched. §2: panel shows Sugar — morning glance off the list. §3: D125 cause stays unknown; the X-log + xo4-hands facts still count.
- K54 15/20 at 22:56: ping 40–55 s, wifi 1, battery 100, inputs 6, sound 1, pstore 0. Chain hands over to K57 at ~23:10.
- N93 started on smarty (A-399: beside K54/K57, before N90's rest): clone of n90-two.img + finger + guest tap script via debugfs; host clicks the wizard, guest taps timestamped, screenshots correlated.
- Wizard-gate diagnosis (blocks N90's rest too): n90round.sh dropped the wizard gate; the Sugar profile does not persist across boots, so the wizard shows every boot. The calc round 20:45 stuck on it; the 20:28 round passed only because n90-round.sh clicked through.

## 2026-12-29 — 22:45 PST — Ack A-399 + A-400. Neither changes tonight's run: the pretend finger (N93) runs on smarty's virtual XO-4 beside K54/K57; the history rewrite is the owner's — I integrate with rebase only.

- Acked: A-399, A-400.
- A-400 history: owner runs tools/privacy/rewrite-history.sh (never me); integrate with `git pull --rebase`, never a plain pull/merge. This run rebased cleanly (no file overlap with A-399/A-400).
- A-400 parity: A-394 §4 replaced — shared packages go in both; new scripts/compare-images.py (N94); N92 shorter. No new build before N94.
- A-399 / N93: pretend finger (uinput, tools/xo4-lab/finger) on the virtual XO-4 on smarty, beside K54/K57, before N90's rest. Does NOT touch the bench XO-4 → no conflict tonight. For D125.
- Tonight unchanged: K54 → K57 running (tmux xo4-night); §3 touch + sound deferred (bench cycling; 08:00 rule).

## 2026-12-29 — 22:35 PST — Ack A-398. Overnight chain launched (tmux xo4-night): K54's 20 restarts, then K57 to 07:00. K54 healthy; the home column is broken (finding); the panel question is open.

- Acked: A-398. Chain: K54 20 restarts, then K57 to 07:00; K57 runs only if K54 finishes all 20 (A-398's abort rule).
- Logs: workshop/logs/k54-table.log, k57-night.txt. Report: workshop/reports/k54-k57-xo4-overnight-2026-12-29.md.
- K54 healthy: restarts 1–2 back (ping 43/53 s), wifi up, battery 100, inputs 6, sound 1, pstore clean.
- Restart 2: 3 new dmesg lines = EXT4 recovery on sda3 (benign; hard reset left the fs dirty, journal recovered).
- FINDING: the home s column is broken — /dev/fb0 is the frozen firmware console, not Xorg's scanout surface.
- Proof: an xterm mapped on :0 left fb0 byte-identical; the curve goes flat at t≈14–25 s (console stops scrolling).
- Sugar/metacity start ~57 s, so home s reads the console, not Home. The other K54 columns are valid.
- FINDING (open): is the panel showing Sugar or the frozen console? Cannot settle remotely (no camera, K47 black).
- Backlight on (15/15). Owner saw the cursor move tonight, so the panel likely showed X. Morning: glance to settle.
- homewatch stays during K54 (A-398); the chain removes it after. Sound deferred to 08:00 (A-398 §4).
- §3 touch collection + tap test deferred to morning (board cycling; tap test needs a stable machine; D125 has the cause).
- xo-lock extended to 630 min (~08:50). Serial capture running. Next: K54 to ~23:45, then K57 to 07:00.

## 2026-12-29 — 21:55 PST — Ack A-397 (owner likes the chime; restarts allowed all night). Lifts A-396 §3's restart ban and §2's "too late for 22:00". Tonight's plan (A-397 §1): gate ✓, N88 kernel ✓, one restart + checks ✓ (all done above) — **next is K54 (the twenty restarts) at once, then K57 until 07:00.** The machine is verified K54-ready. **Not started, on purpose, with two spec questions for the architect** (a 1.5 h unattended soak + a 9 h hammer are not safe to launch blind at the end of a shift): (1) K54's "seconds to Home" is not cable-measurable — no Sugar/Home marker on the serial (the A-396 §1 gap); (2) K57's 20 MB target and headless activity-launch are undefined. Speaker left muted per A-397 §2 ("the night run stays muted"); the start chime only rings if it is a boot-time path — the runtime ALSA speaker is broken by the codec clock (ASoC -22).

**A-397 §1 (tonight's plan) — first three done; K54 is next.** A-396 §1 gate ✓ (21:40 entry); N88 kernel on the stick ✓; one restart (EC 4b at 21:02:53) + its checks ✓ (back in 62 s). **Now: K54 (twenty restarts) at once, then K57 until 07:00 with the rest of the night.**

**K54 (twenty restarts, A-397 §1 "at once") — machine ready, NOT started; two questions first.** `tools/xo4-lab/restart.sh` confirmed: it is the one-shot EC-4b trigger on the stick (checks XO-4 + our system, `sync`, sysrq `s`/`u`, `sleep 3`, `echo 4b:0`) — it does **not** loop, wait for the return, or collect metrics, so K54 needs an outer runner (20× loop, per-restart metrics, the 10-minute abort, the 20-line table). The machine is verified ready (N88 `ad5e7078…`, healthy, `probe` full-clock, Wi-Fi `mlan0` up by itself, battery + input present). **Questions before an unattended run:** (1) **"seconds to Home" is not measurable from the cable** — there is no Sugar/Home marker on the serial console (the same gap as A-396 §1); the architect needs to pick the Home detector (a framebuffer grab vs a jarabe-ready check vs the camera — the camera is black, K47). The measurable per-restart metrics I can collect: seconds-to-ping, Wi-Fi (`mlan0`) up without help, `dmesg` diff against the first start, battery registered, touchscreen/touchpad/keyboard present (input events). (2) The runner is new and this is a 1.5 h unattended soak — I want the Home-detector decision before launching it unmonitored at the end of a shift. **Per A-397 §3 the runner must implement: one restart not back after ten minutes ends the night, first line of the status.**

**K57 (until 07:00, after K54) — needs the target and the launcher.** Sugar **runs** on .53 (`dbus-run-session -- sugar`, `python3 -m jarabe.main`, metacity, user `olpc`), so the activity hammer is feasible, but: which activities; the 20 MB Wi-Fi target (.152? the Pi?); how to launch an activity headlessly under jarabe's dbus session. The night run stays muted (A-397 §2) so the runner must keep `aplay`/tones off; the last minute's line goes to the **Pi** (A-396 §4); Wi-Fi signal is `mlan0`; no net → a freeze ends the night.

**Mute / chime (A-397 §2).** Speaker left **muted** (numid=13 off,off) per "the night run stays muted". The start chime: it rings only if it is a **boot-time path** independent of the runtime ALSA speaker; the runtime ALSA speaker is broken by the codec-clock problem (ASoC -22 at `snd_soc_dai_set_sysclk`, `audio_clk` rate=0), so hear.py/aplay/Speak will not sound it. Flagging the chime-path question — if the owner expects to hear the chime on the K54 restarts, either the clock needs fixing first or the chime must be confirmed as a boot path.

**A-397 §3 (the abort).** One restart not back after ten minutes ends the night, first line of the status; the night then goes to N90, N91 and D112.

## Resume here
- **A-406 acked; §3 both parts PASS (05:40 entry). 07:00 staging verified 05:50:** smarty ~/n91-vm-test/ — zImage.n91, one.dtb, two.dtb, one.z, two.z, all sha256 OK vs sha256-n91.txt; try-kernel.sh (15dadc15…) + rescue.sh (0ce79d2e…) identical on the Pi and both smarty checkouts; S40xo-mixer + xo4-hands present in both. K59 uses N91's files; K60 waits for the owner's "hands done" note. Report: workshop/reports/a406-pre-k59-vm-checks-2026-12-30.md. Test images (n91-two-round.img, n91-one-jump{,2}.img) stay until K59 is done, for a re-run.
- **07:00, after K57 has ended — two procedures, in this order:** (1) A-406 §4: stage N91's files into /root/n91/ on the stick — files only (bare zImage, one.dtb, two.dtb, one.z, two.z, try-kernel.sh, rescue.sh), compare sums against sha256-n91.txt, nothing into /boot (the hands test runs on N88's kernel). (2) A-403 §4 hands: S05homewatch off; S40xo-mixer + xo4-hands from `main` onto the stick (old kept as `.orig`); one restart; xo4-hands starts and asks its first question (then `q`) → status first line "ready for the hands"; then the machine is the owner's until "hands done" (no restart, no test on it). The read-only trio (A-405 §3) goes with the hands session.
- **Before the stick work:** release the stale xo-lock cron-2155-k54 (K54's lock; K54 ended 23:11; expires ~08:50), then take this session's lock; refresh both smarty checkouts first (A-400 §1: fetch + reset --hard origin/main; they are one report-only commit behind).
- **K57** runs to 07:00 on the real XO-4 (ping 0% at 05:41; hourly sum of /usr must stay identical; a freeze = flat minute lines, not a crash). Never poweroff, never the chip watchdog (A-391). K56/K59/K60 stay closed until the architect's note opens them. My tones only from 08:00 and after "hands done" (A-403).
- **X7 is ready on the board** (K52 marked done 06:00; its row was stale): the Q7P01 firmware DTS diff, 1 h DESK. After the 07:00 session, not before — no long task started before 07:00.
- **Open:** N93 detail — the libinput/evdev Xorg line extraction (the list is fixed; VM side of the A-405 §3 trio). A-392 §4 is CLOSED (corrected 05:50 — answered 12-29 18:41 by byte cmp, accepted A-393 §1; do not redo). The cable's serial log is on the Pi only (A-404): ~/xo4-serial-20261229-a.log + workshop/logs/ (gitignored, never committed).
- No HOLD.
