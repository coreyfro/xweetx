# Task board

The single queue for Hermes, the owner and the architect. `tools/next-task.py` reads this file and says what to do
next; run it at the start of every run and after finishing or blocking any task.

## How it works

* **Priority:** P0 = v0.1 can't ship without it. P1 = v0.1 quality, or it unblocks a P0. P2 = performance and v0.2.
  P3 = future work and the dream (compiled Sugar, XIOX, surveys).
* **Needs:** a task is *ready* when every task it names is `done`. Owner tasks (`O*`) and architect tasks (`A*`) are
  nodes in the same graph, so a task that waits on the owner simply isn't ready yet, and work flows around it.
* **Lanes** are resources that run in parallel:
  * BUILD is smarty, one build at a time, in the background.
  * HANDS is a physical XO: `CARD` (.152), `XO4` (the XO-4) and `STOCK` (.118, read-only). Only one is worked at a
    time.
  * DESK is the Pi.
  * OWNER and ARCH tasks are never Hermes's to do.
* **Every run, in order:**
  1. If no build is running, start the top ready BUILD task.
  2. Work whichever of the top ready HANDS task and the top ready DESK task has the higher priority (P0 beats P1).
     On a tie, HANDS goes first, because the XO is the scarcer resource.
  3. While that task waits (a build, a reboot, the owner), work the other one.
  "Top" means the lowest P, then the earliest row. `tools/next-task.py` prints this choice as "DO NEXT".
* **Pre-emption:** when a higher-priority task becomes ready (an owner task just turned `done`), finish the current
  step, release the lock and switch. When you see the owner did an `O*` task (bootid change, a status line, a
  message), mark it `done` yourself.
* **Stuck:** two attempts or twice the budget, or a missing answer, means status `blocked` with the reason in the
  Notes column. Then run `tools/next-task.py` again. A task that ends in a proposal for the architect gets status
  `ask`. The architect turns it `done` (approved) or `dropped`, and anything that needs it becomes ready then.
* **Status values:** `todo`, `doing`, `done`, `blocked`, `ask`, `dropped`. Hermes edits Status and Notes only. New
  rows, priorities and needs are the architect's. Commit the board with every status change.
* **Detail:** each task's full instructions are in the note named in Notes (A-xx notes are in
  `docs/history/mailbox-systems.md`; Instruction 44 is in `docs/HERMES-NEXT.md`).

## Tasks

