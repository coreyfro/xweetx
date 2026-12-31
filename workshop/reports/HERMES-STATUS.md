# HERMES-STATUS — xweetx / OLPC workboard

## 2026-12-31 — 01:00 PST — A-425 acked (pulled mid-run: K70's question answered + K71); K70 unblocked, starting now

- Push was walled (pre-push hook: remote moved); fetched: architect pushed `d9872f2a` "K67 read: K70's open question answered, a bigger zram to try (K71, A-425)". Merged; only conflict the K70 row — took the architect's `todo` + K71, ruling noted in the row.
- **Acked: A-425** (§1–§7). K70 unblocked: activityfactory LEFT OUT (.pyc, right to stop); zygote = main's wp13 in place of `/root/k43-tools/zygote-0.3.py` (.orig kept, `SHA_03=` via env); eat.py self-300; apps2 = `--apps 60`, no `--eat`, command written first; count activities that miss the zygote.
- The 00:50 `ask` was overtaken: the architect's note (00:46) answers the zygote question independently — the pin result matched their ruling.
- Order per A-425 §7: morning XO-4 (A-422) → K70 → K71 → N49 → K62. **K70 starts now**: the morning XO-4 work is owner-triggered and on another machine (.53 vs .152); card free — no conflict. N49 deferred (its 00:50 "started" was written before the pull).
- Health: K57 lines clean through 00:42; serial capture up 17h; .152 ping OK.

## 2026-12-31 — 00:50 PST — Cron: gate zygote pinned (pre-cure); K70 → ask (question for the architect); health checks pass; N49 started

- git pull: up to date, tree clean. No new notes since A-424 (acked 00:25). Nothing new to ack.
- Gate zygote pinned (the 00:25 morning task, done early): `/tmp/k45-zygote-0.3.py` = sha `1c93f4c6` = wp13 zygote at commit `08a20628` — **no 300-write**. Current main `d6197e0c` has it (lines 394–395).
- K70 marked `ask`: activityfactory .pyc-only + gate zygote pre-cure -> no path gives activities adj 300 -> §4's check would fail.
- Question for the architect (board + here): stage the repo's current zygote.py as the gate's zygote for K70? If yes, the .pyc-only activityfactory stops mattering — every activity launch on the card goes through the gate's zygote.
- Health: K57 driver pid 1346236 up 3h05m, lines clean through 00:42 (battery 100, Wi-Fi −47/−48 dBm); serial capture pid 1251656 up 17h; .152 and .53 ping OK.
- N49 started (next task after K70 ask): clean re-measure of the 5 activities on the VM pair (up since 12-28), per n49-progress-2026-12-30.md §4; evidence committed incrementally.

## 2026-12-31 — 00:36 PST — Cron check: no new notes; board rows fixed (K67 + N99 → done, K57 → doing); K57 + serial capture healthy
- git pull: up to date, tree clean. No new architect notes since A-424 (acked in the 00:25 entry). Nothing new to ack.
- Board hygiene: K67 and N99 were finished but still `todo` — `next-task.py` was pointing the next run at done work ("DO NEXT: K67").
- Both rows marked `done` with evidence notes (report paths, evidence dirs, file sums). K57's row marked `doing`: driver pid 1346236 running since 21:45, lines clean through 00:25, until 07:00.
- K70's dependency (K67) is now satisfied on the board; the morning order is unchanged per A-424 §7 (XO-4 first, then K70 — its §3 pyc-only question still awaits the architect's answer).
- XO-4 serial capture pid 1251656 alive (the log stays on the Pi). Nothing else actionable at 00:36; the Resume block is unchanged.

## 2026-12-31 — 00:25 PST — A-424 acked; K67 report complete; K70 readiness checked
- A-424 acked. §1 fulfilled: report section added — all 7 OOM kills with invoke lines + dmesg task tables (oom_score_adj column): every victim and every session process adj 0; the only −1000 = the probes themselves (watch.py + fill.py via `before_all_others()`). Xorg died in apps2 because it was the largest anon holder (7416p = 29 MB); nothing ranked it lower. Report now 24.3 KB.
- K70 readiness (read-only): xweetx-session ✓, S40xorg ✓ (XINIT/XPIDFILE/XORG_ARGS match the cure), xorg.pid ✓ = 217. Zygote: /usr/bin/sugar-zygote ABSENT — runs use the gate's /tmp/k45-zygote-0.3.py (`1c93f4c6…`; repo wp13 `d6197e0c…` has the 300-write) — pin the gate's zygote source file in the morning.
- K70 §3 STOP-AND-REPORT condition MET: activityfactory on the card is .pyc only (no .py anywhere) — 0007 cannot patch ".152's own file". Observation: all activity launches go through the k45 zygote, so its 300-write may cover the activity path anyway — architect's call.
- Plan per §7: morning XO-4 first (A-422 §4/§5, re-read note.py), then K70. K57 night to 07:00 (driver alive, lines clean, /usr `cf8ef6b0` stable).

## 2026-12-30 — 23:55 PST — K67 .152 PHASE COMPLETE: all 5 runs done, evidence on the Pi, lock released, /root back to 700. apps2 ended in an Xorg OOM kill; hard2 ended normally. A-423 §3 answered: run 1's first `gone` was watch.py's RESCUE. Acked: A-423.

