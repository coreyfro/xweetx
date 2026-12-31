# HERMES-STATUS archive — moved 2026-12-31 ~07:40 PST

The three oldest entries of `workshop/reports/HERMES-STATUS.md`, moved out to
keep the live file under the 30 KB reading limit (HERMES-START rule: over
30 KB → move the oldest parts here, same commit). Newest-first order
preserved; the live file's newest entry is at its top.

---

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