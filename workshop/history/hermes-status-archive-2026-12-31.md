# HERMES-STATUS archive — moved 2026-12-31 ~07:40 and ~08:15 PST

The oldest entries of `workshop/reports/HERMES-STATUS.md`, moved out to keep the
live file under the 30 KB reading limit (HERMES-START rule: over 30 KB → move the
oldest parts here, same commit). Newest-first order preserved; the live file's
newest entry is at its top. Two moves so far: ~08:15 took 01:20 / 01:00 / 00:50;
~07:40 took 00:36 / 00:25 / 23:55.

---

## 2026-12-31 — 01:20 PST — .152 lost network after the K70 §4 reboot (A-178: three witnesses); K70 staged + locked, machine-blocked; N49 next

- K70 staging done before the reboot: all four files on the card, sha both ends, `.orig` beside each — zygote `d6197e0c` → `/root/k43-tools/zygote-0.3.py`, xweetx-session `5ba8ea68` → `/usr/bin/xweetx-session` (755), k45-run.sh `69a8abc2`, eat.py `0e42ab23`; activityfactory left out (A-425 §2). Commands written down first in `reports/k70-oom-cure-2026-12-31.md` (A-425 §5). Lock `cron-0100-k70` held (TTL to 06:00). Owner-check rc=0 before staging.
- The §4 fresh reboot never brought SSH back. **A-178 three witnesses:** network NO ("Destination Host Unreachable"; full subnet sweep found no new lease — .147/.150/.233 are not the card); cable N/A (it is on the XO-4, and nothing seen there says anything about this XO); **screen: Sugar is up** (two bench-cam frames 01:06/01:09 identical — ring of icons around a centre glyph on teal; the camera works now, A-411's "black" is over). The machine booted; its network did not (mailbox: "the .152 network drops once in a while").
- Per A-178: .152 left alone. Staged files are harmless and reversible (`.orig` beside each); lock stays held — K70 resumes at §4 the moment the card answers. Watcher polling SSH every 60 s (pid 1369663, ~50 min). No power path for .152 is documented — not power-cycling it remotely.
- **N49 next** — the next task that does not need .152 (A-178). A-425 §7's order (morning XO-4 → K70 → K71 → N49 → K62) stands for the morning; K70/K71 are machine-blocked until .152 answers.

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