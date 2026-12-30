# HERMES-STATUS — xweetx / OLPC workboard

## 2026-12-30 — 09:00 PST — N49 assessed: scope gap — 4 of the 9 named activities are not on the N46 VM pair; staging them needs an architect decision. N49 -> ask. Environment verified ready.

- Pull: up to date (82040e33); no note newer than A-407 (acked 07:45); HERMES-START unchanged; no HOLD; live chat stale -> cron run owns the work.
- Task: N49 (top BUILD, dep N48 done). Brought the Sugar session up on guest A to run the sharing measurement — then found the pair ALREADY had one up since the 12-29 boot, so the start made a duplicate. Duplicate stopped + removed; original session intact, no leftover processes (guest B untouched).
- Finding: N49 names Paint, TurtleArt, Memorize, Read, Pippy, Speak, Calculate, one v0.3 bundle (+TurtleBlocks per A-226). The pair carries only 5 of those (Paint, Memorize, Read, Calculate, TurtleBlocks). Missing: TurtleArt (buildroot pkg exists, not installed), Pippy (no pkg), Speak (no pkg), v0.3 bundle (no image; N61 todo).
- Why ask: completing the row as written needs the 4 staged (a package/image change N49 forbids; Pippy/Speak need OLPC upstream sourcing; v0.3 undefined) or the row rescoped — the architect's call. Question + table in workshop/reports/n49-scope-assessment-2026-12-30.md.
- Env verified: both guests answer SSH from smarty, kernel 6.18.70-olpcmodern, multicast 224.0.0.0/4 dev eth0 live on both; guest A original Sugar session up (frame jarabe.main, zygote, salut alive). Ready to measure the five whichever way the decision goes.
- Not done: no activity measured (row un-completable as written + multi-hour); no image/package change. Board: N49 -> ask. Next open candidate for the next run.

## 2026-12-30 — 08:55 PST — N67 DONE: K42's C arm on .152 — the C client beats the Python client on every activity, complete separation each; 80/80 HIT, 0 MISS. Pooled 8.37 -> 7.42 s (-11.3 %).

- Pull: no note newer than A-407 (acked 07:45); HERMES-START unchanged; no HOLD; live chat stale -> cron run owns the work.
- Task: N67's remainder = K42's C arm on .152 (timed -> gates). Gates PASS: lock systems "cron 0820 k42-carm N67" ttl 150, owner-check exit 0, identity, win_count COUNT 24.
- Matrix: 4 acts x 10 rounds x 2 arms (py fd44b90a / c cc0ab344, fresh compile on smarty == the record), ONE zygote 0.3 process (1c93f4c6) for the whole matrix; harness k42carm-run.sh (5a1cdf18), K43's clock + rules.
- Result: 80/80 HIT, 0 MISS, 0 fails; pooled py 8.37 -> c 7.42 s (-0.95 s, -11.3 %); COMPLETE SEPARATION on all four (c max < py min): Calculate -10.8 %, Write -8.6 %, Paint -10.3 %, TurtleBlocks -11.0 %.
- Mechanism: client overhead wall-CPU 2.11 -> 1.23 s; child cpu@mapped unchanged (6.33 vs 6.35) — the gain is the client, not the activity. 0 zygote restarts (no fallback).
- Vs K43's z03 7.97 s: this run's py arm is 8.37 s = day-to-day card drift (different boot); the controlled comparison is within this run. N67 sets no keep rule for the C arm.
- Fallback: not testable on this card (no sugar-activity3.py on v0.1.1; a miss would fail visibly); the VM re-proof covers it. Image integration = architect's call (A-268 package note).
- Teardown verified: zygote stopped, socket + bind mount gone, stock /usr/bin/sugar-activity3 restored (6d61af63), lock released, bootid identical before/after (99aff0e2). Card as found.
- Board: N67 -> done (N68 dep done). Next: K55 waits for hands done; X7 (DESK, no machine) is the top open candidate; .152 free. XO-4 untouched; cable capture alive (serial quiet).
- Evidence: workshop/reports/k42carm-evidence-20261230/ (analysis, csv, console, run.log, zygote log, provenance); card /root/k42carm-out-20261230/ (84 files); Pi ~/xo-logs/k42carm-20261230/.