| ID | P | Lane | Needs | Status | Budget | Task | Notes |
|----|---|------|-------|--------|--------|------|-------|
| O1 | P0 | OWNER | - | todo | - | Write the XO-1 card `43701aae…` (from `sdimage-v02chat-43701aae/` once N1 is done) into .152; install agent's key | owner, 12-15 |
| O2 | P0 | OWNER | - | todo | - | Write the XO-4 first-boot card `40355d84…`; boot it with `tools/capture-xo4-serial.py` running before power-on | owner, 12-15; docs/XO4-BOOT-CHECKLIST.md |
| O3 | P0 | OWNER | X1 | todo | - | Write the XO-4 Sugar card `06491f01…` (from `sdimage-xo4v02-06491f01/` once N1 is done) and boot it | owner |
| O4 | P0 | OWNER | - | todo | - | Decide on an XO-1-only v0.1 if the XO-4 hasn't booted Sugar by 2026-12-16 | owner; SPEC section 10 |
| O5 | P1 | OWNER | N2 | todo | - | Write the candidate XO-1 image from N2 to a card for its smoke test | owner, when convenient |
| O7 | P3 | OWNER | N6 | todo | - | Write the `v02cy` image to a card for the compiled-Sugar A/B | owner, when convenient |
| O6 | P2 | OWNER | - | todo | - | Optional: a second XO-1 on the bench for Chat's share test between two XOs | owner's call |
| R1 | P0 | ARCH | K10,X3,D2 | todo | - | v0.1 release-candidate decision per XO; hand to the owner for the announcement | architect |
| A1 | P1 | ARCH | X2 | todo | - | XO-4 audio: fix the PLL/DTS if the boot shows clk-audio errors or silence | architect; A-52 |
| N1 | P1 | BUILD | - | done | 1 h | Preserve `sdimage-v02chat` and `sdimage-xo4v02` as `-43701aae`/`-06491f01` copies (`sha256sum -c` pass); point the owner lines and checklist at them | Instruction 44 N1 — DONE 2026-12-14 19:34 PST: both copies on smarty, `sha256sum -c` OK in each + independent re-hash (43701aae…/06491f01…); owner lines + checklist repointed; reports/n1-preserve-images-2026-12-14.md |
| N2 | P1 | BUILD | N1 | done | build | Next v02chat build: dirclean turtleart + network-manager + python3; A-58 addendum + A-60 checks; new sha is a CANDIDATE | A-58, A-60 — DONE 2026-12-14 ~20:23 PST: CANDIDATE sha `7b31ad27…bc0c` (beetx-v02chat-xo1.img, re-hashed on smarty, matches SHA256SUMS); check-elf PASS (568 ELF, 0 SSE/half-float/3DNow), import/chat-stack/ssl probes OK, kernel-config check OK; A-60 marshal check re-run independently: PASS (no module-level `_colorize`; source cross-check: all imports function-local). FRESH=1 was guard-required (cfad9a9 drift). Report: reports/n2-v02chat-candidate-build-2026-12-14.md. Owner write line stays 43701aae until K11 smoke test |
| N3 | P1 | BUILD | N1 | done | build | Next xo4v02 build, the same set; never touch `sdimage-xo4` | A-58, A-60 — DONE 2026-12-14 ~21:21 PST: CANDIDATE sha `fe19ad9d…57d00` (beetx-v02-xo4.img, sha256sum -c OK in-dir on smarty); check-elf PASS (560 ELF, 0 newer-than-ARMv7); A-60 pyc marshal check re-run independently: PASS (no module-level `_colorize`); nmcli+nmtui present in target (tmux-pane pitfall: launch-script checks re-run standalone, same as N2); preserved dirs re-verified OK (06491f01, 43701aae); sdimage-xo4 untouched; 70 GB free. FRESH=1 was guard-required (cfad9a9 drift). Report: reports/n3-xo4v02-candidate-build-2026-12-14.md. Owner XO-4 Sugar write line stays 06491f01 until a smoke test |
| N4 | P1 | BUILD | K5 | todo | build | Tap-to-click in the image (once K5's proposal is approved) | K5 must be `done` = approved |
| N5 | P3 | BUILD | - | doing | build | B11: `libpython` with LTO on B8's `-Os` config, own dir; sizes, check-elf | A-49 — ATTEMPT 1 RED 22:25 PST (python3 `.stamp_built`): `ld: read-only segment has dynamic relocations` linking libpython3.14.so under -flto — Buildroot's musl `-ztext` (package/Makefile.in) vs binutils 2.44's LTO plugin emitting a relocation into read-only `.text`. E2 proof: the exact failing link + appended `-Wl,-z,notext` links clean (23,663,644 B, sha256 f6a2cdfb198cf258…, DT_TEXTREL set — a B11 FINDING for WP-19; check-elf does not flag TEXTREL). Fix: patch 0006 amended — the `BR2_PACKAGE_PYTHON3_LTO` block now also sets `PYTHON3_CONF_ENV += LDFLAGS="$(TARGET_LDFLAGS) -Wl,-z,notext"` (same default-n symbol; verified against pristine 2026.02.3 files; shipped flavours untouched). Wiring stands (commit 7df8140: fragment + build.sh flavour). ATTEMPT 2 (cron-2230, 23:20-23:56 PST): linked clean under notext, full image + check-elf PASS (528 ELF, 0 SSE), but import probe FAILED 'No module named sqlite3' -- DIAGNOSED not an LTO regression: BR2_PACKAGE_PYTHON3_SQLITE not set in BOTH attempt-2 and B8 configs (the v01 line never had the module; the Dec-14 probe line for Read/readdb.py:22 is retroactively wrong for v01 -- B8 would fail it too). Probe fix (commit 9760501, rule 3 tool): sqlite3 gated on the flavour fragment's own Read symbol (SQLITE_PROBE=***); full probe pre-checked PASS vs the attempt-2 tree under qemu pentium2. ATTEMPT-2 MEASUREMENTS (label per A-63: not shippable: TEXTREL): libpython 4,227,616 B (B8 4,257,216 B, -0.70%); rootfs.tar 213,207,040 B (B8 210,124,800 B, +1.47%); python3.14 13,392 B (=B8); DT_TEXTREL + FLAGS TEXTREL confirmed; evidence preserved pre-wipe in smarty build-logs/evidence-n5-attempt2/ (libpython copy + readelf-d.txt + SHA256SUMS). ATTEMPT 3 LAUNCHED cron-0030 00:51 PST per A-63 (the one extra attempt): patch 0006 amended (commit 138e1a7) -- -fPIC joins -z notext at the libpython link (A-63: LTRANS codegen at link time likely not PIC); mirror synced + buildroot tree reconciled; tmux `n5-attempt3` FRESH=1 DEDICATED=1, log `~/Build/Apps/build-logs/v01os-lto-n5-20261215-attempt3.log`; SUCCESS = green link, readelf -d NO TEXTREL (= B11 result); else N5 blocked with both findings, move on (P3) |
| N6 | P3 | BUILD | D5 | todo | 6 h | P3 build step: flavour `v02cy` (cythonized sugar3), own dir, size delta | A-49 |
| N7 | P3 | BUILD | - | todo | 6 h | B9: Rust pilot (battery/power daemon, Rust and C), check-elf, stripped sizes | Instruction 43 B9 |
| K10 | P0 | CARD | O1 | todo | 3 h | Resume side on `43701aae…`: identity (rule 8), C3+ resume columns, P1 double-click end to end, Terminal retry with on-screen check, Read row | A-55, A-57 |
| K1 | P1 | CARD | - | done | 40 min | Q3: bounded Chat check (Gtk.Entry and the Off-line alert in AT-SPI, incl. off-screen); report, stop | A-58 Q3 — DONE 2026-12-14 cron-2000: entry PRESENT on-screen @(150,819 900x75) insensitive-as-designed; alert MISSING (zero labels in tree); cron-1030 "no entry in AT-SPI" = probe artifact (their walk died at the filler above the row); launch/stop PASS; NEW: whole-fb 1px stripe artifact flagged Q-K1-1; evidence reports/evidence/k1-chat-*; report reports/k1-q3-bounded-chat-check-2026-12-14.md; tool tools/chat-probe.py |
| K13 | P1 | CARD | - | done | 30 min | Fixed fb decode, verified: one full 4,320,000-byte capture with the new `tools/fbcap.sh`, crisp to row 899; re-decode every archived raw; re-judge the fb-based verdicts (F3 Chat body + Off-line alert, Dec-13 "mush", Terminal on-screen) | A-61 — DONE 2026-12-14 cron-2100: full capture crisp to row 899 (327 colors, 0 stripe-alternation); both archived raws re-decoded byte-identical, sample chooser OPEN confirmed (F1 void stands); F3 re-judged: body blank BY DESIGN + entry renders with placeholder "You must be connected to a friend before starting to chat.", alert-as-dialog still absent (Q3 fully evidenced, disposition = architect's); mush verdict void (crop lost, broken decoder; re-shoot folds into K3); Terminal [!] stands (no archived fb evidence; on-screen channel now proven for the retry); report reports/k13-fb-decode-verify-2026-12-14.md |
| K3 | P1 | CARD | K13 | done | 1 h | TurtleBlocks change via the sample chooser (the toolbar click WORKS, F1 was a misdecode): Load example, pick a sample, Stop; the saved entry must differ from the 134 B baseline. Closes the TB save row | A-61 — DONE 2026-12-14 ~21:55 PST: NEW TB entry `2b770b89…` 8,196 B (mime x-turtle-art, this instance's AID 0ff6fb2b…, full sample program inside: hat "next", setxy2/xcor/ycor/penup/pendown, "Click on the start block." string) ≠ 134 B baseline; baseline `56/56cf391d` intact. Load example (756,34) opened the chooser FIRST try (F1 dead); pick = dclick icon-1 center (362,418) via AT-SPI extents (first try at 300,415 hit panel padding); TB saved +2 s after Stop click (1090,34) and exited clean (no linger). Findings: bundle id is `org.laptop.TurtleArtActivity` (TurtleBlocks id does not resolve); sample loads OFF-VIEWPORT (x≈1335+, canvas 2400x1800 vs viewport 1200x756, no auto-scroll) — explains Dec-13's "load unconfirmed"; UX wart flagged, no action (rule 12). Report: reports/k3-tb-sample-chooser-change-2026-12-14.md; evidence k3-1..k3-5 + full AT-SPI tree |
| K4 | P1 | CARD | - | done | 2 h | C7(c): Sugar Wi-Fi join with A-43 evidence, one honest try; robot-ap rules | A-43 — DONE cron-0100 2026-12-15 ~02:00 PST: **result (i) WORKS** — join completes when the key is entered inside NM's 120 s GetSecrets window (attempt 2: Connect→ACTIVATED 16 s, NEED_AUTH→CONFIG→IP_CHECK→100, DHCP 10.42.0.209, gateway ping 3/3, AP station 00:17:c4:0d:43:29, profile saved WITH psk line, e2 refuted: NM accepts jarabe's reply). Attempt 1 confirmed the 120 s cap on the wire (GetSecrets → exactly +120 s → abort) and found a NEW wart: **zombie Key Dialog** — Sugar leaves the dialog open after NM aborts; a late key goes into a dead request (suggested scope addition to draft patch 0002, architect's call). D-a/D-b orphan family did not occur this run; Dec-12 "sat at 60 forever" explanation stands per the D3 report. Teardown per rules verified: sa.log shredded (metadata-only readout), PSK piped keyfile→stdin never exposed, robot-ap down + autoconnect no, card profile deleted, wifi disconnected (state 30), fuse disarmed 10:00:01 UTC, lock released, bootid 92a58e55 unchanged. Report: reports/k4-sugar-wifi-join-c7c-2026-12-15.md |
| K5 | P1 | CARD | - | todo | 1 h | D10 tap-to-click: driver, `xinput set-prop` live test, propose the image line (status `ask`) | A-47 |
| K11 | P1 | CARD | O5 | todo | 2 h | Smoke test of the N2 candidate card (nine activities + TB paste row + nmcli/nmtui + `_colorize` importtime) | A-58, A-60 |
| K2 | P2 | CARD | - | todo | 1 h | P2 card measurement on the current card (patched traceback.py from tmpfs; 3 with/3 without; drop if under 0.5 s) | Instruction 44 K2 |
| K6 | P2 | CARD | - | todo | 3 h | C5: WP-19 profile (boot phases, one reboot allowed; top 15 RSS/PSS; zram after 3 activities) | Instruction 43 C5 |
| K7 | P2 | CARD | - | todo | 2 h | C6: geode 2D accel/Xv and x11perf geode vs fbdev, 3 runs each | Instruction 43 C6 |
| K8 | P3 | CARD | - | todo | 2 h | P4: the zygote ceiling, tmpfs only, with the X-socket hazard handled | A-49 P4 |
| K12 | P3 | CARD | O7 | todo | 2 h | P3 card A/B: `v02cy` vs v02chat (import, launch, RSS, smoke); keep only at 10%+ | A-49 P3 |
| X1 | P0 | XO4 | O2 | todo | 2 h | Read the XO-4 first boot: capture log, screen, pstore; what booted, what didn't; audio per the checklist | XO4-BOOT-CHECKLIST |
| X2 | P1 | XO4 | X1 | todo | 1 h | XO-4 audio check / fallback per A-52 | A-52 |
| X3 | P0 | XO4 | O3 | todo | 3 h | XO-4 Sugar smoke test (nine activities) on `06491f01…` | A-50 B12 |
| S1 | P3 | STOCK | - | todo | 3 h | C8: M2b on the stock XO (.118, OLPC OS 8.2), read-only, non-protocol label | A-40, A-45, A-46 |
| D2 | P0 | DESK | - | done | 1 h | V01-NOTES facts refresh per XO, each fact with its report; no announcement text (refresh again after K10/X3) | Instruction 44 D-b — DONE cron-2200: docs/V01-NOTES.md top block replaced with a per-XO facts refresh, every fact cited to its report; new card-side fact from a read-only probe (~22:25 PST, bootid 4d5dc54e unchanged): libgstautodetect.so + libgstespeak.so PRESENT on the c89aaf11 card (C7(b)'s sink gap is fixed in this card's stack; the speaks retest itself still queued); covered: smoke 8/9 + Read/sqlite3, save-side acceptance (Calc/Paint/Write/Maze complete; TB row CLOSED via K3, F1 void per A-61, F2 stands -> fix in candidate 7b31ad27), Chat services PASS + Q3/F3 state + placeholder, Terminal [!] x2 + retry recipe, Memorize speaks pending, P1 resume block root cause + fix in 43701aae (owner write line) / 06491f01, Wi-Fi keyfile 291/300 + C7(d) closed + K4 queued + nmcli wart, XO-4 built-never-booted + boot gaps + O4 decision date |
| D1 | P2 | DESK | - | todo | 1 h | P1: import cost by cause, from the C4 captures | A-49 P1 |
| D7 | P2 | DESK | - | todo | 6 h | XIOX: renderer launcher and installer in a container on the Pi (never smarty) | Instruction 43 D7; the milestone |
| D5 | P3 | DESK | - | todo | 3 h | P3 Pi step: Cython on sugar3's pure-Python modules; what compiles, imports, registers GTypes | A-49 P3 |
| D11 | P3 | DESK | - | todo | 2 h | Activity survey for v0.3 (30 activities, value per MiB) | A-49 D11 |
| D6 | P3 | DESK | - | todo | 3 h | WP-12 conformance tests against our activities | Instruction 43 D6 |
| D9 | P3 | DESK | K2,K8,K12 | todo | 1 h | P5: the compiled-Sugar write-up | A-49 P5 |
