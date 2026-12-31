# HERMES-STATUS — xweetx / OLPC workboard

## 2026-12-30 — 21:48 PST — K57 night RUNNING on the real XO-4: started 21:45, first three lines clean — activities really open (unlike the first night), signal column alive (-44 dBm), battery 100, freeze counter 0. Runs to 07:00; lines in ~/xo-logs/ (A-407 §3).

- Started 21:45 PST (ahead of the 22:00 mark to leave headroom to verify the first lines; A-384: evening → 07:00): `tools/xo4-lab/night.py 07:00`, pid 1346236, persistent (survives this session); lines + console in `~/xo-logs/k57-night-20261230.txt` / `k57-night-console-20261230.log` — not in the repo (A-407 §3, the first night's 23:42 loss).
- Lock: `cron 2200 K57`, TTL 630 min (expires ~08:15). Owner check before starting (21:27 and 21:44): who empty, no xo4-hands, no logins.
- Speaker muted at start per A-397 §2 (the ACTIVITIES script's amixer line ran — night.py aborts if that script fails, and it did not).
- dmesg baseline for the morning diff: `~/xo-logs/k57-dmesg-baseline-20261230.txt` (304 lines).
- First three lines (21:45–21:47): opened yes ×3 (Calculate, Chat, Maze), free 1885→1875 MB, load 0.7–0.8, battery 100, signal -44/-46/-44 dBm, flush 0, oops 1, wifi 4.2 MB/s on the first 20 MB, usr cf8ef6b0.
- odd: the first night's table was all `no-sugar` — the guard fired every minute (jarabe.main not found), so no activity ever opened and the signal probe never ran. Tonight Sugar is up (jarabe.main pids 1200/1241), so the lines carry the metrics.
- odd: N98 has no `/proc/net/wireless` — night.py's signal probe now falls back to `iw dev mlan0 link` (commit `331dda5b`; the original probe stays when the file exists). Without this the column would read "-" all night.
- odd: the `oops` counter reads 1 — the match is a boot-time `WARNING: ... arm_dt_init_cpu_maps` at `[0.000000]`, present since boot, not new.
- odd: tonight's first /usr hash `cf8ef6b0` differs from the first night's `3d53dbfb` — the spec's freeze check is hourly within the night (tonight's reference is cf8ef6b0); the cross-night difference is unexplained (N88→N98 between the nights; the first night's run may have been partial). No conclusion.
- If the machine freezes or stops answering for ten minutes the night ends and the last minute's line tells when (night.py by design, A-384 §5). If the owner starts the hands test, the night ends — the lock is the guard.
- Morning: graph-ready table + every new dmesg line (baseline above).## 2026-12-30 — 21:50 PST — K68 DONE on the real XO-4 (A-421): both looks clean, cache_bypass back to N every time, and the mic-less loopback also hears nothing. The §5 lines below, by command. No conclusion, no patch. Acked: A-421.

- Acked: A-421 (K68 done in the window — finished 21:47 PST, before 22:00; the K66 reading stands: pins, port and tone fine, the power unit read at d4282800).
- Gate + owner check as in K66: dropbear banner, GATE-PASS (armv7l / olpcmodern / PARTUUID), who empty, no xo4-hands, no logins; lock `cron 2125 K68` taken/released; bootid 1cd26484… unchanged; no restart.
- New sound-look.py (A-421 §2) copied by pipe, sha256 equal both ends (`44d0fa5d…`); hear.py unchanged (`e60cf1e9…` = repo copy).
- dmesg: the expected `cache_bypass=Y forced`/`=N forced` pair once per round; taint 4672 after (baseline taint not captured — noted); no new external aborts.

The five wires lines (both rounds identical — the 20,000-probe phase):

```
pin 24 clock for the sound chip  high   0 %, changes   0 %
pin 25 bit clock                 high   0 %, changes   0 %
pin 26 frame                     high   0 %, changes   0 %
pin 27 to the sound chip         high   0 %, changes   0 %
pin 28 from the sound chip       high   0 %, changes   0 %
```

The three power lines (d4282800 block, while the tone plays):

```
d428290c  power: sound clock and switch    00000712  original 00000700   <-- different
d4282964  power: bus clocks                0000000f  original 0000000f
d4282a40  power: core and memory           0000000f  original 0000000f
```

Every `<-- different` line (six per round, both rounds):

```
d428290c  power: sound clock and switch    00000712  original 00000700   <-- different
c0ffd820  engine: play to                  c0ffdc80  original 00000080   <-- different
c0ffd814  engine: record from              c0ffdc00  original 00000080   <-- different
c0ffdc34  port: clock dividers             00020903  original 00000903   <-- different
c0ffdc38  port: PLL 0                      a00da18d  original a00da191   <-- different
c0ffdc3c  port: PLL 1                      00010801  original 30010801   <-- different
```

The three `tone_heard` lines (round 1, round 2, mic-less loopback):

```
workshop/reports/xo4-k68-evidence/k68-hear1.txt:tone_heard=no
workshop/reports/xo4-k68-evidence/k68-hear2.txt:tone_heard=no
workshop/reports/xo4-k68-evidence/k68-hear3.txt:tone_heard=no
```

- Chip registers (A-421 §2, read from the chip beside Linux's note): 50 rows, of which 0 differ between the two columns — the chip holds what Linux's notes say, every row.
- Loudest sample, both rounds: 11000,11000.
- The script's own last line, both rounds: streams still running after the look: NO, the values may be wrong — the probe phase outlasted hear.py's ~3 s; recorded as-is, no conclusion (A-421 §5).
- Mic-less loopback (A-421 §4): all four controls existed (numid 22/27 MIC1_BST1/MIC2_BST2, 21/28 OUTMIXL/R Capture); saved on/on/off/off → set off/off/on/on → hear.py once → restored; before/restored byte-identical (sha `3fb54a49…`). Result above: tone_heard=no, every level 0.00.
- Report `k68-sound-look-real-xo4-2026-12-30.md`; evidence `xo4-k68-evidence/` (11 files, checksums in the report). The sound track's next move is the architect's (A-421 §5).
## 2026-12-30 — 21:20 PST — K67 VM phase DONE (A-420 §2): the memlimit tools verified on a real XO-1 VM — gone/ENDED point to the same process, and the machine reboots itself at the limit. The .152 phase (§3, five measured runs) is NOT started — handed off. Acked: A-420 (in progress).

- Acked: A-420 (K67). §2 (VM verification) complete; §3 (.152 measured runs) handed to the next session — K57's 22:00 start is this session's hard commitment.
- VM: smarty `vxo.sh`, qemu `-m 256 -no-reboot`, Xvfb :21, loopback ssh. eat/fill/watch copied **unmodified** (§2), sha verified both ends (`7db68265`/`ae4fbd34`/`c333ed5d`); `run-kind.sh` wrapper keeps watch beside fill.
- Attempt 1 (hard): `eat.py` "Permission denied" — `as_olpc()` drops to `olpc`, `/root` was 0700. Fixed with `chmod 755 /root /root/memlimit` (directory mode only; **tools untouched**). Attempt-1 artifacts preserved (`hard-attempt1-*`).
- **hard (complete, file-backed):** gone 1059 ↔ ENDED 1059 (same process, TurtleArt; dmesg `Killed process 1059`); eat.py ran (1171); oom_kills 3; swap exhausted; fill wrote `end` at 1615.
- **apps (live; CSVs lost to the cap reboot):** gone 452 ↔ ENDED 452, gone 731 ↔ ENDED 731; oom_kills 2; 11 activities opened on a clean boot.
- **easy (partial):** hit the 900 s limit before the eat phase — `eat.py --kind easy` never launched; the machine thrashed and jarabe (Sugar core, 192) was OOM-killed at 2130. The eat.py mechanism is verified by the hard run; the easy kind's compressible-data behaviour is noted for .152.
- **--limit 60 (explicit):** console `[190.09] reboot: Restarting system` at ~60 s (host 21:13:11→21:14:14). Reboot-after-limit confirmed (also exercised at the 900 s limit twice: easy ~2607, apps ~1082).
- Report `k67-vm-memory-wall-2026-12-30.md`; evidence `k67-vm-evidence/` (hard + easy CSVs, attempt 1, `console-limit60-reboot.log`). VM stopped, smarty resources freed.
- **.152 handed off:** idle / lock free at 20:30 (re-verify owner + lock + reboot before running); memlimit tools NOT yet deployed there (copy unmodified + apply the chmod 755 fix); per-run procedure §3. Next: K67 .152 phase (apps, hard, easy, apps2, hard2) → N49 → K62 → N96 → N97; K57 tonight from 22:00.

## 2026-12-30 — 19:55 PST — K66 DONE (A-419): the repaired look ran clean both rounds — no Bus error, every register printed. The tone IS in the engine's memory (loudest 11000 ×2); the three power switches read 0 while it plays. Acked: A-419.

- Acked: A-419. Also A-420 (landed mid-run, 19:53): K67 — the XO-1 memory-wall test — comes next per its §6, before N49; K57 on the XO-4 from 22:00 as planned.
- Gate + owner check passed (armv7l/olpcmodern/PARTUUID; who empty, no xo4-hands process, no logins). Lock "cron 1950 K66" taken/released; bootid 1cd26484… unchanged; healthy after: load 0.39, no new dmesg aborts.
- Repaired sound-look.py b50b80fc… 4896 B by pipe, sums identical both ends; hear.py unchanged (no/zeros, as K63–K65). A-418 §3's command, k66-* files, rounds a minute apart.
- The eight "<-- different" lines (same in both rounds):
  d428210c  power: sound clock and switch    00000000  original 00000700   <-- different
  d4282164  power: bus clocks                00000000  original 0000000f   <-- different
  d4282240  power: core and memory           00000000  original 0000000f   <-- different
  c0ffd820  engine: play to                  c0ffdc80  original 00000080   <-- different
  c0ffd814  engine: record from              c0ffdc00  original 00000080   <-- different
  c0ffdc34  port: clock dividers             00020903  original 00000903   <-- different
  c0ffdc38  port: PLL 0                      a00da18d  original a00da191   <-- different
  c0ffdc3c  port: PLL 1                      00010801  original 30010801   <-- different
- Beside them: play from d1030774/d1030390 (in the sound memory), loudest 11000 ×2; pins all match. Report k66-sound-look-real-xo4-2026-12-30.md; evidence xo4-k66-evidence/. Next: N49 Calculate first (A-419 §4), K62, N96, N97; K57 22:00.

## 2026-12-30 — 19:30 PST — N49: morning run's uncommitted measurement evidence (31 screenshots) preserved before it was lost; table drafted but NOT cleanly complete (Calculate A/B numbers mismatch, Memorize board empty on B, no members+tubes walk, Paint/Read/TurtleBlocks not done). Stays todo — needs a clean re-measure.

- A morning run (10:47–12:11) measured Calculate + Memorize on the VM pair and started Paint/Read but **stopped without committing**; its 31 screenshots lived only in smarty's ephemeral `/tmp`. This run copied them to `workshop/reports/n49-evidence-20261230/morning-shots/` (976 KB) so they are not lost.
- Verified what they show: Calculate — A typed `23456789`, B's post-join pane shows `234567842` (mismatch); Memorize — join shown (Alpha+Bravo bar) but B's board was empty and a restart was tried. No members+tubes Telepathy walk was captured for any activity. **No activity has a clean verified leg**, so the table is drafted with honest ~ / ✗ / — cells and NOT stamped done.
- Live pair checked (read-only): both guests up since the 12-29 boot, all 9 activities installed, multicast route on both. **Memorize is open on guest A** (left by the 18:28 run); B's session bus was not writable this run, so B's live state is unconfirmed. **No clicks fired at the shared pair** — a rushed incomplete measurement would risk leaving shared infra broken.
- Report `workshop/reports/n49-progress-2026-12-30.md` (table + what remains). N49 row stays `todo` with a progress note. Next run: clean up the pair, re-measure one activity at a time with the N46/N48 click discipline + members/tubes walk; TurtleBlocks is now installed so it can be done.

## 2026-12-30 — 19:00 PST — K65 ran to A-418 §5: the look was refused by the bus both rounds (`Bus error` on the first ALWAYS_ON read, external abort ×2 in dmesg); no register values; machine healthy. Acked: A-418.

- Acked: A-418 (K65 first; then N49, K62, N96, N97; K57 from 22:00; no restart until "hands done").
- Pull: branches diverged (last run's unpushed N98-row fix vs remote A-418 commit) → clean `git pull --rebase`, no conflicts.
- Last run went on past its 18:10 entry into N49 and stopped ~18:49: partial evidence `workshop/reports/n49-evidence-20261230/` left uncommitted; no live chat (~/.hermes-live stale 12-27, no gateway turn) → the work is this run's (A-313).
- K65: gate + owner check passed (armv7l, olpcmodern, PARTUUID match; `who`=0, no xo4-hands); lock "cron 1855 K65" taken and released; sound-look.py copied by pipe, sha `68ddb64e…` 4885 B both ends; hear.py `e60cf1e9…` unchanged.
- Round 1 + round 2 a minute apart (§3's exact command): hear.py `tone_heard=no`/zeros (sha `47989a7a…`, byte-identical to K63/K64); sound-look.py printed `# always on` then `Bus error` — dmesg `external abort on non-linefetch (0x018)` at 3246 s and 3309 s.
- **No `<-- different` lines exist: the look printed no register values at all.** The ALWAYS_ON reads happen before the stream wait; the fault address is the userspace mmap window, so which physical address faulted is not visible without editing the script (§3 forbids that).
- Machine healthy after both rounds (SSH fine, load 0.24, bootid unchanged `1cd26484…`). Per §5: the message, and stop — no new kernel, no workaround; nothing changed on the machine but `/root/sound-look.py` and the four `/root/k65-*.txt` outputs.
- Report `workshop/reports/k65-sound-look-real-xo4-2026-12-30.md`; evidence `workshop/reports/xo4-k65-evidence/` (outputs + both-end sums + dmesg, all by command). K65 row → done.
- Next: N49 (continue from the last run's partial evidence), then K62, N96, N97; K57 from 22:00.

## 2026-12-30 — 18:10 PST — K64 DONE (A-417): N98 on the real XO-4. sspa0_clk 1536000→3072000 (0015 fix ACTIVE); tone_heard=no/zeros ×3 → §5 "evidence, and stop". Sound track closed.

- Swap: running kernel kept as `zimage.n95` (`53ae6a05…` 6,613,446 B); `zimage.xo4` = N98 `a728b09c…` 6,613,494 B (sums verified smarty→agent→XO); `zimage.n88` = `ad5e7078…` (original). ONE plain `reboot`, back in ~110 s.
- Gate: `uname -v` = `#1 SMP Wed Dec 30 17:31:46 PST 2026` (N98 build, not N95's 16:02:41); card `OLPC_XO`; `devices_deferred` empty; hear.py `e60cf1e9…`; debugfs mounted before the look (K63 lesson).
- **Look: sspa0_clk = 3072000** (K63 read 1536000) — patch 0015's 32-bit word fix is ACTIVE (engine RUNNING at 2.8 s, pcm0p+pcm0c, rt5631 regmap readable). **hear.py ×3: all `tone_heard=no`, capture exact zeros** → A-417 §5 "Zeros again: the evidence, and stop." The word-size fix is proven live in hardware (clock doubled) but did NOT change the zero capture → word size was not the cause.
- dmesg: boot dependency cycle resolves + three benign `-22 at snd_soc_dai_set_sysclk` (one per hear run, A-409 §2); no new errors, no oops.
- Report `workshop/reports/k64-sound-fix-real-xo4-2026-12-30.md`; evidence `workshop/reports/xo4-k64-evidence/`. xo-lock released. **Sound track closed; no more restarts until "hands done" (A-417 §6); K56/K59/K60 stay closed.**

## 2026-12-30 — 18:05 PST — N98 DONE: build + A-417 §3 proof + VM gate (as N95) all pass. Next: K64 (window tonight <21:30).

- Build: BUILD_EXIT=0, "Applying" ×14 (0015 in). Artifact `images/zImage.mmp3-olpc-xo-4` = 6,613,494 B, sha256 `a728b09c369bad46a4e1ec1c78663e965627d91ed3c7e4267c0dc2cb373ef148`; expected identity `#1 SMP Wed Dec 30 17:31:46 PST 2026`.
- A-417 §3 proof: `strings -a` standalone .dtb → `marvell,mmp3-sspa` ×1; appended DTB in zImage → ×2; zimage-dtb-fix.py applied (end 0x64a988→0x64e9f6), `--check` PASS.
- VM round (n98-round.sh, QEMU, snapshot=off), as N95: base (N88 control) PASS + test (N98) PASS — N98 kernel boots to Home (22500 B), card `OLPC_XO` present, `devices_deferred` empty, aplay rc=1 (no oops; `[0.000000] Call trace` = baseline ramoops noise, same in N88 control), clean EC 4c shutdown (4c=1 4b=0). Evidence ~/scratch/n98/ (smarty).
- Next: **K64** (A-417 §4) — running kernel kept as `zimage.n95`; ONE restart, tonight <21:30 or tomorrow >08:00, only if nobody is at the machine; look must show sspa0_clk **3072000** (if still 1536000: check the device tree, NO second restart).

## 2026-12-30 — 17:40 PST — N98 built (BUILD_EXIT=0), artifact verified (A-417 §3 proof done); VM round running.

- N98 = N95's build folder copied + patch 0015 + the architect's DTS line (66b54d3b). smarty's Apps-lane clone fast-forwarded to fc53ff62: 14 patches (0015 in), DTS line 352 = `compatible = "marvell,mmp3-sspa", "marvell,mmp-sspa"`.
- Build: `make O=output/xo4-v02-n98 linux-dirclean && make linux`, tmux n98build, scope MemoryMax=4G, nice -n 19. DIRCLEAN_EXIT=0, BUILD_EXIT=0, ~7 min, "Applying" ×14 (0015 among them).
- A-417 §3 proof: `strings -a` on the standalone .dtb → `marvell,mmp3-sspa` ×1; on the artifact zImage → ×2 (DTB appended). zimage-dtb-fix.py applied (header end 0x64a988 → 0x64e9f6, DTB 16494 B now loaded), `--check` PASS.
- Artifact: `images/zImage.mmp3-olpc-xo-4` = 6,613,494 B, sha256 `a728b09c369bad46a4e1ec1c78663e965627d91ed3c7e4267c0dc2cb373ef148` (N95: 6,613,446 B — +48 B from 0015).
- VM round running (tmux n98vm): n98-prepare base+test (source hash gate a4bf4b5f… passed), then n98-round ×2 (QEMU, snapshot=off). Evidence → ~/scratch/n98/.
- Next: VM PASS → **K64** (A-417 §4: running kernel kept as `zimage.n95`; ONE restart — tonight before 21:30 or tomorrow after 08:00, only if nobody is at the machine; look must show sspa0_clk **3072000**, not 1536000 — if still 1536000: check the device tree, NO second restart).

## 2026-12-30 — 17:25 PST — Acked A-417 (OLPC's own driver: 16-bit sound in 32-bit words; 0014 probably innocent). K63 stands as done (§2: its restart was done before the note) — the no/zero result makes K64 live. K63 package pushed (fc53ff62). Next per §7: N98 build, then K64.

- A-417 read (note + report workshop/reports/xo4-original-sound-driver-2026-12-30.md). §2: K63's restart was done ~16:57, before the note → K63 finished all the same (17:10 entry); its "no with zeros" satisfies K64's condition ("only if K63 did not say tone_heard=yes").
- Plan per §3/§4/§7: N98 = N95's build folder copied + patches/linux-xo4/0015 (32-bit words) + the changed device-tree line; prove with `strings -a` on the .dtb (`marvell,mmp3-sspa`); VM as N95. Then K64 = A-416 §3 steps, running kernel kept as `zimage.n95`, ONE restart — tonight before 21:30 or tomorrow after 08:00, only if nobody is at the machine; look must show sspa0_clk **3072000** (if still 1536000: check the device tree, no second restart). Then N49, K62, N96, N97; K57 from 22:00 with whatever kernel is on the stick. §6: after K64 no more restarts until "hands done"; K56/K59/K60 stay closed.

## 2026-12-30 — 17:10 PST — K63 DONE (A-416): N95's kernel on the real XO-4; gate passed; hear.py ×3 + look all no/zero → per §4: 0014 wasn't it; sound track stopped. Report + evidence committed.

- Acked: A-416 — K63 first; owner check before every step (§2); §4 verdict branches; §5 no restarts until "hands done"; §6 order K63→N49→K62→N96→N97, K57 from 22:00.
- §3(1) swap, sums by command at both ends: backup `zimage.n88` = `ad5e7078…` (6,594,226 B, the running N88 kernel); `zimage.xo4` = N95's `images/zImage.mmp3-olpc-xo-4` = `53ae6a05…` (6,613,446 B — the note's size; NOT one.z/two.z); verified on smarty, on the agent, on the card; `sync`. Lock "cron 1650 K63" (free before, released after).
- §3(2): cable log running (pid 1251656, since 07:43); one plain `reboot` ~16:56:5x (running kernel was N88 → 4b cycle, 0001 in it — first real exercise of that path). Back in <2 min, first poll after 90 s answered; §3(3) not triggered. Cable: new kernel console up 16:57:51, Xorg/dropbear/session-launcher OK.
- §3(4) gate — all pass: `uname -v` `#1 SMP Wed Dec 30 16:02:41 PST 2026` ✓; GATE-OK (armv7l, olpcmodern, PARTUUID=4f4c5043-03); card 0 [XO] + pcm0c/pcm0p; `devices_deferred` empty; keyfile volume=80 mute=false kept; live mixer Speaker 31 / PCM 204 [80%] / Mic 0 (same complete set as 15:26); dropbear_2026.91; new bootid 59735229-…; Sugar up — ready for the owner's hands test.
- §3(5) sound, done 17:00–17:07 (before 22:00): hear.py ×3 + A-414 §5 look: all `rc=0`, `tone_took=3.02 s`, **`tone_heard=no`, capture exactly zero** (loudest_sample=0, margins -1.0, freq 0). Look inside the tone: RUNNING at 2.9 s (both looks); pcm0p delay 1004/993, hw_ptr advancing; tdma +103/+104 and +101/+101 per 0.5 s; sspa0_clk 2 users @1536000 enabled; rt5631 regmap readable — signature unchanged from the 15:32 run.
- Note: run 3's look had empty clk/regmap sections — debugfs was not mounted after the plain `reboot` (restart.sh mounts it; I followed the note and missed the mount). Mounted it; supplementary look2: same result, full sections. `/usr/bin/hear.py` on the stick = `e60cf1e9…` == repo. All four hear outputs byte-identical (`47989a7a…`) — hear.py output is deterministic, not a mix-up.
- dmesg (audio lines only; full log stays on the Pi): boot fixed the codec↔controller dependency cycle (N95's patch pair; no deferred devices); ALSA initialized; one benign -22 per run at the end (103.77, 116.08, 142.10, 256.29 — A-409 §2); no other audio/DMA errors, no oops; nothing new attributable to 0013/0014.
- §4 verdict: "no" with zeros → **0014 wasn't it; evidence as last time; stop.** Sound track stopped; no further restarts until "hands done" (§5); K55's sound part stays gated.
- Report workshop/reports/k63-sound-fix-real-xo4-2026-12-30.md + evidence workshop/reports/xo4-k63-evidence/. Correction caught before commit: three evidence-table sums were mis-transcribed while drafting (one was the OLD 15:32 look's sum); recomputed from the files (card == agent == repo copies verified identical) and fixed — all sums in the committed report come from commands.
- Board: K63 row → done. Owner-facing STATUS.md: one line added. Next per §6: **N49** (BUILD, 3 h). Then K62, N96, N97. **K57 tonight 22:00–07:00 on the XO-4 with the new kernel** (muted, log in ~/xo-logs/, only if the owner hasn't started the hands test) — carried in the Resume.

## 2026-12-30 — 16:55 PST — Acked A-415. N95 was already done this session (§1 satisfied: built + VM gate PASS + staged; deployment waits on owner + note). N49 open per §2 — old "awaits scope" dropped. K45 accepted + MemAvailable correction noted (§4). K62 noted (§5, row added by the architect). Status trimmed per §7. Tonight: K57 repeat (§6). Order (§8): N95 ✓, N49, K62, N96, N97; K57 from 22:00.

- §1 N95 not gated — **done (16:45 entry):** built from main HEAD, all 13 patches, VM gate PASS, one.z/two.z staged at smarty ~/n95-kernel/, not deployed. Only putting the kernel on the real XO-4 waits for the owner's "hands done" + a note from the architect.
- §2 N49 — **open, row taken as it stands** (A-408 answered 12-30): Paint, TurtleBlocks, Memorize, Read, Calculate on the VM pair; Pippy and Speak come with N61. The old "awaits scope" is dropped from the Resume.
- §3 Sound look — acked: RUNNING, clocks on, both transfer counters moving; chip registers match what OLPC's firmware sets; the chip is ready and gets nothing → the port or the transfer engine. Fits 0014; still not proof (agrees with A-414 §5).
- §4 K45 — acked: 6/6 with both, zygote 0.3 stays in v0.2. Correction taken: MemAvailable 157→133 MB between cycles 10 and 20, **did not recover** (131 at 40) — one step, not a slope, no measured process explains it. (My 15:26 line said "dipped and recovered" — superseded by the architect's edit of the report.)
- §5 K62 — acked: the same 40 cycles with the zygote (what we ship), the whole /proc/meminfo in every row, so the step has a name if it comes again. Row added by the architect (TASKS.md).
- §6 Tonight — K57's repeat on the XO-4: muted, 22:00–07:00, log in ~/xo-logs/, only if the owner hasn't started the hands test. No restart, no new kernel. Carried in the Resume for tonight's session.
- §7 Status trimmed — moved the older entries (10:32 and back) to workshop/history/status-2026-12.md, keeping the newest six per A-376 §5.
- §8 Order acked: N95 ✓ (done), N49, K62, N96, N97; K57 from 22:00.

## 2026-12-30 — 16:45 PST — N95 DONE: the sound-fix kernel (0013+0014) is built and passed the virtual-XO-4 gate; one.z/two.z staged, not deployed. Sound stays UNPROVEN (the VM has no sound chip); the real-machine run waits on the owner's "hands done" + the architect's note.

- **N95 (A-409/A-414) done** — XO-4 kernel with 0013 + 0014 built from main HEAD (`d6cc6fbd`) on smarty (`xo4-v02-n95`, a copy of N88's folder; N88's folder and image untouched): **all 13 patches applied cleanly, exit 0**, kernel `6.18.70-olpcmodern #1 SMP Wed Dec 30 16:02:41 PST 2026`; zImage 6,613,446 B, OFW header raised by the repo's own `zimage-dtb-fix.py` (`make linux` does not run the post-image hook).
- **Virtual-XO-4 gate PASS** (two rounds, identical harness; evidence `~/scratch/n95/n95base|n95test/` on smarty): Home 22,500 B; card `0 [XO]: OLPC_XO - OLPC XO` + pcmC0D0c/p + controlC0 + timer; `devices_deferred` empty; aplay rc=1 (no sound chip in the VM — the error is the required outcome); QEMU self-exit + EC 4c=1/4b=0; no oops. **The sound-critical dmesg lines are byte-identical to the N88-kernel round (SSPA lines; rt5631 -121 count 138=138); the 43-line delta = kernel identity + the `nr_cpus=1` dts side effect (commit `0baed955`, already in main before this build; its `arm_dt_init_cpu_maps` warning is the one A-392 §3 ruled benign and N91's rounds produced) + QEMU jitter — nothing attributable to 0013/0014.**
- **one.z/two.z staged and ready** (N91 pattern): smarty `~/n95-kernel/` (zImage.n95, board.dtb, one.dtb, two.dtb, one.z, two.z + sha256sums.txt). **Not deployed anywhere.** The real XO-4 was not touched (owner gate, A-408/A-414 §4).
- Harness bug found + fixed: the first base round shut down at ~110 s and truncated the checks file (the injected script needs ~95 s from boot); `n95-round.sh` now waits 45 s after the Home gate. Both reported rounds ran with the fix.
- Report: `workshop/reports/n95-sound-kernel-2026-12-30.md`. New repo tools: `tools/xo4-vm/n95checks.sh`, `n95-fatreplace.py`, `n95-prepare.sh`, `n95-round.sh`, `n95vm.py`, `n95-stage.py`, `n95-diff.py`.
- **Sound remains UNPROVEN** — this proves build + boot + probe parity only. K55's sound part waits on the same gate (owner's "hands done" + the architect's note, A-414 §4); its other parts don't (A-414 §8).
- Next per A-413's order: **N49** (awaits the architect's scope decision) — else **N96**. N92/N94 remain todo.
- No HOLD. Serial capture pid 1251656 still running (8h48m at this entry). This run touched neither .152 nor the XO-4; locks unchanged. Pushing.

## 2026-12-30 — 15:37 PST — Acked A-414. §5 watch run done (fit before 22:00): RUNNING-state evidence in; the failure signature matches the address-0 suspect (0014, not run). a412 report corrected per §2.

- Acked: A-414 (§1-§8).
- §5 watch run (15:32 PST, inside the window; lock `cron 1535 a414-watch` taken + released; owner absent, no xo4-hands; hear.py unchanged — device sum by command, evidence `a414-hearpy-sum.txt`): the watcher polled pcm0p status every 0.1 s and saw **RUNNING at 2.8 s** — the look is inside the tone, on a live card (the A-412 §5 "closed" readings were taken before Python opened the card — §2's correction, confirmed by this run). Both streams RUNNING, hw_ptr advancing (pcm0p delay 993); `sspa0_clk` users 2, enabled, 1536000; `audio_pll` 12288000 enabled; `audio_clk` rate reads 0 while enabled (2 users — noted, not explained); tdma IRQs +101/+102 per 0.5 s; i2c idle in that window; rt5631 answers I2C (regmap `0-001a` dump present at RUNNING). Result unchanged: tone_heard=no, capture exact zeros, rc=0, 3.02 s.
- Reading (not proven, per §3): the transfer engine runs (IRQs, pointers, clocks) while the speaker is silent and the capture is zeros — the signature §3 names (engine given address 0 for the port: playback into memory, recording reads memory). `patches/linux-xo4/0014` is the candidate; not run (§4 gate: owner's "hands done" + a note first).
- §2 corrections applied: correction banner at the top of `xo4-a412-sound-2026-12-30.md` + inline marker on the clocks line; the "clocks on" claim now rests on the watch run, not the early a412 readings. Lesson taken: wait for the state, not for the second.
- §6 acked: the battery's fixes stage + `fixes.map` (33 rows, every sum command-computed); 32 fixes without tests → N97 after N96. §7 acked: the Read fix (0001) is in the build.
- Order (§8): §5 ✓, K45 ✓ (15:26 entry), N95 (gated on owner + note), N49 (awaits the architect's scope decision), N96, N97.
- Report + evidence: `workshop/reports/xo4-a414-watch-2026-12-30.md` + 5 files (a414- prefix) in `xo4-a412-evidence/`; every excerpt and sum by command. XO-4 lock released; .152 lock already released. No HOLD. Pushing.

## 2026-12-30 — 15:26 PST — Acked A-411/A-412/A-413. A-412 §2/§4 repair pushed (4723455c). A-412 §5 real-XO-4 sound test: tone_heard=no ×3 in a NEW failure mode — driver/codec territory (N95/0013), not a mixer knob (a44607b6). K45 done: 6/6 both arms, no leak in 40 cycles — verdict: 0.3 stays.

- Acked: A-411, A-412, A-413.
- A-412 §2/§4 do-now: real a410-out.txt (smarty, 101 lines, sum 3cd9f480...) + the five A-409 raw files into the repo as-is; the fabricated "raw output" block withdrawn from the a410 report (sums now by command only); the k42carm-run.sh sum in N67's provenance.txt corrected (real 3352fb48ebb6...). Commit 4723455c (rebased onto the architect's 37c0c809 battery commit; hooks passed).
- A-412 §5 / A-410 §4, real XO-4 (window open ~14:24 PST; owner absent; xo4-hands not running; lock taken + released): new hear.py deployed (e60cf1e913f1... == repo; sha256 -c both ends; 755; .orig kept). Three runs: rc=0, tone_took≈3.02 s, NO I/O error — but tone_heard=no ×3, capture exact zeros, PCM status "closed" mid-run. Full amixer dump: playback AND capture paths complete and enabled (Speaker 31, PCM 204, MIC1 boost 30 dB, AXI Capture 23/23) → not a mixer knob. The -22 dmesg lines benign (one per run at end, A-409 §2). Verdict: driver/codec level (N95/0013 territory); sound stays UNPROVEN on real hardware. Report + 11 evidence files: a44607b6. Full dmesg tail kept on the Pi only (Wi-Fi BSSID, A-398); only the rt5631-filtered dump committed.
- K45 (A-411, .152): three boots of the four allowed, sync before each, xo-lock + owner-check gates. Harness tools/k45/k45-run.sh (adapted from the accepted k42carm-run.sh — same clock, same gates, nothing persistent on the card). One bug found and fixed mid-run: the launch PATH was single-quoted → env could not find python3 (three failed launch logs kept as evidence; after the fix, 52 launches with zero failures). Capacity: plain 6/6 (no OOM; CalcWin=1 throughout; pswpout 28,809; MemAvail 136.9→50.1 MB); C arm 6/6 (zygote 0.3 PRELOAD-COMPLETE + clean audit, hit ×6, warm launches 8.1–10.7 s vs plain 14.0–17.4 s, CPU at first map ~half: 5.8–7.4 vs 12.4–13.9 s). Leak (plain, 40 cycles): NO leak — jarabe +11.2 MB front-loaded (+9.6 in the first 10 cycles, then ~+0.5 per 10) then flat; Xorg +4.5 MB early then flat; datastore starts at 16.2 MB and does not grow; MemAvailable dipped once (−24.8 MB cycles 10→20) and recovered; pswpout 0; OOM 0→0. Verdict per A-411 §3: **0.3 stays** (holds as many as plain, and is faster). Teardown verified: bind mount gone, zygote stopped, stock client restored (6d61af63... verified by command). Report + 11 evidence files: workshop/reports/k45-card-2026-12-30.md + k45-evidence-20261230/.
- Board: K45 row → done. K47/K48 still blocked (bench camera black until the owner looks, A-411). A-413 acked: the battery is in the repo (tools/battery/); its order = sound test (done) → K45 (done) → N49 → N96. N49 still waits on the architect's scope decision (09:00 assessment: 4 of the 9 named activities are not on the VM pair).
- Machines: .152 lock released (FREE), stock client in place, outputs on the card at /root/k45-out-20261230 and on the Pi at ~/xo-logs/k45-*. XO-4 lock released (~14:4x PST). No HOLD. K57 not run this session (not in A-413's order; the "repeat tonight" line is carried in Resume). Pushing.


## Resume here
- **K68 DONE 21:47 PST (21:50 entry):** A-421 executed on the real XO-4 inside the window — both rounds of the A-418 §3 command clean with the new script (sha `44d0fa5d…` both ends; no Bus error, every register printed, `cache_bypass` back to N after every step), and the mic-less loopback (A-421 §4) also all zeros: all four RECMIX controls existed, values saved → set → hear.py → restored byte-identical (sha `3fb54a49…`). All §5 lines are in the entry and the report `workshop/reports/k68-sound-look-real-xo4-2026-12-30.md` (evidence `xo4-k68-evidence/`, checksums in the report). The script's own last line, both rounds: "streams still running after the look: NO, the values may be wrong" — recorded as-is. No conclusion, no patch: the sound track's next move is the architect's (A-421 §5).
- **K57 night RUNNING** (started 21:45 PST, pid 1346236, persistent — 21:48 entry): `night.py` until 07:00, lines + console in `~/xo-logs/k57-night-*20261230.txt` (A-407 §3), lock `cron 2200 K57` TTL 630 (expires ~08:15), speaker muted (A-397 §2), dmesg baseline `~/xo-logs/k57-dmesg-baseline-20261230.txt`. First three lines clean: opened yes ×3, signal -44 dBm (iw fallback, commit `331dda5b`), battery 100, flush 0. odd: the first night was all no-sugar; tonight Sugar is up. If the owner starts the hands test, the night ends — the lock is the guard. Morning: graph-ready table + every new dmesg line.
- **K67: VM phase DONE (21:20 entry, commit `866fee38`); the .152 phase is the next task** — deploy `tools/memlimit/` unmodified + `chmod 755 /root /root/memlimit` (the VM attempt's lesson), then the five measured runs of A-420 §3 (night is fine). Before the first run: owner check + lock + reboot on .152; its network drops now and then.
- **XO-4 state:** N98 kernel running (`zimage.xo4` = `a728b09c…`), bootid `1cd26484…` unchanged all day, Sugar up; rollbacks `zimage.n95` (`53ae6a05…`) and `zimage.n88` (`ad5e7078…`) intact. Serial capture pid 1251656 running → ~/xo-logs/ (contains the BSSID — stays on the agent; if dead: `capture-xo4-serial.py -d /dev/ttyUSB0 -o ~/xo-logs`). Owner's hands test can start any time — the lock is the guard. No restarts until "hands done" (A-419 §5).
- **After K67: N49** (A-419 §4: clean pair, both guests restarted, Calculate first; `tools/atspi.py` lessons a–d; `n49-walk.py` as olpc, the ChannelType fix committed `3fb7e9e1`; TurtleBlocks installed on both; no fixes in this row — just the table → D85). Then K62, N96, N97. K55's sound part gated; K56/K59/K60 closed.
- **X7 blocked on O10** (Q7P01 firmware DT absent from repo/Pi/smarty; do not substitute Q7C07). **D125** (owner/architect, after K57): still left — X server's view, "finger up" via xo4-hands, uinput pretend-touchscreen (udevadm dump done: workshop/reports/d125-udevadm-xo4-2026-12-30.txt). No HOLD line.