## 2026-12-30 — 08:12 PST — N67's D26 VM re-proof: VERDICT ALL-PASS on the real-kernel venue; the 12-29 qemu-user blocker is closed; three harness bugs found and fixed. Next: K42's C arm on .152.

- Pull: no note newer than A-407 (acked 07:45); HERMES-START unchanged. Nothing to ack.
- Task: next-task top = N67 (BUILD, doing); K55 (P0) waits for hands done; the 07:45 entry listed the D26 VM re-proof as the candidate — ran it.
- The proof: throwaway N58-A v02share VM (-snapshot, sources untouched) with the real i586 guest kernel 6.18.68-olpcmodern; zygote 0.3 unmodified with the GTK preload: ZYGOTE-START=PASS, AUDIT=PASS (threads=1, no leaked socket — the qemu-user failure was environmental). Nine activities (Calculate Chat Maze Memorize Paint Read Terminal TurtleBlocks Write): HIT/LINEAGE/WINDOW/STOP(rc=143)/WGONE/RESUME-HIT/RESUME all PASS; fallback arm PASS (zygote killed -> miss logged by the C client AND the exec'd wrapper -> window opens). Zygote RSS 34276 -> 34280 KB across 10 launches + fallback. Whole proof 94 s.
- Provenance: client sha256 cc0ab344… == the 12-29 record (deterministic, two compiles); i386 demand-paged ELF, SSE count 0; zygote 1c93f4c6, wrapper fd44b90a unchanged.
- The harness (d583ca10) had never run; three bugs, all fixed: vt() used a generated id_rsa the image can never authorize (4ab05a37); prep keyscanned before boot while vt() demands StrictHostKeyChecking=yes (4ab05a37); d26-wincheck.py's XQueryTree children typing crashed ctypes so every window snapshot was empty (183e0910, now the xwaitwin declaration). First attempt (15:55Z) recorded Calculate HIT/LINEAGE/STOP + WINDOW=FAIL, was stopped — not part of the proof. After the fixes: one clean unattended run to ALL-PASS.
- Report: workshop/reports/d26-vm-reproof-c-client-2026-12-30.md; evidence: workshop/reports/d26-evidence-vm-reproof-20261230/ (40 files: inner.log 78 markers, build-info, 19 launch/resume logs, win-*.new). smarty keeps ~/d26-vm/out (137 files). VM stopped after the verdict (down, no qemu left). A-407 §3 kept: logs lived on smarty, repo copies only after the program ended.
- Machines: XO-4 untouched (owner's; hands lock active). .152 ping UP, untouched. No HOLD.
- Board: N67 row note updated. Remaining for N67: K42's C arm on .152 (CARD, timed measurement -> xo-lock + owner-check first).
- Pushed: 4ab05a37, 183e0910, and this commit.

## 2026-12-30 — 07:45 PST — Acked A-407. §4 done: cable capture recovered byte-exact and restarted into ~/xo-logs/. Machine is the owner's until hands done; K59/K60 stay closed.

- Acked: A-407. §1 closed: the 07:09–07:11 anomaly was the XO's UTC clock (23:09–23:11 PST = K54's last start + S05homewatch removal); nobody was on the machine.
- §2: K57's lines after 23:42 are lost — pull-rebase replaced k57-night.txt under the runner. Not accepted as a table; repeated tonight, logging into ~/xo-logs/ (board row updated by the architect).
- §3 adopted: a running program never writes into a git checkout; logs go to ~/xo-logs/, and a report gets copies only after the program has ended.
- §4 done (07:43): recovered 429,426 B byte-exact -> ~/xo-logs/xo4-serial-20261229-172613-recovered.log; stopped old pid 1161027; new capture pid 1251656 -> ~/xo-logs/xo4-serial-20261230-074318.log.
- Observation (no action, machine is the owner's): mwifiex CMD_RESP + ASSOC_RESP failure status 8 — 72 times since 12-29 20:51 (predates tonight), also on the 07:28 boot. Recorded in the recovered log.
- Witnesses at 07:44: ping .53, 0% loss, avg 4.4 ms. Capture is listening only (A-407 §4). Screen not checked — camera is black until the owner looks (A-403).
- §5 udevadm collection (real machine + my VM) waits for "hands done". Next: X7 (1 h DESK, needs no machine) or N67's D26 VM re-proof; K55 waits for hands done. No HOLD.

## 2026-12-30 — 07:30 PST — ready for the hands: N91 files staged, A-405 §3 trio collected (XO side), one restart done, xo4-hands asked its first question. The machine is the owner's until "hands done".

- ready for the hands (A-403 §4). Lock: stale cron-2155-k54 released (--force), cron-2170-hands taken (ttl 120, expires ~09:30). xo-lock lives on the XO (/usr/sbin/xo-lock); the earlier tools/xo-lock ENOENT was a path confusion.
- A-406 §4 DONE: /root/n91/ = zImage, one.dtb, two.dtb, one.z, two.z, try-kernel.sh (15dadc15…), rescue.sh (0ce79d2e…), sha256-n91.txt — all sha256 verified on both ends (smarty→Pi→XO, SSH pipes; the stick is the boot disk: sda1=/boot, sda2=/home, sda3=/). Nothing into /boot; after the restart the kernel is still 6.18.70-olpcmodern (N88).
- A-405 §3 trio, XO side (done before the hands): udevadm event2 carries all five ID_INPUT* flags; xinput as olpc: zForce = slave pointer id=6 (not a touchpad), Device Enabled=1, node /dev/input/event2; X log 143-155: libinput, "tagged by udev as: Touchscreen". VM side PENDING — no XO-4 VM is running (the A-406 §3 proof QEMUs exited 05:34); to be completed with the report.
- A-403 §4 handover: S05homewatch not installed (nothing to turn off); S40xo-mixer replaced with the A-398 RT5631 version (e4a19d00…; the installed one was the old XO-1-era staged 0e5a8518…), xo4-hands replaced from main (6c26b192…; old 4695c7f0… kept as .orig); ONE restart via restart.sh (EC 4b — never poweroff, never the chip watchdog, A-391), back in 67 s, Sugar up; xo4-hands asked "1 of 11. The keyboard…" then q. Machine is the owner's until "hands done" — no restart, no test on it. Tones only from 08:00 and after "hands done".
- K57: runner had ended before 07:00 (no tmux server, no night.py); k57-night.txt ends 23:42 (ten no-sugar rows 23:11-23:20 = pgrep bug + 22 real minutes); the 23:20:44 k57b restart proven from the pruned cron cache artifact; post-23:42 pane lines NOT found anywhere (repo, /home, /tmp, find /, caches) — recorded honestly, not asserted. The A-403 §4 condition still holds: hourly sum of /usr 3d53dbfb identical to the 23:11/23:21 values; no reboot (boot 23:09 → this run's 07:27 restart), no OOM.
- Anomalies (reported, no action taken): (1) 07:09-07:11 the XO's PID files were rewritten WITHOUT restarting the services (PIDs still from boot), /etc/init.d dir mtime 07:11, /run/homewatch written 07:11 with contents from the 23:09 boot window — no console activity, no SSH session, no log trace; cause unknown, machine healthy, gone after the restart. (2) The serial capture daemon (pid 1161027) writes to a deleted inode (side effect of the 02:15 history restore): it still works across restarts (+17,347 B of boot log recovered to ~/xo4-serial-20261230-restart.log), but logs must be recovered via cat /proc/1161027/fd/4; not killed (rule: never stop a process we didn't start). (3) A 07:22 X-log extract disagreed with the 07:31 re-extract; the 07:31 one (lines 143-155) is authoritative.
- Report: workshop/reports/hands-handover-2026-12-30.md. Serial logs stay on the Pi only (A-404/A-405): ~/xo4-serial-20261229-a.log, -b-recovered.log, ~/xo4-serial-20261230-restart.log.
- No board changes: K56/K59/K60 stay closed; K55 waits for "hands done" (needs the machine); X7 (DESK) can run anytime.

# HERMES-STATUS — xweetx / OLPC workboard

## 2026-12-30 — 06:30 PST — Waiting for 07:00: smarty checkouts refreshed early (both now 999061d6, were one report-only commit behind — the 07:00 run's refresh step is done). K57 healthy to 06:31. No new notes (A-406 acked 05:40). Next: the 07:00 procedure, unchanged.

- Pull up to date; nothing changed since the 06:00 entry — no note newer than A-406 (acked 05:40), HERMES-START unchanged. Nothing to ack.
- Prep done early so the 07:00 run has only the stick work left: both smarty checkouts (~/Build/Apps, ~/Build/Personal) clean and one report-only commit behind; fetch + reset --hard origin/main per A-400 §1 → both now 999061d6.
- K57: ping 0% loss at 06:30; pane cycles to 06:31 (open=yes, batt 100, load 0.37–0.84). Untouched until 07:00 (A-403 §2); runs to 07:00.
- No long task started (the 06:00 decision stands): N67's VM re-proof, K55 and X7 all wait for after the 07:00 session.
- Archive: the three oldest entries (12-29 21:55–22:45) moved to workshop/history/hermes-status-archive-2026-12-30.md (file near the 30 KB cap).
- No HOLD. Lock: stale cron-2155-k54 to be released at 07:00 together with this session's take, per Resume here.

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

## Resume here
- **N67 is DONE** (08:53): the C client's K42 arm measured on .152 — faster on every activity, complete separation each, 80/80 HIT. The C client (cc0ab344) is ready for image integration whenever the architect calls it (A-268 package note).
- **The machine is the owner's until "hands done"** (A-403 §4; A-407): leave the XO-4 alone — no SSH, no restart, no test. Tones only from 08:00 and after "hands done". No HOLD.
- **K56/K59/K60 stay closed** until the architect's note opens them (A-407 §6). K55 (P0 DESK) needs the stick + machine → waits for "hands done". X7 (1 h DESK, needs no machine) can run any time — top open candidate now that N67 is done.
- **Serial capture (A-407 §4, done 07:43)**: pid 1251656 -> ~/xo-logs/xo4-serial-20261230-074318.log, a Hermes background job (proc_8fb89c818a33, persist_on_release). If it died, start it the same way: `capture-xo4-serial.py -d /dev/ttyUSB0 -o ~/xo-logs`.
- **A running program never writes into the git checkout (A-407 §3)**: logs live in ~/xo-logs/ on the Pi; a report gets copies only after the program ended. The old ~/xo4-serial-*.log and workshop/logs/ copies stay on the Pi, never committed (A-404, A-405 §1).
- **After "hands done" (A-407 §5 + A-405 §3)**: on the real machine, plain unshortened `udevadm info -q property -p` for each event device with its name; and boot my own XO-4 VM on smarty for the same (the virtual touchscreen = the pretend-finger image). XO-side trio: workshop/reports/hands-handover-2026-12-30.md §2.
- **K57 repeat tonight**, logging into ~/xo-logs/ (A-407 §2; board row updated by the architect). The old runner (tmux k57b) ended before 07:00 and is not running.
- **Locks**: XO-4's cron-2170-hands (ttl 120) expires ~09:30 — release/re-take as needed. .152's lock is FREE (released 08:53; stock client restored, zygote down, boot 99aff0e2). xo-lock lives on the XO (/usr/sbin/xo-lock), not in the Pi's tools/.
- **Test images** (n91-two-round.img, n91-one-jump{,2}.img) stay on smarty until K59 is done, for a re-run.
- **A-392 §4 is CLOSED** (answered 12-29 18:41, accepted A-393 §1; do not redo).
