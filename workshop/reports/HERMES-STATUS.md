# HERMES-STATUS — xweetx / OLPC workboard

## 2027-01-02 — 09:05 PST — cron (08:20 run): **N119 DONE: 155/155 PASS + sabotage 5/5; both red runs kept per A-473 §1. K89 DONE: mic alone records once the clock starts earlier (switch 4; 1/2/3 too). A-473 acked.**

- **Pull:** diverged (local N119 report vs origin's `f9f8b742` + `78c161c9`); rebased clean, pushed. HERMES-NEXT changed: A-473 (acked). HERMES-START unchanged. Live stale (12-27): this run owns the work.
- **Run #3 verified on smarty before committing** (check, don't redo): START 07:55:50, END 08:14:55, `LANG_EXIT=0`, 155 pass / 0 fail; sabotage log: all five noticed; evidence shas equal both ends (`aed676b3…`, `d3afd96d…`).
- **A-473 §1 done:** report names both red runs — #1 (06:10) 63/155 (57 shell + six translation faults, not recurring in #2/#3), #2 (07:11) 62/155, all shell; cause MIT-SHM `BadShmSeg` on `XShmAttach`, fix `4fba5b6c`. Completion window corrected to the real times.
- **The 08:00 run's uncommitted run-#3 section** verified against smarty and committed (A-469 §2 pattern); report + `n119-evidence/` + board (N119 → done) committed and pushed.
- **K89 DONE** — found half-done by the 08:00 run (stick swapped 08:02, one restart, booted 08:03:56 onto the N116 lab kernel `4be9a752…`; tools in `/root/k89/`, shas = repo). This run: gate OK, `sound-try.py` ×2 identical — switch 0 pure silence (known K88/K78), **switches 4/1/2/3 all work: starting the clock earlier alone is enough**, no setting rewrite required; `hear.py` once = the documented mic-first known signature (same as K55's on N99 — not a regression); one boot-time ARM WARNING (same as N116's VM rounds). Lab kernel stays (switch verified 0), `zimage.n99` kept. Report `reports/k89-sound-mic-alone-2027-01-02.md`, evidence `reports/k89-evidence/`. No serial capture was left for the 08:00 restart (noted in the report).
- **Next:** N120 (release files, smarty) → K92 (A-472 §4–5); N122 open after N119 (A-473 §4, P1); the real XO-4 keeps 6.18.70 until K95. The K89 fix is the architect's (A-463 §3).
- **Acked: A-473.**

## 2027-01-02 — 05:46 PST — cron (05:00 run): **K90 DONE: the activity on screen was never closed (4/4 kills hidden); 10-open snapshot exactly as A-463 §6. N115 DONE: 3/3 PASS. Card back to release state.**

- **Pull:** ff103611 at start; architect's `767be83c` (155-language walk test + i18n patches 0017–0021) and `67da6339` (Listen, a music player) landed mid-run; notes/board untouched by both — rebased onto both, pushed as `3a575f7c`. No NEXT/START changes since the A-471 ack (01:40).
- **K90 DONE (A-463 §6).** Patch 0020 applied on smarty (patched `shell.py` `001b05cc…` = byte-identical to the N112 tree), compiled with the card's python3.14, installed at both pyc targets (`.orig` kept `fc5835ef…`, mode 644), constants `300 40 700` verified headless. earlyoom = K87's binary (`b0664cc9…`), architect's exact command; an adj sampler (2 s) was added for the snapshot evidence — its epochs anchored through the four kill events, four anchors within 1 s.
- **Run zygote24 (05:14–05:26, release kernel 6.18.70-olpcmodern, release half-RAM zram — A-470 §4(a) restored it after K91; K87 had the big zram):** 12 opens; earlyoom closed 4 — **all hidden** (TurtleArt 3927 adj 420/badness 1082, Terminal 8912 540/1129, AbiWord 1701 620/1139, Oficina 2709 580/1122): **the activity on screen (300) was never closed**; the two longest-hidden went first at the 576 s double kill; under moderate pressure the largest hidden went first (badness weighs RSS). 0 kernel OOM kills, 0 visits over 10 s. Earlier first close (6 open vs K87's 12) = the zram difference, not the patch.
- **10-open snapshot (uptime 503): exactly one 300 (on screen) + a 340→620 hide-time ladder — A-463 §6's expectation met exactly.** One observation: Calculate's t=475 visit did not re-front it (suspect the transient zygote child pid 13964 at t=440, benign ENDED) — no effect on the outcome.
- **Card back to release state (K87 cleanup pattern, A-460 §4):** pycs restored from `.orig` at both targets (`.orig` removed), K45 harness torn down (mount gone, wrapper `6d61af63…`, zygote down, no socket), earlyoom + sampler + test files removed, `/etc/default` (`378592d8…`/`d26fad12…`) + `S02zram` verified = release. Card healthy (metacity one pid, jarabe running). Run data left in `/root/memlimit-out/zygote24-*` (precedent: zygote1–23). Locks: none held.
- **N115 DONE (A-461):** `var-618-vm.xo1` (6.18.70-olpcmodern) + N112's i586 musl gcc, qemu-fixed lane — **3/3 runs rc=0, 45 ok + 0 fail + `xo-buttons: PASS` each**. Evidence `n115-evidence/run1-3.log`; completion section appended to the 01-01 report.
- **Commit+push:** K90 report + `k90-evidence/` (8 files), N115 evidence + report section, board (K90, N115 → done), status.
- **Next:** K89 opens 08:00 PST (A-471 §4 order; window 08:00–22:00, no noise). Then K55's rest (the launch-time part; the sound part waits for the architect), K83 hands. N81 remainder = own CARD row (owner confirm); N118 blocked on N81+K89.

## 2027-01-02 — 04:50 PST — cron (03:50 run): **N101 first starts DONE, both PASS. N81 VM boot PASS: 7.3.11 → Home → shutdown, 0 oops. Evidence + reports committed.**

- **Pull:** 2945c61d..c7ffd3b0; no NEXT/START notes (A-471 acked 01:40). Architect 69275574 landed mid-run (build tools out of the image; N101 sources 363/365 match, sharing tests hold) — rebased onto it. Live ~6d stale → ran per A-18/A-321.
- **N101 first starts DONE, both PASS.** XO-1: SSH up, full session, wizard on screen. XO-4: Home 22671 B, 4c=1 4b=0, 0 oops. Report `n101-first-starts-2027-01-02.md`; board done.
- **A-471 §2–3 evidence committed (4cc686f3); §3 re-run 130→15 diffs (all explainable).** Canonical SD sha 212b9504 (battery 59137c24 was mid-build).
- **N81 VM boot PASS:** `var-7311-vm.xo1` (06616313, 6.19 MB, gates ok) from 7.3.11 src + N81 config + qemu fragments; k73 module tree (13 .ko) injected into staged rootfs copy (9e9e51d4).
- **N81:** `7.3.11-olpcmodern-k73` full session, 0 oops/warn; wizard→Home (Tab+Return + click); direct boot to Home on qemu-fixed (N74); clean halt on poweroff. Idle MemAvail 157 MB.
- **Card modules vermagic-reject on VM kernel** (GEODE vs 586MMX) = TEST-ONLY fragment by design; .152 card kernel+modules match.
- **N81 remains:** .152 three-boot benchmark = own CARD row (card write = owner confirm); XO-4 half waits D122. K89 not reached (08:00 PST gate).
- **Commit+push:** N101 + N81 evidence/reports/board/status. Report `n81-7311-vm-boot-2027-01-02.md`.

## 2027-01-02 — 03:55 PST — cron (03:20 run): **K91 DONE: AR + EN proven through the UI on the clean card; EN country corrected to United States; every restart gate 0. v0.1.1 unblocked.**

- **Pull/notes:** up to date (82409379); no note newer than A-471 (acked at 01:40). ~/.hermes-live stale (12-27) — this run owns the work.
- **The 02:30 run finished the AR + EN rounds but died before committing** (grabs in .152:/root/k91f-18..55). Its `systems` lock had no live process — released; `cron 0320 K91-AR-EN` taken (TTL 90).
- **AR verified** (full size): Language page in Arabic chrome (`k91f-35`) + Calculate full UI in Arabic (`k91f-41`) — the 23:10 run's two open grabs, closed. AR restart gate retroactive: 0 wm-fail.
- **EN verified** (`k91f-49/52`) — but the 02:30 run clicked country **India** (vision mis-click; "United States" was a visible row in the same list).
- **EN country corrected through the UI:** country → United States → ✓ → Restart now (`k91f-58..60`); the UI wrote `.i18n` = `en_US.utf8`.
- **Gates after the correction restart:** metacity = 9575 (one number); newest shell.log wm-fail = 0; the new session dir's log = 0.
- **All four session logs on the card read 0** wm-fail — §4(e) holds for every restart (JA, AR, EN, EN-US). Home clean after restart (`k91f-61`).
- **Findings for the architect (none block v0.1.1):** Calculate's Clear key stays English under AR chrome; a red rectangle in Calculate's sidebar; country names stay English in the AR list.
- **K91 marked done** on the board; O24 (owner's card write/publish) unblocked. Report `reports/k91-i18n-2027-01-02.md`; 15 grabs `k91f-29..61` committed. Lock released.
- **Next:** N101 first starts on both virtual XOs (+ A-471 §2–3 evidence copies), then N81 on the virtual XO-1. K89 from 08:00 PST.

## 2027-01-02 — 01:40 PST — cron (01:40 run): **K91 final round: .152 clean + restarted; Japanese proven end-to-end through the UI. AR/EN rounds next.**

- **A-470 §4(a)-(b) executed.** Clean .152: two full reboots. Checklist green: no sugar-activity3 mount, release wrapper sha `6d61af63…`, no zygote, `/etc/default` = release byte-for-byte.
- **Only restoration: S02zram** (card had full-RAM disksize; release = `mem / 2`) restored from `.orig`; zram runtime now 117485568 B. Release refs pulled by command: debugfs cat from the N114 image's part1 (ext4 rootfs).
- **JA through the UI:** F1 → owner icon → My Settings → Language → dropdown → 日本語 → ✓ → "Restart now" clicked. Gates: metacity = 1 (1485); newest shell.log wm-fail = 0 (was 2345 before the round).
- **JA Write:** pasted `漢字とひらがなとカタカナ、日本語のテスト。` (tb-clipowner + ctrlq v) — kanji/hiragana/katakana/、。 all render, no tofu (k91f-14). Write runs the release wrapper (pid 1992).
- **JA Calculate:** full UI with buttons — ラベル field, クリア key, すべての等式 dropdown (k91f-17). Closes the k91-21 open item (prior round only caught the start screen).
- **Findings:** Home ring is icon-only + reorders between sessions; vision pixel coords unstable → click-and-verify; `ctrlq.py` generalized (optional keysym, Ctrl+V proven); two idle dbus-launch orphans after restart (no WM involvement).
- **A-470 §3 note stale:** the card's sugar-activity3 was already the release wrapper (no cc0ab344 test client) — a prior run restored it; re-verified after the reboot.
- **Pushed after the JA round** per A-470; 10 `k91f-*` grabs committed; no camera. **Next:** AR (Language page + Calculate — closes the prior round's two open Arabic-chrome grabs), then EN, then board/status. Lock held (TTL 90).
- **A-471 acked** (read after rebasing over the architect's 36bd18a5): N101 image accepted — **libgstgtk not needed** (switched off in `external.mk`; rule-12 question closed); the four sharing tests pass at the architect's; **K91 stays first**. N101 evidence items (A-471 §2–3) queue after this round's AR/EN.

## 2027-01-02 — 00:55 PST — cron (00:40 run): **N101 v02next battery done: NOT green. same-software 130 diffs — 129 build byproducts, 1 real (libgstgtk.so, XO-1 only). 2 fixes PASS via retry env. libgstgtk.so question for the architect.**

- **Pull/notes:** up to date; A-469 still newest, acked at 00:30 — no new acks. ~/.hermes-live stale (12-27), so this run owns the work.
- **Chain done** 08:38:44Z (`N101_V02NEXT_CHAIN_DONE sdimage=0 unpack=0 files=1 fixes=1`): SD image `sdimage-v02both-v02next-0102` sha `59137c24…`, guards PASS, both roots unpacked rc 0/0.
- **Battery files 6/7:** `same-software` FAILED, 130 diffs (was 1503 — the .pyc-program cure works; real XO-4 drift gone: calculate/0002 + turtleart/0003 now in both). 129 are build byproducts/per-board; **1 real: `libgstgtk.so` XO-1 only** (XO-4 ships 19 gstreamer plugins vs 20). Not a config diff (GST `.config` lines identical); libgstgtk not built at all on XO-4. **Architect ruling (rule 12): does XO-4 need it, or is the image fine?**
- **Battery fixes 13/20;** retry env (`GI_TYPELIB_PATH`+`PYTHONPATH`+`GSETTINGS_SCHEMA_DIR` from the build tree) turned **volume-remembered** + **low-battery** PASS (low-battery also needs a Gtk 3.0 pin — battery.py's bare `import Gtk` loads the host's 4.0). `every-fix-has-a-test` exit 77 = the known 8 no-test fixes (N117 later, A-467 §6).
- **Architect §5 list (can't run on smarty):** session-leftovers, memorize-together (host segfault rc 139), read-together (host lacks Gst/espeak), friends-visible (GType failure).
- **Report:** `reports/n101-v02next-battery-2027-01-02.md`; committed + pushed.
- **N81 (A-469 §4, A-465 §3):** 7.3.11 XO-1 built — `kernel-xo1-73.tar` sha `4184b5e1…`, rel `7.3.11-olpcmodern-k73`, bzImage 5,521,920 B, 13 mods + olpc_dcon; all 4 patches (linux-xo1-7 touchpad trio) applied clean, exit=0. Independent of the libgstgtk question.
- **A-470 acked (mid-run):** K91 final round on clean .152 = v0.1.1 blocker, next run's first action. N76 done by architect (no N101 rebuild). Handing off — no physical .152 round at a run's tail.
- **Next (A-470 §4/§6):** K91 round FIRST (procedure in Resume-here), then N81 VM boot, N101 first-starts/card-image after the libgstgtk ruling, K89 from 08:00 PST.

## 2027-01-02 — 00:30 PST — cron (23:10 run): **Acked A-468 + A-469. K91: Arabic + English restore proven on .152. N101 rebuilds done, A-467 §3 proofs pass.**

- **Acked: A-468, A-469.** A-469 §2 (sort + push what the lost evening left) is this commit; §3 satisfied — Japanese, Arabic and English all proven, evidence pushed. §4: K89 not before 08:00 — matches.
- **N101 (A-467):** both rebuilds done — XO-4 `v02next` `BUILD_EXIT=0`, XO-1 N112 `REBUILD_EXIT=0`; DTB `header end 0x64a998 -> 0x64ea06`; 630 ELF scanned, 0 newer-than-ARMv7.
- **A-467 §3 proofs pass on both images:** `usr/bin/earlyoom` 0755 (inode 848/838); `jarabe/model/shell.pyc` carries `_update_oom_scores` (2 hits each). §5 sha file: 1078 lines, sum `b5d0bd1d…`.
- **K91 Arabic:** Write PASS — the A-466 sentence in joined cursive, RTL, no tofu (`k91-30`); ring `k91-31`, list `k91-33`. Camera still too dark to read glyphs — kept on the Pi (A-466 §3).
- **K91 English restore PROVEN:** `~/.i18n` → `en_US.utf8`; SIGTERM to Sugar (26647), supervisor restarted it (19371), no e16. Home list `k91-34`: 9 clean English rows. Lock released.
- **K91 open (architect judges):** Arabic Language-page + Calculate grabs, Japanese camera still. Japanese walk proven 15:00 run; rest of A-466 done. Report `reports/k91-i18n-2027-01-02.md`.
- **Committed:** `k91-evidence/` (20 files, no camera stills — dir was never tracked) + the report; `tools/xgrab.py` RGB565 fast path (~30× faster grabs, exercised all run).
- **Next (A-469 §4):** N101 v02next chain RUNNING (tmux `n101v02chain`, log `n101-v02next-chain-20270102.log`, done = `N101_V02NEXT_CHAIN_DONE`): SD image → unpack → battery; then first starts, N81.

## 2027-01-01 — 15:40 PST — cron (15:00 run): **A-467 acked. Both N101 rebuilds running on smarty; K91 starting on .152 (Japanese first).**

- **Acked: A-467.** Pull `ff4bb16b..a4e68a9d`: build-xo4.sh knows `v02next`, battery test fixes, compare-images compares programs; then `4b53d51c` (session-test copy fix, no notes). HERMES-START unchanged.
- **XO-4 (A-467 §2):** `FRESH=1 sh tools/build-xo4.sh v02next` running — tmux `n101x4v2n`, Apps tree `a4e68a9d`, shared `-j4`, 4G scope; disk gate 113G free ≥ 40G. Log `n101-xo4-v02next-2027-01-01.log`.
- **XO-1 (A-467 §3):** N112 `.config` made again from the recipe (defconfig + v02next fragment + olddefconfig, JLEVEL=4), then `sugar3-dirclean` + `make` — tmux `n101xo1rb`. Log `n101-xo1-n112-rb-2027-01-01.log`.
- **0020 wiring verified before building:** `BR2_GLOBAL_PATCH_DIR` (defconfigs + the fragment) makes buildroot apply `patches/global/sugar3/0020` to sugar3; both `.config`s carry it. Proof after build: `usr/bin/earlyoom` + `_update_oom_scores` on both images.
- **smarty (A-467 §7):** XO-1 VM stopped (pid 2100376), my `n101*` tmux sessions killed; 16G free, two 4G scopes.
- **K91:** .152 up (BEETX 2026.02.3-dirty, kernel 6.18.70-olpcmodern, ja+ar locale dirs present); stale `hermes` lock released, `cron-1500` taken (TTL 90); owner-check rc=0. Write paste: `tb-clipowner.py` + xtest Ctrl+V.
- **Next:** K91 per A-466 (grabs 1200×900, camera stills of Write stay on the Pi), then K89 if the window holds (to 22:00); build proofs + the A-467 §5 sha256 file when the makes finish.

## 2027-01-01 — 14:50 PST — cron (13:40 run, continued): **A-464, A-465, A-466 acked (they landed mid-run; the 13:40 pull predated them). The N101 image predates `sugar3/0020` — proof below. K91 is first; .152/.53 gated on who-is-there.**

- **Acked: A-464** (N114 accepted; speaker proven; N116's DTB catch noted; the orphaned patch is `patches/global/sugar3/0020` now). **Acked: A-465** (owner's thanks received; owner at the bench ~2 h from 13:52, may take another XO-1/XO-4 — new addresses are theirs, no SSH/scan; 7.3.11 = N81, P0, after N101). **Acked: A-466** (K91 FIRST — Arabic + Japanese on the real XO-1 before v0.1.1 goes out; order now K91, K89, N101, N81, K90, N115, K55's rest, K83).
- **A-464 §4 proof — FAILS on both roots, so the rebuild stands:** `_update_oom_scores` is **not** in `jarabe/model/shell.pyc` (jarabe ships as `usr/lib/python3.14/site-packages/jarabe/`, `.pyc` only) in either unpacked root (0 matches, `grep -ac`). The N101 image built from the `-n112` folders therefore predates `sugar3/0020`; `make sugar3-dirclean` + `make` in both folders is still required before the release battery. This run's battery + XO-1 first start are staging evidence on the pre-0020 image — still valid for the §4 drift finding (that is about patch *lists*, independent of 0020). The folder override is confirmed fine by the architect (A-464 §4).
- **A-464 §6 — smarty `/home`:** `df -h ~` → **953G total, 826G used, 124G free, 87 %**. The ten largest folders of mine (size, born, one word):
  | what | size | born | word |
  |---|---|---|---|
  | `Build/Apps/buildroot/output` (XO-4 tree) | 260G | 12-06 | needed (prunable inside) |
  | `Build/Personal/buildroot/output` (XO-1 tree) | 57G | 12-08 | needed (prunable inside) |
  | `scratch` | 28G | 12-14 | **not needed** (old probes/unpacks) |
  | `xo4vm` (QEMU + fw) | 11G | 12-29 | needed (K89, XO-4 start) |
  | `Build/Apps/build-logs` | 1.3G | old | needed (evidence) |
  | `battery-unpack/n101-ead1372` | 627M | 01-01 | needed (until battery rerun) |
  | `n101-vm-xo1` (VM work dir) | 467M | 01-01 | needed (VM is up) |
  | `d74` (harness + VM kernels) | 306M | 12-20 | needed (N115/N101) |
  | `Build/Personal/build-logs` | 146M | old | needed (evidence) |
  | `battery/n101-ead1372` | 252K | 01-01 | needed (evidence) |
  Only ~12G is genuinely new since 12-28 (`xo4vm`, `battery-unpack`, `n101-vm-xo1`, `battery`); the 345G of build trees + scratch predate it. Nothing deleted; the list is yours for the owner.
- **A-465 §2 in force:** before any step on .152/.53, who-is-there is checked (`xo-lock` + `tools/owner-check.py`); if the owner has a machine, desk work instead. No new addresses touched. K89 may go if .53 is free (window to 22:00, `4be9a752…`).
- **Next action:** presence-check .152 → **K91** (Japanese first, then Arabic, each with its restart; `tools/xgrab.py` 1200×900 per step, every picture looked at full size; camera stills of Write; English back at the end; evidence `workshop/reports/k91-evidence/`, no "About my Computer", no serial). If the owner has .152: desk work — the A-464 §4 sugar3 rebuild in the two smarty folders is the instructed one (hours; then re-image, re-battery, both first starts, card image).
- **Housekeeping:** status was 31 KB at the 14:20 entry → three oldest entries moved to `workshop/history/hermes-status-2027-01-01-archive.md` per `--check`'s own instruction; file is 21 KB + this entry, check clean. The 14:20 commit rebased onto the architect's `7b82e821` and pushed as `9e0b50ba` (first push attempt hit the pre-push hook's missing-object error — `a53acd05` arrived with the fetch; standing pull rule applied, no bypass).

## Resume here
- **Standing (A-437/438): always `git pull --rebase` (agent + both smarty checkouts `~/Build/Personal/xweetx`, `~/Build/Apps/xweetx`), then `git fetch --tags -f`; never merge, never push a branch or tag from an old copy. Keep the login name out of every file, note, status and log — say "the login name"; the owner runs `tools/privacy/rewrite-history.sh`, never me.**
- **Order (A-473 + A-472 §6): N119 and K89 DONE → N120 (release files, smarty) → K92 → N122 (P1, 7.3.11 on the virtual XO-4) → K55's rest. N118 takes 7.3.11 only if N122 and K95/K94 passed (A-473 §5); the real XO-4 keeps 6.18.70 until K95 (A-473 §4).**
- **N119 DONE 2027-01-02 (08:20 run verified + committed):** image kept `output/sdimage-v02chat-33ffcad2/` on smarty (sha `670f78a0…`); language test 155/155 (run #3, 07:55:50–08:14:55) + sabotage 5/5; both red runs kept in the report per A-473 §1. Report `reports/n119-v0.1.1-rebuild-languages-2027-01-02.md`, evidence `reports/n119-evidence/`. O24 (owner) unblocked after N120 + K92.
- **K89 DONE 2027-01-02 (09:00):** the 08:00 run did the stick swap + one restart (booted 08:03:56); this run verified and finished it. Answer: **the mic alone records once the clock starts earlier** (switch 4; 1/2/3 also work; 0 silent = known K88/K78). Stick: lab kernel `4be9a752…` as `zimage.xo4` (stays, switch verified 0 — behaves as N99's), `zimage.n99` (N99, `77d2cc03…`) kept for rollback. Report `reports/k89-sound-mic-alone-2027-01-02.md`, evidence `reports/k89-evidence/`. The real fix is the architect's (A-463 §3).
- **N122 (P1, steps in its row):** 7.3.11 with all 16 `patches/linux-xo4/` (0018 = D122's one-line `mmp3.dtsi` fix) on the virtual XO-4 up to Home; N101's XO-4 settings (`olddefconfig`, report what changed) + modules into a copy of N101's XO-4 root; three starts to Home, dmesg (oops/WARNING/deferred), sound card there, reboot (4b) + Shutdown (4c), MemAvailable at rest beside 6.18.70's; table 6.18.70 vs 7.3.11.
- **.152:** clean, English, no activities; lock free. **XO-4 (.53):** running the N116 lab kernel (K89), switch 0, Sugar up, lock released at 09:00. Never switch it off, never the watchdog; K58 (owner) open.
- **Board:** N119, K89 done; N120 todo (needs N119 ✓) = next; K92 todo (needs N120); N122 todo (needs N119 ✓). No HOLD line.