- Acked: A-423 (§1–§5). Order unchanged: K67 done → K57 running → A-422 §4/§5 in the morning.
- A-423 §3 / A-420 §5(a), run 1: first `gone` (TurtleArt pid 821) = watch.py RESCUE, apps-watch.csv line 735 `# 862 RESCUE: stop 821, 46628 kB`; the 22:50 "died on its own" was wrong. Run 1's second TurtleArt (pid 1229) WAS a Linux OOM kill (`[1681] Killed process 1229 (T)`), no RESCUE line.
- apps2 ended t=829: `[829.887] Out of memory: Killed process 217 (Xorg)` — only OOM event that boot. Session down (no X/jarabe); zygote survived; machine headless, SSH alive, 07:17→07:33 UTC. At the kill: 3.2 MB avail, zram swap_free 0.
- hard2 ended normally t=386: eat phase ended because eat.py (pid 895) was OOM-killed t=326 — Xorg invoked the killer that time but the victim was eat.py (93 MB anon); Xorg survived. 1 activity gone (TurtleArt pid 820, OOM t=310). 0 RESCUE. Session up (Xorg 217 + jarabe 286 running). fill's `gone>=3` break only applies to the open loop — the eat phase's death ended the run.
- Run 1 killed 4, fill recorded 3 gone: RESCUE 821@862, 800@1333, 1136@1510 + OOM 1229@1681. 1136 (26 MB) was a windowless launch fill never tracked; watch stopped it as "largest app".
- apps2 fill argv never recorded (watch died with X first). CSV + fill.py source: 13 start() calls, no eat note → `--apps ≥ 13`, no `--eat`; the earlier `--apps 6 --eat 4` claim for apps2 is unsupported (that ENDED line is hard/hard2's). Detail: report §Anomalies.
- All 5 runs (apps/hard/easy/apps2/hard2) done, each a fresh boot + `pre c`. Evidence: ~/xo-logs/k67-20261230/ — sha256 equal both ends incl. 5 dmesg files. OOM kills: apps 1 · hard 2 · easy 1 · apps2 1 (Xorg) · hard2 2.
- Closeout done: watch stopped (TERM), /root 755 → 700 (A-422 §6), `xo-lock release systems` → lock free. A-420 §5 report written: `workshop/reports/k67-real-memory-wall-2026-12-30.md` — all six answers by command, no cure conclusions, 6 anomalies recorded. Session verified up after hard2: Xorg 217 + jarabe 286 (pid reuse) + zygote 596 with 5 activity children.
- K57: pid 1346236 alive 2h17m at 00:02, lines clean through 00:01 (AbiWord/Calculate/Chat open, signal -47..-49 dBm, battery 100), /usr `cf8ef6b0` stable. Nightly runs to 07:00.

## Resume here
- **K70 DOING (01:00, A-425 ruling).** On .152. Plan: (1) `xo-lock take systems "cron 0100 K70"` + owner-check; (2) stage the cure by command, `.orig` beside each: `xweetx-session` (main's, restarts X if gone + X −500) and the zygote — main's `tools/wp13-zygote/zygote.py` (`d6197e0c`, has the 300-write) in place of `/root/k43-tools/zygote-0.3.py`, run the gate with `SHA_03=<new sum>`; copy main's `tools/memlimit/eat.py` (self-300) too; **activityfactory LEFT OUT** (A-425 §2); (3) restart, §4 check: Home up + two activities: Xorg −500 / jarabe 0 / activities 300, and count activities that miss the zygote; (4) `apps2` = `--apps 60` no `--eat` (**write the command down first**, A-425 §5), then `hard2`, `easy` — fresh boot each, old-vs-new table; (5) `kill -9` Xorg with two activities open: Home back? seconds? screenshot; (6) the files stay on the card, `/root` 700, lock released. Report `workshop/reports/k70-oom-cure-2026-12-31.md`. **K71 next (A-425 §6): `S02zram` at `mem*3/4` then `mem`, `--apps 60` each, table beside K67/K70, then half again + `.orig` back.**
- **A-425 acked** (01:00); **A-424 acked** (00:25). Order (§7): morning XO-4 first (A-422 §4/§5: owner's tone test under the original, `/boot/original-sound.txt` back; then K69 — N98 `zimage.n98` / N99 `zimage.xo4`, one reboot, hear.py + sound-look ×2; owner absent by 11:00 -> K69 without waiting), then K70, K71, then N49 and K62.
- **N49 deferred** (the 00:50 "started" was overtaken by A-425 §7). VM pair up on smarty since 12-28 (n46-vm-a/b, SSH hostfwd 2246/2247 from smarty); re-measure plan ready (`n49-progress-2026-12-30.md` §4; `n49-walk.py` fixed in `fcedde91`).
- **K57 night RUNNING** (to 07:00): pid 1346236, lines `~/xo-logs/k57-night-20261230.txt` (clean through 00:42), lock `cron 2200 K57` (~08:15), speaker muted, dmesg baseline saved. /usr `cf8ef6b0` stable within the night (A-423 §4). Morning: graph-ready table + every new dmesg line.
- **XO-4:** N98 kernel running, bootid `1cd26484…`, Sugar up; rollbacks `zimage.n95`/`zimage.n88` intact; serial capture pid 1251656 → ~/xo-logs/ (contains the BSSID — stays on the agent; if dead: `capture-xo4-serial.py -d /dev/ttyUSB0 -o ~/xo-logs`). No restarts until "hands done"; the owner's hands test can start any time — the lock is the guard. `original-sound.py` on the stick since 06:03 12-30 (sums verified).
- **N99 DONE, staged not deployed** (`~/n99-kernel/` on smarty; report `n99-sound-kernel-2026-12-30.md`).
- **X7 blocked on O10** (Q7P01 firmware DT absent from repo/Pi/smarty; do not substitute Q7C07). **D125** (after K57): X server's view, "finger up" via xo4-hands, uinput pretend-touchscreen. No HOLD line.
