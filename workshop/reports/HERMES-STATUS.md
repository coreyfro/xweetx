# HERMES-STATUS — xweetx / OLPC workboard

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
- **N49 DOING (00:50):** clean re-measure of sharing on the VM pair (n46-vm-a/b on smarty, up since 12-28, SSH via hostfwd 2246/2247): Paint, TurtleBlocks, Memorize, Read, Calculate — per `n49-progress-2026-12-30.md` §4. Clean baseline first (Memorize open on A; B's session unconfirmed). Per activity: launch on A from the Journal (child path), one XTEST Share click (NO AT-SPI client connected while firing, fresh process per find/dump), confirm B's Neighborhood, join, members+tubes walk (`n49-walk.py` as olpc on each guest), move shared state, screenshot each pass. Evidence -> `workshop/reports/n49-evidence-20261231/`; commit+push per activity. A-226: TurtleBlocks end-to-end fail -> propose `max_participants=1`; Read -> dig salut's stream-tube acceptance for `SocketAccessControl.LOCALHOST`.
- **K70 ask (00:50):** §3 stop-and-report met — activityfactory on the card is .pyc only (0007 cannot patch); gate zygote pinned = pre-cure (`1c93f4c6` = repo wp13 at `08a20628`, no 300-write; main `d6197e0c` has it) -> no path gives activities adj 300, §4 would fail. **Question for the architect: stage the repo's current zygote.py as the gate's zygote for K70?** Readiness (00:20): xweetx-session ✓, S40xorg ✓, xorg.pid ✓ = 217. If answered, order unchanged: **morning XO-4 first** (A-422 §4/§5), **then K70 on .152** (§3–§6: three files via command with `.orig` beside each; check Xorg −500 / jarabe 0 / activities 300; apps2/hard2/easy fresh boots, old-vs-new table; `kill -9` Xorg with two activities open — Home back? seconds? screenshot; leave the three files, `/root` 700).
- **A-424 acked** (00:25). §1 done. §7 order stands.
- **K57 night RUNNING** (to 07:00): pid 1346236, lines `~/xo-logs/k57-night-20261230.txt` (clean through 00:42), lock `cron 2200 K57` (~08:15), speaker muted, dmesg baseline saved. /usr `cf8ef6b0` stable within the night (A-423 §4). Morning: graph-ready table + every new dmesg line.
- **N99 DONE, staged not deployed** (`~/n99-kernel/` on smarty; report `n99-sound-kernel-2026-12-30.md`).
- **XO-4:** N98 kernel running, bootid `1cd26484…`, Sugar up; rollbacks `zimage.n95`/`zimage.n88` intact; serial capture pid 1251656 → ~/xo-logs/ (contains the BSSID — stays on the agent; if dead: `capture-xo4-serial.py -d /dev/ttyUSB0 -o ~/xo-logs`). No restarts until "hands done"; the owner's hands test can start any time — the lock is the guard. Morning per A-422 §4/§5: owner's tone test first (`original-sound.py` on the stick since 06:03 12-30, sums verified), then K69; owner absent by 11:00 -> K69 without waiting.
- **X7 blocked on O10** (Q7P01 firmware DT absent from repo/Pi/smarty; do not substitute Q7C07). **D125** (after K57): X server's view, "finger up" via xo4-hands, uinput pretend-touchscreen. No HOLD line.
