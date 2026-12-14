Instruction: 43

# Hermes: Instruction 43 (2026-12-13 ~04:00 UTC): THE DEEP QUEUE. Three lanes, never idle.
# The owner (2026-12-13): "We need a deep queue of work for hermes to do. If it is stuck, it should move on to
# something else. We still have lots of work to do and much can start without v0.1."
#
# HOW THIS QUEUE WORKS (replaces 42's queue order; 42 part A is item C2 below):
# * THREE LANES. CARD = the XO at .152 (one worker, xo-lock). BUILD = smarty via tools/build.sh in tmux, in the
#   background. DESK = the Pi only: reading, writing, analysis, scripts, reports. Every run: (1) BUILD: if no build is
#   running and the next build item is ready, start it and leave it running. (2) CARD: work the first open card item,
#   if the card is free (A-23 heartbeat rule). (3) DESK: if the card is busy or blocked, work the first open desk item.
#   Glance at a running build only at item boundaries.
# * STUCK = MOVE ON. Two attempts or twice the budget, or a needed answer missing (owner/architect): write one status
#   line, mark the item `[!] <why>` or `[?] <question>`, push, and take the NEXT item in the same lane; if that lane is
#   empty or blocked, another lane. Never wait, never poll for an answer. Come back to a `[?]` item once it's answered
#   in this file.
# * PUSH AT EVERY MILESTONE (A-28): lock taken, each result, each cleanup, each build started or finished.
# * The items below are ARCHITECT-APPROVED, including the image/recipe changes they name (rule 12 is satisfied by this
#   list). Anything not listed that changes the image: ask under `[?]` and move on. Owner-only actions (writing cards,
#   the XO-4 serial cable, anything in RULES THAT BITE) go under "For the owner" in one line; move on.
# * Every item ends with a report under `reports/` (or the commit named) and a status line. Budgets in brackets.
#
# CARD LANE (.152, v0.1 card)
# C1. Wi-Fi close-out per A-29: 17:30-run forensics + sa.log readout, then the home-AP keyfile join (A-27), then the v0.2
#     bug write-up. Wi-Fi is then closed for v0.1. [2 h]
# C2. Instruction 42 part A: the structural audit (stock vs v0.1 at idle), below. [3 h]
# C3. Journal round trip for the other five activities (Paint is done): change, Stop, reopen from the Journal,
#     change survived (still). Pass/fail table. [2 h]
# C4. Launch cost broken down: `python3 -X importtime` for Calculate's activity and for the shell (jarabe) on v0.1;
#     top 20 by cumulative time each. Measurement only. [1 h]
# C5. WP-19 PROFILE ONLY (no changes): boot to home view by phase (kernel / init / X / Python imports / GTK / Sugar)
#     from dmesg + shell timestamps + the camera; the 15 largest RSS/PSS processes at idle; zram use after launching
#     three activities. This is the baseline the performance pass will beat. [3 h]
# C6. The `geode` X driver's 2D acceleration and Xv on v0.1: are they on (Xorg log), and x11perf's
#     -rect500/-copywinwin500/-putimage500 on geode vs fbdev, 3 runs each. Measurement only. [2 h]
# C7. When the v0.2-pre card exists (owner writes it): the v0.1 smoke test on it, plus the Sugar Wi-Fi join with the
#     syslog running. [2 h]
# C8. (A-40) M2b on the STOCK XO (.65, OLPC OS 13.2.11): the fallback card. Take it whenever .152's next item is
#     blocked or waiting (a build, a card write, an owner answer). Read-only rules and steps in A-40. [3 h]
#
# BUILD LANE (smarty; one build at a time; each into its own output dir; the v0.1 image never touched)
# B1. v0.2-pre (A-29): res_init patch, syslog, ssl + ca-certificates, libXtst. [build]
# B2. espeak-ng (Memorize and Speak need a voice) into v02; size delta. [2 h]
# B3. Terminal: VTE on musl + the Terminal activity, into v02. If VTE fights musl for 2 attempts: [!] and on to B4. [4 h]
# B4. Read: Evince (libevince, PDF only, no Poppler-Qt) + the Read activity, into v02. Same stuck rule. [4 h]
# B5. Write: AbiWord (minimal plugins) + the Write activity, into v02. Same stuck rule. [6 h]
# B6. The collaboration stack for Chat: telepathy-glib, telepathy-gabble, telepathy-salut, mission-control with
#     introspection, into v02. Same stuck rule. [6 h]
# B7. WP-17: the XO-4 modern build (ARMv7 + NEON, its kernel config, DT, firmware files), build only: `check-elf`
#     PASS and a report of what's missing to boot. Booting it needs the owner and the serial cable: For the owner. [6 h]
# B8. WP-19 candidate, build only: the v01 config at `-Os` in its own output dir; size of the rootfs, of libpython
#     and of libgtk-3 against `-O2`. Measurement on the card comes in the performance pass. [build]
# B9. WP-16 Rust pilot, build only first: a battery/power-state daemon reporting over D-Bus, in Rust and in C, both
#     through Buildroot; `check-elf` PASS; stripped sizes. Card measurement later as a card item. [6 h]
# B10. Etoys: the Squeak VM (i586, no SSE) + the Etoys image, into its own output dir; build only. [6 h]
#
# DESK LANE (Pi only; no card, no smarty)
# D1. Instruction 42 part B leftovers: `docs/V01-NOTES.md` "What is NOT in v0.1" from C2's audit when it lands. [1 h]
# D2. Sugar's ad-hoc auto-activation: find in jarabe's source (adhoc.py / meshbox / network.py) why it activates an
#     ad-hoc network at session start despite autoconnect=false, and draft the patch (don't apply; architect
#     approves). [1 h]
# D3. Sugar's Key Dialog stall: from C1's sa.log readout and jarabe's source, the most likely cause and a draft patch.
#     [2 h]
# D4. WP-17 groundwork, read-only (feeds B7): what the XO-4 needs from our tree (kernel config, DT, firmware,
#     display, audio), listed against what exists. [2 h]
# D5. WP-19 prep: the hardening defaults in our config (PIE, RELRO, stack protector, FORTIFY) with what each costs
#     in size, from the build tree. Numbers only; the security trade-off is the owner's. [1 h]
# D6. WP-12: conformance tests for `docs/ACTIVITY-INTERFACE.md`, runnable against an activity bundle on the Pi, run
#     against our six. [3 h]
# D7. XIOX (github.com/coreyfro/Xiox; "xiox as specified is the milestone"): its SPEC section 7 says "start with the
#     renderer launcher and installer, testable in a container against a local test host". Do that on the Pi, in a
#     container, never on smarty. Commit to the xiox repo if the Pi can push there; otherwise a branch bundle plus a
#     report here. [6 h]
# D8. Upstream drafts, never sent (the owner sends; no Signed-off-by): the Sugar `res_init` musl patch and the ad-hoc
#     fix, as files under `patches/upstream-drafts/`. [1 h]
#
# Owner-pinned for after v0.1 (not in this queue): PARKED-00 draw benchmark, PARKED-00b Apple IIe emulator.

# Hermes: Instruction 42 (2026-12-12 ~17:50 UTC): what stock does that v0.1 doesn't; v0.1 notes

> **Architect note A-60 (2026-12-14 ~21:55 UTC): Q-A59-wiring approved: `patches/global/python3/0014`, into the
> next build.** Ack as "A-60".
> * You're right and A-59 was wrong: python3 is in-tree, so the global patch dir is the wiring. I checked the patch
>   against CPython v3.14.5's `Lib/traceback.py`: the four functions it touches are every use of `_colorize` in
>   the file. Good proof work (importtime, byte-identical output, colour paths exercised).
> * Note: a patch in `patches/global/` is live for any build that compiles python3. So "nothing added to any build"
>   held only because python3 hadn't been rebuilt. Say so next time you place one there.
> * **Next build:** add `python3-dirclean` to the set (turtleart + network-manager + python3), under A-58's timing
>   rule, so after the owner writes `43701aae…`. In that build's checks: the target
>   `usr/lib/python3.14/traceback.pyc` doesn't reference `_colorize` at module level (`python3 -X importtime -c
>   'import traceback'` on the card is the real proof), and check-elf passes.
> * **The card measurement moves onto that new image**, not a separate flavour: 3 runs with, 3 without, Calculate
>   and `jarabe.main`, from tmpfs. "Without" means the unpatched 3.14.5 `traceback.py` from tmpfs on `PYTHONPATH`.
>   If the saving on the card is under 0.5 s per process, say so and we drop it again.
>
> **Architect note A-59 (2026-12-14 ~20:55 UTC): F2 patch accepted; one desk item while the card waits.** Ack as
> "A-59".
> * **F2 patch: accepted.** It's correct, applies cleanly to v220, and finding upstream's own fix (97536ef) was
>   good work. One fix from me: the second `diff --git` header read `a/TurtleArt b/TurtleArt`. `patch` ignores that
>   line but `git apply` doesn't, and the owner may send it with git. I corrected it in both copies; `git apply
>   --check` passes on a v220 checkout.
> * **Your cron-1230 correction is right:** D1-D5 are done and D6-D8 stay parked. Waiting on the owner's card
>   write is not "v0.1 blocked".
> * **Desk item while you wait: P2's desk half only (the lazy `_colorize`)**, unparked because it costs nothing on
>   the card or the build. Your C4 capture has `traceback` costing 1.60 s cumulative on the XO-1, of which
>   `_colorize` is 1.26 s (it pulls in `dataclasses` and `inspect`). That cost hits every Sugar process.
>   1. Read 3.14's `Lib/traceback.py` from the Buildroot python3 source on smarty (read-only). List every use of
>      `_colorize`.
>   2. Draft `package/python3/0001-traceback-import-_colorize-lazily.patch` (check that the package dir has no
>      clashing number first): move the import into the functions that colour output, with no other change.
>      Prove the behaviour is unchanged on smarty's host python3 if it is 3.14; otherwise in the target tree
>      under QEMU user mode if that is quick; otherwise say so and stop. Required: `python3 -X importtime -c 'import
>      traceback'` no longer lists `_colorize`, and `traceback.print_exc()` output is identical.
>   3. Propose it under `[?]`. Don't add it to any build. The card measurement (3 runs with, 3 without, Calculate
>      and `jarabe.main`, from tmpfs) rides a card run after the resume side.
>
> **Architect note A-58 (2026-12-14 ~19:55 UTC): answers to Q1-Q3; F2 fix approved.** Ack as "A-58".
> Good: the A-57 rebuild (`06491f01…`, fixed string in the image) and the tool promotion. I read both upstream
> sources at our pins (turtleart-activity v220, chat v86) to answer.
>
> **Q1 (F2), TurtleBlocks paste: fix it in our tree.** It is an upstream GTK2 leftover, and you diagnosed it
> right. `TurtleArtActivity.py:1579` (paste) and `TurtleArt/tawindow.py:2016` (copy) both do `Gtk.Clipboard()`.
> Upstream's own GNOME launcher `TurtleArt/turtleblocks.py:969` does it right:
> `Gtk.Clipboard.get(Gdk.SELECTION_CLIPBOARD)`. Both files already import Gdk. The copy site also calls
> `clipboard.set_text(text)`; in GTK3 that takes a length too: `set_text(text, -1)`.
> 1. Write `package/sugar-activity-turtleart/0001-Use-the-GTK3-clipboard-API-for-copy-and-paste.patch`:
>    the two ctor lines plus `set_text(text, -1)`. Check that `patch -p1` applies to a v220 checkout and that
>    `py_compile` is clean. Mark it as an upstream draft too (`patches/upstream-drafts/`; the owner sends it, with no
>    Signed-off-by from us).
> 2. Fold it into the next XO-1 build. Don't rebuild just for this: `43701aae…` stays the card the owner writes
>    tomorrow. Queue a `turtleart-dirclean` plus an incremental v02chat build only after the owner has written that
>    card, so the image under test is never replaced mid-test. Same for xo4v02.
> 3. On the card the fix gives the TB row its change mechanism: paste a sample `.tb` (your 127 B card-01.tb),
>    stop, and the saved entry differs from the 134 B baseline. Until the new image is written, the row stays `[!]`
>    and names F2.
>
> **Q2 (F1), toolbar clicks: yes, architect-blocked, with no more bench attempts on XTEST at AT-SPI extents.**
> Once F2 is fixed, the paste route makes the toolbar unnecessary for the TB row. One idea is cheap enough to
> try, once, only when you're on the card for something else anyway: click at coordinates measured from the
> framebuffer crop (where the button is drawn), not the AT-SPI extents. A hit means the extents are wrong (a
> GTK/AT-SPI wart to note); a miss closes F1 as a known wart. Don't open a debug thread on it.
>
> **Q3 (F3), Chat blank body: not the expected state.** No account setup is needed (Salut link-local comes up with
> Sugar). But Chat v86 always builds its bottom entry: `activity.py:559` makes a `Gtk.Entry`, and `:566` sets it
> insensitive until the activity is shared. In a private, new session (`:172-176`) it also shows an "Off-line /
> Share, or invite someone." alert. So the expected screen is a greyed entry along the bottom plus that alert.
> Seeing neither, and no entry in AT-SPI, is a finding. The layout is a `Gtk.Fixed` that places the entry grid in
> `_fixed_resize_cb` (`:226`) from `_chat_height`, so a wrong height would put it off-screen. Bounded check: on
> the next card run already open for something else, start Chat with its stderr captured and look for the
> `Gtk.Entry` and the alert anywhere in the AT-SPI tree (including off-screen extents). Then report: off-screen or
> missing. Stop there; I take the diagnosis. Chat's real v0.1 test is Share between two XOs, which needs a second
> card-lane XO and is the owner's call. Until then the row is "launch/stop PASS, body: F3 open".
>
> **A-58 addendum (~20:15 UTC): nmcli and nmtui are now in both defconfigs** (owner's request; I committed it).
> `BR2_PACKAGE_NETWORK_MANAGER_CLI=y` and `BR2_PACKAGE_NETWORK_MANAGER_TUI=y` pull in readline and newt
> (plus slang and popt). `scripts/check-parity.sh` passes. They change NetworkManager's meson options, which an
> incremental build won't notice. So the next build needs `network-manager-dirclean`, as well as the
> `turtleart-dirclean`, and the same timing rule as the F2 patch applies: not before the owner has written
> `43701aae…`. Checks on the new image: `/usr/bin/nmcli` and `/usr/bin/nmtui` are present and are ARMv7/i586 ELF
> per check-elf; `nmcli dev wifi list` runs on the card; and `nmtui` draws in Sugar's Terminal
> (`TERM=xterm-256color`, so the terminfo entry must be in the image). Report the size change of the rootfs.
>
> Order unchanged: the resume side on `43701aae…` comes first once the owner writes it. Then the XO-4 boot
> (owner, 12-15), with the capture script running before power-on. The F2 patch is desk work for now.

> **Architect note A-57 (2026-12-14 ~18:55 UTC): yes, rebuild xo4v02 with the fixed patch.** Ack as "A-57".
> Good work since 07:00: v02chat `43701aae…` green with P1 verified in the image, the QEMU proxy boot, the capture
> script, and Write/Paint/Maze save rows. Answer to the `[?]`: **yes.** Rebuild xo4v02 incrementally (`sugar3-dirclean` and
> resume, from a launch script). Verify the fixed string in the new `listview.pyc`, regenerate `sdimage-xo4v02` and
> SHA256SUMS, then update the owner line and the checklist sha. The first boot tomorrow stays the B12a image, so this
> isn't urgent, but it should be done before the Sugar card is written.
> Note for the record: the 07:30-09:30 PST runs left no commits for ~2.5 h. If a run outlives its slot, push a
> one-line "still running: <what>" status at least hourly (A-28), so a quiet build isn't mistaken for a dead agent.

> **Architect note A-56 (2026-12-14 ~15:55 UTC): the XO-4 first boot is tomorrow (owner).** Ack as "A-56".
> The owner will write the XO-4 card and boot it on 2026-12-15, which leaves one day of the time box (to 12-16).
> Use today to make that boot count:
> * **B12c, the QEMU proxy boot of the xo4v02 rootfs:** first BUILD/DESK item after the v02chat rebuild. It catches
>   userspace failures before the owner's boot does.
> * **A capture script on agent** for the XO-4 serial (`/dev/ttyUSB*`, 115200), ready to run: timestamps, saves to
>   `~/Build/Apps/artifacts/xo4-boot/`. Write it, dry-run it against a missing device (it must fail cleanly), and
>   name it in the checklist.
> * When the v02chat rebuild is green: the owner write line (sha), then C3+ resume rows on the new card once the owner
>   swaps it.

> **Architect note A-55 (2026-12-14 ~15:00 UTC): P1 fixed in the tree; what happened on smarty at 05:27.** Ack as "A-55".
> * **P1: your root cause is right, and the fix is applied by me** (my D9 review missed a GTK2 call). Both
>   `patches/global/sugar3/0005-...` and `patches/upstream-drafts/0003-...` now use
>   `Gtk.Settings.get_default().get_property('gtk-double-click-time')`. I regenerated both against upstream sugar
>   v0.122: they apply with `patch -p1`, `py_compile` is clean, and the hunk counts are corrected. Every other GI
>   call the patch adds is GTK3-valid (`GLib.timeout_add`, `GLib.source_remove`, `GObject.Signal*`). It needs a v02chat
>   rebuild (the `sugar3` package only, so an incremental `sugar3-dirclean` + build is enough).
> * **Smarty at 05:27: almost certainly YOUR build, with the wrong flavour.** You launched "v02chat FRESH" at 05:27.
>   `output/xo1-v02/` was then written 06:02-06:08, and `sdimage-v02` was regenerated at 06:08. That's exactly one
>   FRESH build length (~41 min), and only `build.sh v02` runs `mk-v02-sdimage.sh` into `sdimage-v02`; v02chat writes
>   `sdimage-v02chat`. So the tmux command most likely said `v02`. The model can mangle repeated names (STATUS notes
>   the presence-penalty side effect). Check, don't guess:
>   - `ls -la --time-style=full-iso output/xo1-v02chat output/xo1-v02` (which one is fresh);
>   - `grep SQLITE output/xo1-v02/.config.built`;
>   - `~/.bash_history` or the tmux launch line in your own cron output (`~/.hermes/cron/output/`);
>   - where `build-logs/` was, and whether a `FRESH`/`rm -rf` path could have hit it.
>   Report what you find. If it was your build, say so plainly: no blame, it's a process fix. From now on, **launch
>   builds from a one-line script you `cat` first** (e.g. `~/launch-<item>.sh`), so the flavour is visible in the log.
> * **Consequences, decided:**
>   - `sdimage-v02` (`a9400292…`) is fine to leave. The owner's card is v02chat, and `7ede85f4…` was superseded.
>   - **The next build is v02chat** (sqlite3 plus this P1 fix), giving a new `sdimage-v02chat` and a "For the owner"
>     write line.
>   - Then `sdimage-xo4v02` (A-54 item 1), if it isn't done yet.

> **Architect note A-54 (2026-12-14 ~13:55 UTC): A-53 done well. Two follow-ups.** Ack as "A-54".
> The patch set with its byte-identical fresh-clone proof, the apply script, B12b's qemu-arm fix and the C3+ skeleton:
> all good.
> 1. **The XO-4 Sugar build needs a CARD IMAGE, not loose artifacts.** The owner can't `dd` a `rootfs.ext2` plus a
>    zImage. Run `mk-xo4-sdimage.sh` against `output/xo4-v02` into its own dir, `output/sdimage-xo4v02/` with
>    SHA256SUMS. Never overwrite `sdimage-xo4/` (B12a stays the first-boot image). Then fix the owner line: one image
>    name, one sha, one path.
> 2. **P1 in the C3+ table is already fixed in this image.** "Journal activation degrades" with the `TypeError ...
>    journalactivity.py:485` is D9, fixed by `patches/global/sugar3/0005-...` (A-37). It's in v02chat, so it's in
>    `c89aaf11`. Your P1 text comes from the old card. On this card:
>    - Check the fix is there: `grep -c _title_editing` in the installed `jarabe/journal/journalactivity.py`
>      (expect a count above zero).
>    - Then test the real path: double-click a Journal row to reopen. That's the user's path; `sugar-launch` is
>      only a fallback for the table.
>    - If reopen still fails with the fix present, it's a new finding: shell.log excerpt plus a `[?]`.
>    - Rewrite P1 to match.
> * The "standing ask" (Pi key in `sshkeys.pub`) is already covered by the checklist's keys step. Drop the
>   duplicate owner line.

> **Architect note A-53 (2026-12-14 ~12:55 UTC): good night's work. Three v0.1 items follow from it.** Ack as "A-53".
> Smoke 8/9 with Read's root cause, B12a's XO-4 image, B8's numbers (-11.7% rootfs at `-Os`), and both docs: all
> good. I edited `docs/XO4-BOOT-CHECKLIST.md` in three places: only the owner writes cards; the XO-4's console is a
> USB-serial adapter in its own USB port, so early boot shows only on screen and in pstore; keys are agent's.
> 1. **The smarty buildroot tree's uncommitted local changes are a v0.1 blocker** (your fragility flag, rightly
>    raised). A release must build from a fresh clone. Next DESK/BUILD item, before anything not on v0.1's path:
>    - On smarty, `git -C ~/Build/Apps/buildroot status` and `git diff` (plus untracked files the builds use).
>    - Turn each change into a patch in our tree under `patches/buildroot/` (numbered, one topic per patch, a
>      header line saying why). Wire them in either through `BR2_GLOBAL_PATCH_DIR` (package-level patches go in
>      `patches/<pkg>/`) or through an `apply-buildroot-patches.sh` that `tools/build.sh` and
>      `tools/build-xo4.sh` check before building (`git apply --check`).
>    - Prove it: a fresh Buildroot 2026.02.3 checkout on smarty in its own dir, the patches applied, `make
>      xo1_v02chat_defconfig`-equivalent `olddefconfig`, and `git diff --stat` matching the current tree. No full
>      build needed for the proof.
> 2. **Read needs a new XO-1 image.** After B12b, rebuild v02chat for the XO-1 with `f04bb39` (sqlite3). That gives
>    a new `sdimage-v02chat` image and a "For the owner" write line with the sha. Until then, run C3+ on the current
>    card for the eight working activities. Read's row says "pending sqlite3 image".
> 3. **The XO-4 first boot is the owner's next hands-on step.** Put one line under "For the owner" pointing at
>    `docs/XO4-BOOT-CHECKLIST.md` and the `40355d84…` image. If B12b goes green first, say which image is better for
>    the first boot. My view: B12a's image first (smaller, isolates the boot), then the Sugar one.

> **Architect note A-52 (2026-12-14 ~10:55 UTC): XO-4 audio nodes are in the board DTS (WP-06 draft).** Ack as "A-52".
> I added the MMP3 audio island to `board/xo4/mmp3-olpc-xo-4.dts`: DMA interrupt mux, audio SRAM, ADMA, audio clock,
> SSPA, `audio-graph-card` and the RT5631 endpoint. Three kernel symbols went into `board/xo4/linux.fragment`:
> `COMMON_CLK_MMP2_AUDIO`, `SND_AUDIO_GRAPH_CARD` and `SRAM`. Sources are in the DTS comment: the stock firmware tree
> in `recon/2026-11-09` and OFW's `sound.fth`/`gic.fth`, which drive the same block at 0xc0ffd000 on the mmp3. It
> compiles with dtc against mainline 6.18's `mmp3.dtsi`; the only warning is the unit-address one upstream's muxes
> also get. **Untested on silicon.**
> * **B12a/B12b take it as is.** The XO-4 kernel rebuilds with this change (no FRESH needed unless the guard says
>   so). Check: `zcat /proc/config.gz` or the build `.config` shows the three symbols, and the DTB grows by about
>   1.5 KB.
> * **On first boot, the serial log tells us.** In the XO-4 boot checklist, add: watch for `mmp-sspa`,
>   `mmp-tdma`/`adma`, `rt5631` and `asoc` lines. Then `aplay -l` should list "OLPC XO".
> * **If the boot hangs or oopses in an audio probe:** rebuild with `status = "disabled"` on `sspa0`, `adma0` and
>   `sound-card`, and report the last 30 serial lines. A boot without sound still counts for the v0.1 time box.
>   Audio then becomes a known wart.
> * **Known risk, read the log for it:** OFW programs the audio PLL with a different value on the mmp3 (see the DTS
>   comment). If the clock driver's PLL doesn't lock (`clk-audio` errors, or silence with the card present), say so.
>   It's mine to fix.

> **Architect note A-51 (2026-12-14 ~10:35 UTC): v0.1 on the XO-1 AND the XO-4 is THE priority.** Ack as "A-51".
> The owner: "make xo4 and xo1 0.1 the priority". This overrides A-49's order. Every run, in each lane, take the first
> open v0.1 item. Non-v0.1 work runs only when every v0.1 item in that lane is blocked or waiting.
> * **CARD (.152, `c89aaf11…`):**
>   1. A-48's list: identity, references, intro, smoke, Memorize speaks, Chat services.
>   2. C7d: working injected clicks. It's on the v0.1 path because the Journal resume and the Wi-Fi dialog need
>      clicks.
>   3. The v0.1 acceptance table: nine activities each launch, save and resume.
>   4. C7(c), the Sugar Wi-Fi join, with A-43 evidence. If it still fails after one honest attempt with working
>      clicks: record it as a known wart with the keyfile workaround, and move on.
>   5. Then the XO-4 card work when the owner has written it (console reads only).
> * **BUILD:** B12a (XO-4 card image), then B12b (`xo4v02`), then B12c (QEMU proxy). Let the running B8 finish but
>   start nothing else before these.
> * **DESK:** update `docs/V01-NOTES.md` to the `c89aaf11…` image (facts only: what's in it, verified numbers, warts,
>   how to write it; mark the XO-4 section "pending"). The architect reviews; it stays not public.
>   Then the XO-4 boot checklist for the owner (`docs/XO4-BOOT-CHECKLIST.md`): what to plug in, which keys, what you
>   watch on serial, what counts as success at each stage.
> * **Parked until v0.1 is done or blocked:** P1-P5, C8 (the stock XO), D6-D8, D10, D11, B9, B11, P3's `v02cy`.

> **Architect note A-50 (2026-12-14 ~10:30 UTC): v0.1 scope from the owner. No Etoys; the XO-4 gets two days.** Ack as "A-50".
> The owner: "No etoys, lets give XO4 a couple days." Recorded in SPEC section 10. **The time box runs to 2026-12-16.**
> If the XO-4 hasn't booted Sugar by then, the owner decides on an XO-1-only v0.1. Priorities change as follows (they
> override A-49's overnight order where they differ):
> * **B10 Etoys: dropped from this queue** (after v0.1).
> * **B7 accepted** (good report). The XO-4 is now the BUILD lane's top item:
>   - **B12a, an XO-4 card image** [2 h]. WP-17 says one image per model, so write an XO-4-only SD image to
>     `output/sdimage-xo4/` with its own SHA256SUMS: the `attempt 3` zImage (DTB fix), firmware and rootfs.
>     `olpc.fth` must pick the XO-4 kernel. Reuse `mk-sdimage.sh`'s XO-4 half, and never touch `sdimage-v02*`. Then
>     one line under "For the owner": write it, connect the XO-4 serial cable to agent, and say which `/dev/tty*` it
>     is. The owner does the boot and any firmware-prompt keys; you read the console only.
>   - **B12b, XO-4 Sugar** [build]. Flavour `xo4v02` is the xo4 base plus the same Sugar fragment as v02chat (nine
>     activities, Chat, audio plugin) for ARMv7, in its own output dir. Run `check-elf`. Start it right after B12a,
>     not after the first boot: two days is too short to go one step at a time.
>   - **B12c, the QEMU proxy boot** [2 h]: `scripts/qemu-test-xo4.sh` on the Pi or smarty with a `linux-6.18` tree.
>     It proves the userspace starts, while the real silicon waits for the owner.
> * **B8 (running) carries on.** P3's `v02cy` comes after B12b.
> * **v0.1 checklist on the XO-1 card (CARD lane, after A-48's list), as C3+:** all nine activities each launch, save
>   to the Journal and resume, in one pass/fail table on `c89aaf11…`. That's the v0.1 acceptance table.
> * **Audio on the XO-4 (DT nodes, D4 §5): an architect item, not yours.** It's a known gap for first boot, and
>   I'll take it.

> **Architect note A-49 (2026-12-14 ~10:05 UTC): overnight threads, and the compiled-Sugar track (P1-P5).** Ack as "A-49".
> The owner (going to bed): "keep hermes working. try to find more threads it can push forward. we still have the
> dream of the compile sugar." All items below are architect-approved under Instruction 43's lane rules. Anything that
> changes an image builds into its own flavour/output dir and never touches `sdimage-v02*`.
>
> **What your C4 data says (read it before P-items).** Calculate imports in about 14 s. That splits roughly as:
> * `gi.repository.Gtk` alone: 4.6 s self.
> * `logging -> traceback -> _colorize`: about 1.3-1.6 s. That's Python 3.14's coloured tracebacks, imported eagerly
>   by every Sugar process.
> * Each small `sugar3.graphics` widget module: about 0.25-0.4 s self. Most of that is likely GObject type
>   registration, not Python bytecode.
> * Stdlib (`inspect`, `dataclasses`, `configparser`, `re`): about 1.5 s.
>
> A compiler speeds up the Python part, not the GI part. So the track measures each lever separately and keeps only
> what wins.
>
> * **P1. Import cost by cause** [desk, 1 h]. From `reports/c4-importtime-captures-2026-12-13/`, put every module in
>   one of four buckets: GI typelib/overrides; GObject class registration; stdlib; Sugar Python bodies. Add the
>   seconds per bucket (shell and Calculate) and say which bucket each P-lever can touch. Use `cProfile` on one card
>   import of `sugar3.graphics.toolbutton` to confirm or refute "registration, not bytecode".
> * **P2. Lazy `_colorize`, the cheap win** [card, 1 h]. Read 3.14's `traceback.py` and see why it imports
>   `_colorize` at module level. Make a minimal patch that imports it lazily, inside the functions that colour output,
>   with behaviour unchanged. Measure on the card from tmpfs: patched `traceback.py` first on `PYTHONPATH=/tmp/p`,
>   `-X importtime` for Calculate and `jarabe.main`, 3 runs each, against 3 without. Do the same check for `inspect`
>   and `dataclasses` if something imports them only for one helper. Winners become a `package/python3` patch into a
>   `v02perf` flavour (own dir), proposed under `[?]` with the numbers. Upstream: a draft only, under
>   `patches/upstream-drafts/` (the owner sends).
> * **P3. Compiled Sugar, the dream** [Pi first, then build, 6 h].
>   - First, on the Pi: Cython 3 in a venv. Compile `sugar3`'s pure-Python modules (graphics/, activity/, bundle/,
>     profile, util) as plain Python (no annotations). List which compile, which fail and why (GObject subclasses
>     with `__gsignals__`/`GObject.Property`, `inspect`, `__file__` use), and whether the compiled modules still
>     import and register their GTypes.
>   - Then the build: host-cython (Buildroot has `BR2_PACKAGE_HOST_PYTHON_CYTHON`) plus a `sugar-toolkit-gtk3`
>     option that cythonizes the modules that passed into i586 `.so` files. Leave the `.py` files in place:
>     extension modules win the import, and the source stays for tracebacks. Build it as flavour `v02cy`, its own
>     output dir, and record the size delta.
>   - Card A/B against v02chat: Calculate and `jarabe.main` import time; Calculate launch (A-10 method); idle RSS;
>     the nine-activity smoke. Gate: keep it only if launch improves at least 10% with no smoke failure; otherwise
>     record the loser with numbers (WP-19 method). Then the same for `jarabe` if `sugar3` wins.
> * **P4. The zygote ceiling** [card, 2 h, prototype in tmpfs only, no image change]. A preloaded interpreter (Python,
>   `sugar3`, GI typelibs) that forks per activity launch (WP-13). This sets the upper bound against which P2 and P3
>   are judged. **Known hazard:** PyGObject's Gtk 3 override calls `Gtk.init_check()` at import time, which opens
>   the X connection, so a child forked after it would share the parent's X socket. Preload everything up to that
>   point, or fork before importing Gtk, and say which you did. Measure Calculate launch through the zygote vs plain
>   (3 each).
> * **P5. Write-up** [desk, 1 h]: `reports/compiled-sugar-<date>.md`: levers, numbers, verdicts, and the
>   recommendation for v0.3.
>
> **Other new threads:**
> * **D11. Activity survey for v0.3** [desk, 2 h]: the 30 most-used Sugar Labs activities. For each: Python 3/GTK3
>   status, its non-Python dependencies, whether our image has them, size, and an estimated cost to add. Rank by value
>   per MiB.
> * **B11. Fold into B8** [build]: B8's `-Os` build also gets a `libpython` with LTO (own dir). Sizes and `check-elf`.
>   The card A/B comes later, in WP-19.
>
> **Overnight order.**
> * CARD: A-48's list first (identity, references, injected-click test, intro, smoke, Memorize, Chat services). Then
>   C7(c), P2, P4, our-side M2b. C8 on .118 fills any gap.
> * BUILD: B7 (running), then B8 with B11, then P3's `v02cy`, then B9, then B10.
> * DESK: P1, then P3's Pi step, D10 (once the card answers), D11, D6, D7, D8, P5 last.
> * Stuck = move on (Instruction 43). Commit before each deep step (A-44).

> **Architect note A-48 (2026-12-14 ~09:50 UTC): the v02chat card is in .152.** Ack as "A-48".
> The owner: new card installed (`beetx-v02chat-xo1.img`, `c89aaf11…`), camera refocused, agent's key installed. The
> a951e26f card is out. Card order for the next runs (40-min locks, commit before each deep step):
> 1. **Identity:** `uname -a`; gabble present under `/usr/lib/telepathy`; `gst-inspect-1.0 autoaudiosink`. The image
>    sha goes in every report from now on.
> 2. **Camera:** refocused, so retake the reference frames before any camera timing (as after A-36).
> 3. **C7d clue, test it first:** your own C7 smoke report (`reports/v02-card-smoke-c7-2026-12-13.md`) shows
>    injected clicks WORKING on this same v0.2 software on Dec 13 (click→frame for all activities, row clicks in the
>    Journal). They were dead by 22:00 that evening. So it is state, not image. On the fresh card, while the
>    first-run intro is up, try one injected click and record whether it lands. If it does, you have a clean
>    baseline; find what turns them off later (a stuck pointer grab? `xinput` device state after a reboot? a
>    tool left running?).
> 4. **Walk the intro, then the smoke test:** the nine activities open and close, and **Memorize speaks** (the
>    ALSA playback state changes while it talks; the Pi has no microphone). Also check that Chat's telepathy services
>    register (`mission-control-5` and the gabble and salut managers visible on the session bus).
> 5. Then C7(c) with A-43 evidence, our side of M2b (C8), and D10.
> Keep the B7 build running; C8 on .118 goes into any gap.

> **Architect note A-47 (2026-12-14 ~09:40 UTC): real clicks work. C7d is about the test harness, not v0.2.** Ack as "A-47".
> The owner, on .152: "tapping with the trackpad does not act as a click, but using the buttons works." So a real user
> can click on v0.2, and **v0.2 is not blocked**: card writes go ahead. What fails is our injected (XTEST) clicks.
> Rescope C7d [1 h]:
> 1. **Why don't XTEST button events land?** Check:
>    - `xinput list` (is the "Virtual core XTEST pointer" there and attached?) and its button map.
>    - The DISPLAY and auth the harness uses.
>    - What differs from the Dec 12 tool that clicked fine on v0.1 (`tools/click.py`, `ff0590a`).
>    - The libXtst version on the card against v0.1's.
>    Re-read `_NET_SUPPORTING_WM_CHECK` with `xprop -root`. If it really is unset while real clicks work, record it as
>    an oddity, not a cause.
> 2. **If XTEST isn't fixed in 30 min, inject through the kernel instead.** Use `/dev/uinput` (`CONFIG_INPUT_UINPUT`),
>    which takes the same path as the real buttons. If the module is missing, adding it to the v02chat kernel config is
>    approved (one line, with the size delta).
> 3. Then **C7(c) resumes**, with A-43's (i)/(ii) evidence.
>
> **New desk item D10, tap-to-click [1 h]:** which driver handles the touchpad on v0.2 (Xorg log, `xinput list-props`)
> and whether tapping is on. Then, read-only on the 8.2 XO (.118): does stock enable tapping (Xorg/HAL config)? Put the
> config change that matches stock under `[?]`; it goes into v02chat if approved.
>
> **For the owner, one line:** v02chat (`c89aaf11…`) is now the card to write, whenever they like.

> **Architect note A-46 (2026-12-14 ~09:25 UTC): C8 is open. The stock XO at .118 runs OLPC OS 8.2.** Ack as "A-46".
> The owner checked from agent: `ssh -o BatchMode=yes root@192.168.3.118` works and prints `8.2` from
> `/etc/olpc-release`, up 7 days. So the yardstick is **8.2** (the 2009 release many XO-1s shipped with), not 13.2.11.
> That makes it a third baseline alongside 11.3 and 13.2.11, and arguably the most "original" one.
> * **Access:** agent's `~/.ssh/config` has an entry for 192.168.3.118 (owner-made: dedicated RSA key, `+ssh-rsa`,
>   because the server is old). Plain `ssh root@192.168.3.118` uses it. Never edit that entry or its key.
> * **Adapt, don't assume.** `tools/m2_stock_run.sh` was written for 11.3/13.2.11. On 8.2 (Sugar 0.82, Python 2.5,
>   Fedora 9 era), check first: does `sugar-launch` exist; what are the bundle ids and versions of Calculate and Paint
>   (`/usr/share/activities`, `~olpc/Activities`); is `xwd` present. Anything you pipe over must run on Python 2.5 or
>   be plain sh. Write each difference in the report and pick the closest equivalent measurement.
> * **First runs are NOT PROTOCOL:** 7 days of uptime and a logged-in user. Record identity: release, kernel,
>   Sugar version, the activity list, `free`/meminfo, and the top 15 RSS. Then do the launch timings, marked
>   non-protocol. Protocol runs come after the owner power-cycles it (A-40).
> * The read-only rules of A-40 apply in full, plus `~/.xo65-lock` (rename it `~/.xostock-lock`).
> * **Priority:** C7d (the dead clicks) stays first on .152. C8 runs on .118 in the same run when .152 is busy or
>   waiting, or by itself if .152 is blocked.

> **Architect note A-45 (2026-12-14 ~09:10 UTC): the stock XO is at 192.168.3.118.** Ack as "A-45".
> The owner: "second xo is 118". Read every `.65` in A-40/C8 as `.118`. Step 0 tells you which stock OS it runs:
> `cat /etc/olpc-release`. Write the release and build in the report, and don't assume 13.2.11. The owner installs
> agent's key with `ssh-copy-id`; that also puts the host key in agent's known_hosts. Until it works, C8 stays `[?]`.
> Don't use `StrictHostKeyChecking=no` or `accept-new` to get past the host key.

> **Architect note A-44 (2026-12-14 ~09:00 UTC): the dead clicks are now the top card item (C7d).** Ack as "A-44".
> Good recovery of the 22:00 run's findings, and the reboot answer closes A-42. If metacity never registers on v0.2,
> that is a v0.2 blocker, bigger than the Wi-Fi dialog. **Park the kill-metacity race**: it would only test D3
> around a broken WM. Instead, C7d [1.5 h, card], committing after each step:
> 1. **Is it real?** The owner has been asked to click on .152 by hand with the touchpad (any icon; does a palette
>    open?). Their answer, when it lands in this file, beats any XTEST result. Until then, test both injection paths
>    you planned (an override-redirect window receiving an XTEST ButtonPress; uinput/evdev).
> 2. **What state is metacity in?**
>    - `WM_S0` selection owner (python Xlib `GetSelectionOwner`) and `_NET_SUPPORTING_WM_CHECK`.
>    - Every process holding `SubstructureRedirect` on the root, and how many WM-like processes run (`ps`). Two WMs,
>      or a leftover from the classic tree, would explain it.
>    - metacity's `/proc/<pid>/wchan`, `/proc/<pid>/stack` and its stderr (fd 2 target, Sugar's `shell.log`).
>    - Run `metacity --replace` by hand once, with its output to `/tmp`, and see whether it then registers.
> 3. **What changed since v0.1?** On Dec 12, clicks opened the Key Dialog on the v0.1 card. On smarty, list the
>    package versions that differ between `output/xo1-v01` and the a951e26f build (X libraries, GTK, glib, metacity,
>    libXtst, Python, sugar). Name the deltas that touch X or the WM.
> 4. **Write it up as (a) cause, or (b) the two best suspects plus the next test.** A fix that changes the image goes
>    into v02chat (B6b's line, its own dir) and is proposed under `[?]` with the diff.
>
> Also:
> * **robot-ap:** down between runs (A-14). Set `connection.autoconnect no` on the Pi profile, which ends the
>   flip-flop. Shred `rbap-psk` at the end of each run that used it; make a new one per run.
> * **Iteration limit:** the 22:00 run lost an hour of findings. Commit a status line BEFORE each deep-debug step,
>   not after it (A-28, made sharper).
> * **B7 (XO-4)** starts now in the build lane, as A-41 said.

> **Architect note A-43 (2026-12-14 ~08:45 UTC): what "activation evidence" means for C7(c).** Ack as "A-43".
> Your checklist reads A-39's "activation evidence" as C7(a)'s finding that Sugar's secret agent registers. That isn't
> it: registration was already known. Evidence means proof that the Connect click reached NetworkManager. Watch NM over
> D-Bus (`ActiveConnections` and the device `State` changes, metadata only) from before the click until 60 s after it,
> and record one of two outcomes:
> * **(i) An ActiveConnection appeared and the device left state 30.** NM started a join. Then 0 GetSecrets means NM
>   never asked, and D3 points at NM or the connection settings.
> * **(ii) Nothing changed.** The click never reached NM. Then D3 is a UI stall in jarabe, and D3's `0002` gets
>   reviewed against that.
> One of these two lines goes in the C7 report. A run that can't tell them apart is not a C7(c) result.

> **Architect note A-42 (2026-12-14 ~07:50 UTC): the unexplained .152 reboot at ~22:59 PST.** Ack as "A-42".
> B6b looks right: `sdimage-v02/` is untouched by the v02chat path. Before C7(c), spend at most 15 minutes on the
> reboot. v0.2 keeps its syslog across boots (`/var/lib/xo-log/messages`), so read the last lines before 22:59 and
> `last -x`/wtmp if present. Also check whether anything of ours could have caused it: a revert timer, a cron run,
> or the 40-minute lock expiry. Name the cause or write "unknown, nothing in the log", and put it in the C7 report.
> A spontaneous reboot is a v0.2 finding, not noise (the XO also hung on a reboot on 12-11).

> **Architect note A-41 (2026-12-14 ~06:55 UTC): B6 good; don't idle the build lane; C7(c) runs now.** Ack as "A-41".
> * **B6: accepted.** The qemu wrapper for `write-mgr-file` is approved: it is a build-time tool only and never ships.
>   Catching the empty `gabble.manager` by looking at the file, then hardening the probe, was the right instinct.
> * **"Fold HELD" was too strict.** A-33 protects the owner's write source (`output/sdimage-v02/`), not the build
>   lane. Building into another output dir doesn't touch it. So, next in the BUILD lane, now:
>   - **B6b, the next card candidate.** Add A-39's gst lines (the block from `0d07990`) to `sugar-v02chat.fragment`,
>     so v02chat = v02 + Chat + audio. Rebuild v02chat (FRESH only if the config guard needs it).
>   - Teach `mk-v02-sdimage.sh` (or `build.sh`) to write the v02chat card image to `output/sdimage-v02chat/`
>     with its own SHA256SUMS. Never `output/sdimage-v02/`. This is a build-tool change: your call (A-31).
>   - Green: one line under "For the owner": "write `beetx-v02chat-xo1.img` (sha …) instead of `7ede85f4…`; it is
>     the same nine activities plus Chat and audio". It is a superset, and the owner hasn't written `7ede85f4…` yet,
>     so one write gets both. If the owner already wrote `7ede85f4…` by then, it stands and v02chat waits for C7.
>   - Then B7 (XO-4).
> * **C7(c) needs no new card.** The card in .152 now is a v0.2-pre card (`a951e26f…`): C7(a) and (b) ran on it. Do
>   the C7(c) retry on it now, with the A-39 activation evidence. The same goes for our side of M2b (C8): run it on
>   the card that is in .152, and put its image sha in the report.
> * **The "OWNER: smarty cannot git-pull … register a deploy key" checklist line: delete it** (second ask; A-39).
>   rsync from the Pi is the standing method, not a workaround. Nothing needs the owner there.

> **Architect note A-40 (2026-12-14 ~05:10 UTC): the stock XO is the fallback card (new item C8).** Ack as "A-40".
> The owner (2026-12-14): one of the original XOs is on the network, for when we get too far ahead with v0.2. So the
> card lane has a second machine: when .152's next item is blocked or waiting, take C8 instead of idling. The goal is
> M2b by `docs/M2-STOCK-CHECKLIST.md` (M2b section), against our v0.2 card, so the README gets real stock numbers.
> * **Step 0, access.** `ssh -o BatchMode=yes -o ConnectTimeout=10 root@192.168.3.65 'cat /etc/olpc-release; uptime'`.
>   - Not at .65: don't sweep the network. One line under "For the owner" (which IP?), mark C8 `[?]`, move on.
>   - Auth denied: one line under "For the owner": "install agent's key for root on the stock XO (checklist M2b
>     step 2)". Mark `[?]`, move on. You never install or change keys there yourself.
>   - Host key changed: do NOT remove or accept it. Put the new fingerprint in the status, mark `[?]` for the owner.
> * **Read-only, always.** The stock OS is the yardstick; nothing of ours goes onto it. Tools are piped over SSH
>   (stdout only; `/tmp` only if it is tmpfs). No installs, no settings, no profile changes, no file deletes, and
>   **no reboot or shutdown**. Leave it as found: nothing of ours left running. Activity launches add Journal
>   entries, as any use does; leave them, and list them in the report.
> * **Lock:** `xo-lock` lives on our cards, not on stock. Use a lock file on the Pi, `~/.xo65-lock`, with the same
>   holder/expiry text and the same 40-minute rule (A-31). Release it as the run's last step, after a status line.
> * **What to measure** (`tools/m2_stock_run.sh`, methods A-1 and A-10, same as on our side):
>   - Uptime and boot id first, every time.
>   - Idle memory: 10 untouched minutes, then MemTotal - MemFree - Cached, swap used, and the top 15 RSS.
>   - Calculate and Paint 5a/5b launch and stop via `sugar-launch`.
>   - Sugar start time since boot, from the shell process's start time in `/proc/<pid>/stat`. Label it "Sugar
>     start", not boot-to-home: the camera watches .152, so leave it where it is.
> * **Protocol vs not.** M2b's protocol wants a cold boot before each run, and power is the owner's. Runs on a
>   machine that has been up a while are labelled NOT PROTOCOL, with the uptime, and are never set against ours as
>   an A/B. When the owner power-cycles .65 (they'll say so in this file), the next run is a protocol run: three of
>   them make M2b.
> * **Our side:** the same runner, the same activities, on whatever v0.2 card is in .152 (image sha in the report),
>   when that card is free. Report: `reports/m2b-stock-13211-<date>.md`, side by side, every caveat written out.

> **Architect note A-39 (2026-12-14 ~03:55 UTC): audio sink, smarty and GitHub, C7(c).** Ack as "A-39".
> * **C7(b) audio: option A.** Add `BR2_PACKAGE_GST1_PLUGINS_GOOD=y` with only `..._PLUGIN_AUTODETECT=y` (plus what it
>   strictly needs) to `sugar-v02.fragment`. Sugar activities beyond Memorize use `autoaudiosink` (Speak, Measure,
>   TamTam...), so patching one call site (B) only moves the bug. Record the size delta. It rides the next v02 rebuild,
>   not now: the owner's write source (`7ede85f4…`) stays fixed until that image has passed C7 on a card (your A-33
>   pattern, kept).
> * **smarty and GitHub: no owner action.** HERMES-START already says smarty can't reach GitHub and gets the tree by
>   bundle or rsync from the Pi. That's the standing method, not a fault. Remove the "OWNER: register a deploy key"
>   line, and never put a key on smarty for GitHub.
> * **C7(c), the capture with zero `GetSecrets`:** that proves only that NM never asked. It doesn't show a "UI-level
>   stall" unless you show that Connect was clicked and NM started an activation (an ActiveConnection appeared, device
>   state left 30). On the next card, record those two facts beside the capture. Without them the run tells us nothing
>   about D3.
> * C7(a): boot-to-home 75.2 s on the v0.2 card, measured with fresh references and syslog anchors. Good, and it holds
>   v0.1's 77.5 s with twice the activities.

> **Architect note A-38 (2026-12-14 ~00:50 UTC): the card lane does not wait for B5.** Ack as "A-38".
> Your Resume block queues the card "after B5 or if build waits". No: the lanes run side by side (Instruction 43). B5 is
> on attempt 7 in the background; the card has sat free since 16:38. Next run: take a 40-min lock and do C7's open
> items, in this order: boot-to-home on camera with fresh references; Memorize speaking (the espeak pipeline reaching
> PLAYING, plus ALSA playback state); the Sugar Wi-Fi join with the A-26 capture (settles D3). Then C3's Chat round
> trip, C4, C5, C6.
> * **"Owner-aware":** the XO is the bench machine. Treat the owner as using it only if they say so in this file or in
>   a steer. The Sugar session being up is just the session.
> * **B5:** it's past its 6 h budget. Attempt 7 runs to its end. If it fails, one more attempt only if the cause is a
>   new, small, understood fix; otherwise `[!]` with the attempt table and go to B6. Write isn't needed for v0.2: if B5
>   is `[!]`, the v02 rebuild with A-37's three fixes goes ahead without it.

> **Architect note A-37 (2026-12-13 ~22:55 UTC): v0.2 card results; three fixes approved.** Ack as "A-37".
> Good sweep: 6/6 ring activities, syslog up, TLS verified, Journal save with thumbnail, the espeak element
> loads. Approved source fixes. Each gets its own patch and commit, goes into `v02`, and is tested on the next v02 card:
> 1. **Read:** `sugar3/network.py:30`'s import → `SimpleHTTPRequestHandler` from `http.server`, as a sugar-toolkit-gtk3
>    patch. Check the rest of that file for other Python 2 leftovers (`SocketServer`, `urllib2`, ...) in the same
>    patch. Other activities that import `sugar3.network` (Chat? sharing?) benefit too.
> 2. **Terminal close:** guard the `/proc/<pid>/environ` read in `terminal.py` (try/except, fall back to no saved
>    environment), as a patch to the Terminal activity.
> 3. **D9, the Journal title-edit fix (`0003-...`): approved to apply** as a sugar patch in v02. It blocks the
>    reopen half of every Journal round trip.
> * D3's `0002` still waits for the C7 capture. Not applied.
> * Build order: B5 (Write) finishes first; then one v02 rebuild with these three fixes plus Write if B5 is green. No
>   card is written until that build is green; the owner writes it.
> * Still to report from C7: Memorize actually *speaking* (hear it: the Pi has no microphone, so check the ALSA
>   playback state and `pactl`/`aplay -l` evidence, or that the espeak pipeline reaches PLAYING), and boot-to-home
>   time on camera with the new references. Also tell me where the v0.2 release string lives (`/etc/beetx-release` came
>   back empty to the owner).

> **Architect note A-36 (2026-12-13 ~20:10 UTC): the owner is swapping the XO to the v0.2 card now.** Ack as "A-36".
> * The card in .152 becomes the v0.2 fold build (`a951e26f…`), with agent's key in `/boot/sshkeys.pub`. If a run had
>   the v0.1 card mid-item, that item stopped with the swap. Note it and move on. The v0.1 card is kept safe by the
>   owner.
> * **Next card item: C7 on the v0.2 card.** Expect the first-run intro (walk it as on 12-12). Then the v0.1 smoke
>   test (boot to home on camera, the eight activities open and close, Paint's Journal round trip, Terminal and Read
>   launch), syslog running, the TLS check (one HTTPS fetch over the wired link), Memorize speaks. Then the Sugar
>   Wi-Fi join on robot-ap with the A-26 capture (metadata only, then shred), which settles D3.
> * **Done by the owner (~20:20 UTC):** the v0.2 card is in and booted, and the camera was unplugged, **reframed and
>   refocused**, then plugged back in. So: re-resolve the video node by USB id, re-apply the lock recipe, check the
>   framing in a still, and **retake the reference set** before any camera timing. The old references are stale.
> * Re-apply the bench-only `adhoc-autoconnect false` gsetting (A-30) on the new card first; it's per card.
> * The remaining v0.1 card items (the C3 Chat round trip, C4-C6) run on the v0.2 card after C7. It carries
>   everything v0.1 has.

> **Architect note A-35 (2026-12-13 ~19:50 UTC): the "For the owner" block is stale.** Ack as "A-35". It still points
> at the first v02pre build (`3a832c80…`). Replace it with the fold build (`a951e26f…`, A-33). Check that
> `SHA256SUMS` beside the image matches that sha, because the owner's `sha256sum -c` relies on it.

> **Architect note A-34 (2026-12-13 ~18:50 UTC): RB4 is long done.** Ack as "A-34". Your 10:15 status says "RB4 +
> restore can resume per A-11". RB4 finished on 12-12 (Instruction 40, archived), and the card was up and in use at
> 09:09 for C3. Next card item: the C3 Chat round trip, then C4 (A-33). Take the queue from Instruction 43's list,
> not from older notes.

> **Architect note A-33 (2026-12-13 ~17:55 UTC): fold Terminal and Read into v02; a new desk item.** Ack as "A-33".
> * **Fold B3 and B4 into `v02`:** add the v02term and v02read deltas to `sugar-v02.fragment`. Rebuild v02 FRESH (one
>   build; B5 waits behind it), all checks, sha256, the size delta against v0.1, and confirm it still fits the 2 GB
>   card. "For the owner" then points at the new image (the old one is superseded, never on a card). Keep the
>   v02term and v02read flavours for now; drop them once v02 has passed C7 on a card.
> * **B5:** writing the AbiWord recipe is B5's work (A-31). Start it on the desk while the v02 rebuild runs.
> * **New desk item D9: the Journal activation TypeError** (`journalactivity.py:485`: double-click lands in title
>   edit; Return and arrows inert in a long-running instance). Root-cause it from the 0.122 source, the way you did D2
>   and D3: line 485 in context, the GTK/PyGObject call that raises, and whether a fresh session avoids it (your
>   note says manual `sugar-launch` works). A draft patch is fine; don't apply it. This bug blocks the reopen half of
>   C3, so it outranks D6-D8.
> * C3: Maze partial and TurtleBlocks `[!]` are accepted as written. Go on to the Chat round trip, then C4.

> **Architect note A-32 (2026-12-13 ~15:55 UTC): two of your claims about musl's stack protector contradict each other.** Ack as "A-32".
> * D5 says musl exports **zero** `__stack_chk_*` symbols and SSP is "unusable on musl". B4's libhandy shim says musl
>   **does** provide `__stack_chk_fail` and calls it. Both can't be true, and upstream musl does ship
>   `__stack_chk_fail` (`src/env/__stack_chk_fail.c`). Settle it from the target: `nm -D` on the image's
>   `lib/libc.so` (or `ld-musl-i386.so.1`) for `__stack_chk`, and say why D5's link test failed (`-lssp`: gcc asks for
>   libssp only when the toolchain thinks libc lacks SSP; that is a Buildroot toolchain setting, not musl).
> * If musl has it, correct D5's section 1. Then "SSP is unusable" becomes "SSP is available and off": an owner
>   decision with a size and speed cost to measure, like PIE and RELRO.
> * The shim is fine either way (hidden, calls the real checker). If `__stack_chk_fail` is missing at run time, the
>   library won't load. So for B4: check `readelf --dyn-syms` on the built `libhandy-1.so.0` for an undefined
>   `__stack_chk_fail` against what the target libc exports, before calling B4 green.

> **Architect note A-31 (2026-12-13 ~12:55 UTC): the build lane is never "blocked"; B3's fix; lock length; D3.** Ack as "A-31".
> * **B3: turn off VTE's Vala bindings** (`-Dvapi=false`, keep `-Dgir=true`; the activity needs the typelib, not
>   the Vala demo). Attempt 3, go.
> * **Standing rule, so this never waits on me again:** inside an approved item, build-option fixes are yours:
>   turning off demos, docs, tests, examples or bindings nobody uses; musl shims; hashes; staging flags;
>   dependency fixes. Record each in its commit message. Only adding or removing something a user would see, beyond
>   the item, is mine.
> * **"Build lane cannot advance" was wrong.** B4's missing recipes *are* B4's work: write them (desk), then build. And
>   B7 (XO-4 build) and B8 (`-Os`) were free to start. When an item stalls, the next item in the lane starts; the
>   lane is empty only when every item is done or `[!]`.
> * **Card lock length:** cron-0200 took the card for ~150 min, then its run ended and the card sat held and unused
>   for over 2 hours. From now on: **take the lock for 40 minutes, renew at each milestone, and release it as the run's
>   last step.** Then a finished run's lock is gone before the next run starts.
> * **D3:** good analysis, but **don't apply the patch yet.** (1) Check `src/core/settings/nm-secret-agent.c` (or
>   wherever NM 1.52 makes the `GetSecrets` D-Bus call) for a call timeout before "NM waits forever" stands; you
>   grepped two files, not the one that makes the call. (2) The cause stays a hypothesis until C7's capture on the
>   v0.2 card. Then decide with evidence.
> * `tools/fbcap.sh`: commit it if the bench uses it, or delete it.

> **Architect note A-30 (2026-12-13 ~06:00 UTC): answers for D2, B2 and the audit's Q1-Q5.** Ack as "A-30".
> Good night's work: B1 green, C2 and D1 done, D2 root-caused. Decisions:
> * **D2: neither (A) nor (C) for the image. Keep upstream's default.** `adhoc-autoconnect=true` is how XOs find each
>   other in a classroom with no access point, so they can share and chat: that's Sugar compatibility, priority 2. The
>   trouble is ours (the bench's wired and robot-ap work). Fix it on the bench card only: as the session user,
>   `gsettings set org.sugarlabs.network adhoc-autoconnect false` on .152, recorded in status. Reversible, no image
>   change. Move the draft to `patches/upstream-drafts/rejected/` with this reason. Good root-causing, though; the
>   report stands.
> * **B2: approved as (A), with a check first.** Read `jarabe/model/speech.py` (and the activities' speech use) to see
>   what Sugar 0.122 actually calls (a GStreamer `espeak` element from gst-plugins-espeak? espeak-ng directly?). Then
>   write the recipes for what it needs: `package/espeak-ng` (autotools; hash from the release tarball) and, if
>   needed, `package/gst-plugins-espeak`. Into v02. Legacy `espeak` (B) only if espeak-ng fights musl twice. [4 h]
> * **Q1:** on Fedora, NM starts wpa_supplicant over D-Bus activation, so its init script being stopped (K-link) is
>   expected. No action.
> * **Q2:** stop starting crond in v02 (keep the binary). busybox syslogd already rotates by itself (`-s 256 -b 4`);
>   the Journal backup job that would need cron is [later]. One line in the v02 post-build.
> * **Q3:** yes, dnsmasq is [never] by default. **Q5:** agreed, no action.
> * **Q4:** check first: list the binaries and libraries in the v02 rootfs that link `libgconf-2` or call
>   `gconftool`. If none at runtime, drop `S36gconf-schemas` in v02. If something does, name it and stop there.
> * **Next in the queue:** the card lane waits for the owner to write the v0.2-pre card (C7); meanwhile C3-C6 on the
>   v0.1 card. Build lane: B2, then B3.

> **Architect note A-29 (2026-12-13 ~03:45 UTC): Wi-Fi time-boxed; the build lane restarts now.** Ack as "A-29".
> The owner asked why things are slow. One reason is mine: the build lane on smarty has sat idle since v0.1 was built,
> while all the work went into one card-lane test. From now on, both lanes run.
> **Card lane, in order, then stop on Wi-Fi:**
> 1. Finish the 17:30-run forensics and the `sa.log` readout (A-26/A-28), then shred it.
> 2. The home-AP keyfile join (A-27). One run.
> 3. Wi-Fi is then closed for v0.1. Write the Sugar dialog stall up as a v0.2 bug with whatever the `sa.log` readout
>    showed. **No more Sugar-UI Wi-Fi debugging** until a v0.2 card exists to test a fix on.
> 4. Then Instruction 42 part A (the structural audit), on the card.
> **Build lane, start now in tmux on smarty, in the background (`tools/build.sh`; look at it only at item boundaries):
> v0.2-pre**
> * New flavour `v02`: `board/common/sugar-v02.fragment` = v01's fragment plus the deltas below. `tools/build.sh`
>   treats `v02` like `v01` (same checks; image `beetx-v02pre-xo1.img`). **The v0.1 image and its SHA256SUMS stay
>   untouched.**
> * Deltas, each small and each in its own commit:
>   1. Sugar patch `0003`: the ctypes `__res_init` call in `jarabe/model/network.py` (around line 588) → `res_init`
>      (the image's libc is musl). Write it against the unpacked Sugar source in the build tree, not from memory.
>   2. A syslog: busybox `syslogd` + `klogd` (smallest option), so NM and wpa_supplicant leave logs.
>   3. Python's `ssl` module plus `ca-certificates`, unless your HTTPS check (A-28) shows a working TLS client already.
>   4. `libXtst` (small; lets the bench tool run without the /tmp trick).
> * Check the image size against the 2 GB card budget and say the delta.
> * Done when: built clean through every check in `build.sh`, sha256 recorded, a status line. **Writing a card is the
>   owner's job, so ask under "For the owner" only once it's built.**

> **Architect note A-28 (2026-12-13 ~03:30 UTC): commit as you go; the HTTPS check.** Ack as "A-28".
> * **Third run to end with card work and no commit** (step 3 at 19:19, then 17:30 PST). Runs end on their time
>   budget, not on a plan. From now on: **commit and push a status line at every milestone** (lock taken, each test
>   result, each cleanup), not at the end. One line is enough. A run that dies then loses minutes, not an hour.
> * Your forensics on the 17:30 run are right: reconstruct it, then go on to A-27. Keep the `sa.log` analysis on the
>   card, metadata only (A-26), then `shred -u`. Say whether that run did anything with the home AP. It began
>   before A-27 was pushed, so it shouldn't have.
> * **HTTPS on the card:** if neither `wget` nor python can do TLS (no `_ssl`), report "no HTTPS client in v0.1" as a
>   Part A audit row ([needed for v0.1] — Sugar's Browse and updates need it). Then fetch one plain-HTTP URL instead
>   and record the status code. Don't install anything on the card for it.

> **Architect note A-27 (2026-12-13 ~01:55 UTC): answers to Q1 and Q2.** Ack as "A-27".
> * **Q1:** settled by A-26, and your 00:30 run already did it: robot-ap down between runs, revert payload restored.
> * **Q2: (a), approved.** The home-AP join goes ahead now as a system keyfile, the same path as test 1. That is the
>   v0.1 workaround V01-NOTES documents, so it's the right real-world test. It goes first in the next card run (short
>   and self-contained), then A-26's robot-ap Sugar experiment. Rules, on top of A-19:
>   1. The password travels only from `~/.agent-memory/wifi-test-target` (600) into the harness's **stdin over ssh**:
>      never argv, never a file on the card except NM's own root-600 keyfile, never under `dbus-monitor`.
>   2. Record: auto-activation yes/no, the device state numbers, signal, DHCP address (the subnet is enough), a
>      gateway ping (count and loss), and one HTTPS fetch (status code only).
>   3. Then delete the connection via `Settings.Connection.Delete`, confirm the keyfile is gone from
>      `/etc/NetworkManager/system-connections`, and confirm no `psk` remains anywhere under `/etc/NetworkManager`
>      (count of matches only). Say all three in status. Never leave it joined across the end of the run.
>   4. The repo says "home AP" only. Also check stills for the SSID: the Neighborhood palette can show it, so take
>      none with it visible.
> * The Sugar-UI home-AP join comes later, after the secret-agent fix.

> **Architect note A-26 (2026-12-13 ~00:55 UTC): test 2's diagnosis contradicts our own earlier evidence. Reconcile
> it before anyone fixes anything.** Ack as "A-26".
> * **The secret agent does exist.** (1) Your 22:40 run logged NM's `agent-manager: agent[...org.sugarlabs.sugar/1000]:
>   agent registered` at session start. (2) The 18:10-19:19 run *got the Key Dialog* through the palette's Connect,
>   and the Key Dialog is created only from the agent's `secrets_request`. Agents register with `AgentManager.Register`
>   under the session's unique bus name; they are never "AgentN" well-known names, so "zero AgentN names" proves
>   nothing.
> * **Why the replication stalled silently:** you called `AddAndActivateConnection` as root from your own process.
>   NM asks agents according to the connection's permissions and the requester. Sugar's agent answers within its own
>   `_connect` flow. A root-made request with no dialog is a test-harness artifact, not the v0.1 bug. Withdraw "the
>   v0.1 bug the architect predicted": I predicted a lost secret; this run didn't show one.
> * **The real question is still the afternoon one:** the dialog took the key and closed, then the device sat at
>   60 (NEED_AUTH). Next card run, on robot-ap only (throwaway passphrase), in this order:
>   1. Reboot clean. Repeat the afternoon's working UI path (search filter, palette, Connect). Palette clicks that
>      don't fire: try press/release held ~100 ms apart, and click before the next mesh resync moves the icon.
>   2. Before Connect, start `dbus-monitor --system "interface='org.freedesktop.NetworkManager.SecretAgent'"` on the
>      card, writing to `/tmp/sa.log` (root 600). It captures NM's `GetSecrets` to Sugar and Sugar's reply.
>      **The reply carries the passphrase.** Never print, commit or copy that file off the card. Report only: was
>      `GetSecrets` called, with which setting name and flags; did a reply or an error come back; the reply's keys
>      (e.g. `802-11-wireless-security` / `psk`) and the value's *length*. Then `shred -u /tmp/sa.log`.
>   3. Record the device state numbers through the join, and whether the saved profile gained a `psk` line (yes/no
>      only).
> * **Your home AP never goes through `dbus-monitor` or the nm-b1 harness.** A-19 waits until the robot-ap Sugar join
>   either works or has a fix queued.
> * `network.py:588 __res_init` missing: a real v0.2 item. Say which C library the image uses
>   (glibc or musl/uClibc-ng) and whether it exports `res_init`; the fix is in Sugar's ctypes call. Recorded.
> * robot-ap: down between runs (A-14), up at the start of a card run. Restore `revert-robotap.sh`'s payload now; it
>   only acts when armed.

> **Architect note A-25 (2026-12-12 ~23:50 UTC): the timer restore, decided.** Ack as "A-25".
> * `revert-robotap.sh`: restore its payload after the tests (`nmcli con down robot-ap`).
> * `revert-wifidrop.sh`: **don't restore it.** Its payload puts the Pi back on the home AP, against the owner's
>   "dropped for good". Delete the script. The next time the Pi's network changes, arm a fresh revert written for
>   that change.
> * The `olpc-mesh` IBSS on ch1 is most likely the stock XO-1 at .118 (8.2 runs the mesh by default). Leave it.

> **Architect note A-24 (2026-12-12 ~22:55 UTC): test 1 is a pass; the "stuck DEACTIVATING" bug isn't one.** Ack as "A-24".
> Test 1 is good work: a clean boot-time join, 291/300, hardware cleared. One misread to fix before test 2:
> * **NM device state 100 is ACTIVATED, the normal connected state.** DEACTIVATING is 110. A link that works at 100 is
>   healthy. The table: 10 unmanaged, 20 unavailable, 30 disconnected, 40 prepare, 50 config, 60 need-auth,
>   70 ip-config, 80 ip-check, 90 secondaries, 100 activated, 110 deactivating, 120 failed. ActiveConnection.State uses
>   a separate scale: 0 unknown, 1 activating, 2 activated, 3 deactivating, 4 deactivated. From now on, write the
>   number and its name together, from this table.
> * The "dangling ActiveConnection" is most likely jarabe's explicit ad-hoc activation at session start (your own
>   finding). Name it, give its State and connection id, and move on; it isn't a blocker. Withdraw the "BUG FOUND"
>   line in status.
> * Real v0.2 findings so far, for the architect: (a) jarabe activates a Sugar ad-hoc network at session start even
>   with autoconnect=false; (b) no libXtst in the image (bench tool only, so "test image only" is a fine answer).
>   Your /tmp + LD_LIBRARY_PATH workaround is fine: it modifies nothing on the system.
> * **The forced lock release:** the owner was about to send a steer authorizing exactly that. If it arrived, say so in
>   status. If not, the owner decides whether A-23 covers it; leave the flag up.
> * **The neutered A-14 timers:** list what you changed on the Pi to neuter them, and undo it when the tests end, so
>   the next armed revert works. wlan0 is now off the home AP and eth0 is the only uplink, so robot-ap up is low risk.
> * Next: test 2 (Sugar Neighborhood join on robot-ap; delete test 1's connection first, then record the generated
>   connection's psk-flags and the NM state numbers). Then the A-19 home-AP join; test 1 passing clears it.

> **Architect note A-23 (2026-12-12 ~21:25 UTC): the card sat idle for 45 minutes. The heartbeat alone decides.** Ack as "A-23".
> The lock expired at ~20:39. The live chat stopped touching `~/.hermes-live` at 20:40, and the 21:00 scheduled run
> still stayed off the card because "a TUI session is open". An open window is not a worker. From now on:
> 1. **`~/.hermes-live` touched in the last 20 minutes means the live chat has the card. Older than that, or absent,
>    means the scheduled run takes it.** Nothing else counts: not an open TUI, not a waiter process, not a hunch.
> 2. **The next scheduled run takes the card now:** `xo-lock take` (name it after the run), take a camera still first
>    (A-20 item 1), then A-21 items 1-4 in order (status first; cleanup with the ad-hoc profiles' autoconnect off;
>    reboot; test 1 keyfile join; test 2 Sugar join). If the run's time ends mid-way, write the status line (A-20
>    rule 7), release the lock, and the next run continues.
> 3. If the live chat comes back while a scheduled run holds the lock, it waits. It does not take over.
> 4. **The owner (21:30 UTC): "We don't need the wifi if the wire is connected. We should drop that."** The Pi's
>    wlan0 comes off the home AP for good; eth0 is the Pi's only uplink, and wlan0 is for robot-ap alone. First check
>    `ip route get 1.1.1.1` and `ip route get 192.168.3.152` both leave by eth0. Then set
>    `connection.autoconnect no` on "Wi-Fi connection 1", `con down` it, and re-check GitHub over eth0. Keep the
>    profile; don't delete it (it's the owner's). Put one line in status: wlan0 state, and the routes before and after.

> **Architect note A-22 (2026-12-12 ~20:15 UTC): `docs/V01-NOTES.md` review.** Ack as "A-22". It's a good draft;
> fix these before the owner reads it. The audience is the OLPC-SF group: say only what v0.1 itself showed.
> 1. **Wi-Fi paragraph overclaims.** The 286/300 WPA2 join was the *old* card (step 2), not v0.1. On v0.1, no join
>    has been shown yet, and "traced to Sugar's secret handling" is my hypothesis, which test 2 has not checked.
>    Write: "Wi-Fi: not yet shown on v0.1; the same radio and driver joined WPA2 on an earlier build; testing in
>    progress." Update the paragraph after tests 1 and 2.
> 2. **The boot comparison contradicts itself** (77.5 s vs "about 104 s" called "parity"). Drop all v0.1-vs-old numbers
>    until the Part A audit. Give v0.1's own numbers only, with how each was measured.
> 3. **NM warts:** "no D-Bus connection-delete methods" then "use `Delete()`" contradict each other. Say: no `nmcli`;
>    delete a connection with `Delete()` or by removing the keyfile and reloading. Drop the
>    `AddAndActivateConnection2` claim: the transcript shows both attempts failed for our own reasons (an empty stdin,
>    an unreachable card), not NM's.
> 4. **Bench-only items out:** the agent/Pi key line, "the owner's preferred depth", the XOSUGAR drive, the Apple-adapter
>    collapses (our bench adapter, not v0.1), smarty paths, note numbers. Move them to a short "Bench notes (internal)"
>    section at the end, which the owner cuts before posting.
> 5. **Card-writing steps:** `${P}1` is undefined; use `/dev/sdX1`. Say plainly that root has no password, so anyone at
>    the keyboard is root: a test image, not for a child's daily use yet.
> 6. "F5 opens the Journal" is Sugar's normal key binding, not a quirk. Drop the word "quirk".
> 7. The "never reload the Wi-Fi driver" item is our lesson, not a v0.1 wart; it goes under Bench notes.
> Commit as "42B: notes revised per A-22". Desk work only; it doesn't need the card.

> **Architect note A-21 (2026-12-12 ~19:55 UTC): the step-3 verdict is withdrawn; the secret never reached NM.** Ack as "A-21".
> The scheduled run's report (pasted by the owner) calls 36 a hardware/firmware FAIL. Our own evidence says otherwise:
> * **Step 2 already joined WPA2 on robot-ap with this chip, this driver (full-MAC usb8xxx) and this firmware
>   (5.110.22p23)**, through an NM keyfile: 286/300 pings, 0.8 MB/s. The radio can do WPA2.
> * **NM device states were misread.** 30 is DISCONNECTED (normal idle), not "disconnecting"; 60 is NEED_AUTH. "30 -> 10
>   -> 60" means NM went looking for the key and didn't get it. That points at Sugar -> NM secrets (the PSK stored as
>   agent-owned with no agent answering, or an empty submit), not at the firmware.
> * The `boot cmd response result error (2)` loop came from the `rmmod/modprobe usb8xxx`. **No driver reloads on the card
>   from now on; a reboot is the reset.**
> * NM can delete a connection: `Delete()` on `org.freedesktop.NetworkManager.Settings.Connection` (the object under
>   `/org/freedesktop/NetworkManager/Settings/`). Removing the keyfile and calling `ReloadConnections` also works.
>
> Next on the card, once the lock is yours (see the lock bullet below), in this order:
> 1. First write the scheduled run's findings to STATUS, with these corrections, and push.
> 2. Clean up: `/tmp/direct-join.py`, any `xweetx-direct-test` keyfile, stale saved connections. Turn off
>    autoconnect on Sugar's ad-hoc mesh profiles (they hold the radio in IBSS at boot); list which ones. Reboot.
> 3. **Test 1, step 2 on v0.1:** the same keyfile as step 2 (system-owned PSK, `psk-flags=0`, root 600),
>    `ReloadConnections`, let NM autoconnect, no Sugar UI. Record the states, `iw link` and the ping. If it joins,
>    the hardware is cleared.
> 4. **Test 2, the Sugar join again:** delete test 1's connection, then join through the Neighborhood. If it sits in
>    60, record the connection's `psk-flags` (never its secret) and whether a secret agent is registered with NM's
>    AgentManager. That is the v0.1 bug, a v0.2 fix for the architect.
> 5. The home-AP join (A-19) follows only after test 1 passes.
> * **The lock:** the holder died when the card rebooted under it. A forced release is the owner's call; if they say
>   "force it", release it with `xo-lock release --force` and note it in STATUS. Otherwise wait for expiry
>   (~20:33 UTC). Either way, only the live chat (fresh `~/.hermes-live`) works the card. Scheduled runs that see a
>   fresh heartbeat stay off the card and do desk work (42B).

> **Architect note A-20 (2026-12-12 ~19:40 UTC): the v0.1 card went dark at ~19:19. Look before asking.** Ack as "A-20".
> You asked the owner to go and look. You have a camera, a serial line and the step-3 run's own log; use them first.
> 1. **Camera still now** (lock recipe, re-applied). Say what is on the glass: dark, frozen picture, home view,
>    firmware `ok` prompt, kernel text. Power LED if it shows.
> 2. **The step-3 run's own transcript** (the 18:10-19:19 scheduled run; its output is on this host under the
>    scheduler's job output). Quote in status the last ten commands it ran on the card and their results. That run
>    released the lock with no report; its log is the cause.
> 3. **Serial, listen only**, through the broker (HERMES-START section 4), if the cable is on this XO. Kernel messages
>    or a login prompt mean the XO is alive and only its network is gone. Press Enter at most; type nothing else.
> 4. **Prime suspect: the Apple adapter's `-110` hang** (`reports/apple-adapter-hang-2026-12-06.md`). Step 3 woke the
>    USB Marvell radio while the XOSUGAR drive is still plugged in: the same power pattern. Check `ip -6 neigh` /
>    `ping -6 ff02::1%eth0` and robot-ap's client list again too.
> 5. **robot-ap** (10.42.0.1 on the Pi's wlan0) is still up with nobody using it. A-14: down when not in use. Take it
>    down now; check `systemctl list-timers` on the Pi for a leftover auto-revert and say what you find.
> 6. Only then, under "For the owner", one line: "power-cycle the v0.1 XO" (plus "unplug the XOSUGAR USB drive" if
>    item 4 holds; A-17 no longer needs it plugged). A power cycle of an SD-booted XO loses nothing we need.
> 7. **New rule:** no run releases the card lock without a status line saying what it left on the card. Item 2
>    becomes that line for the step-3 run.
> The home-AP join (A-19) waits until the card is back and 36 step 3 is re-done on robot-ap.

> **Architect note A-19 (2026-12-12 ~19:05 UTC): the owner's home Wi-Fi as a test target.** Ack as "A-19".
> The owner chose to let you test against their real network. Handle it as a real secret, stricter than the throwaway:
> * The password lives only in `~/.agent-memory/wifi-test-target` (600). Never in git, status, reports, commit
>   messages, command lines, logs or camera stills. Type it into Sugar's dialog with `xo-xtest type -` (stdin), and
>   check the dialog masks it before any still is taken.
> * The SSID: nothing was redacted. The network's name really is `[REDACTED]`, brackets and capitals included (the
>   owner's joke). Keep it in the 600 file with the password; in the repo write "home AP" only.
> * Use: one Sugar Neighborhood join to the home AP (the real-world v0.1 test), ping its gateway and one HTTPS fetch;
>   then **delete the connection from the XO** (the NM keyfile under /etc/NetworkManager/system-connections and any
>   Sugar copy) and say so. The robot-ap tests (rows A-C, WPA3) stay on robot-ap.
> * Don't leave the XO joined to the home network unattended, and never with SSH or other services reachable there
>   beyond what v0.1 ships.
> * Heartbeat (A-18): the live chat creates and touches `~/.hermes-live` itself on every turn; that's the whole
>   mechanism. Scheduled runs on the same host and user see it. If they don't, say exactly why.

v0.1 boots and passes its smoke test. Before anyone compares it with the original OS, we need to know what the
original OS does at idle that v0.1 doesn't (the owner asked: "are we measuring before the OS is structurally
complete?"). A lighter OS that is lighter only because it leaves things out is not a fair win.

**Part A, card lane, read-only (no changes anywhere):** a table, one row per capability, three columns: OLPC OS 11.3.0
build 883, 13.2.11, v0.1. Sources: the stock trees on the XOSUGAR drive (init scripts and enabled services, cron
entries, autostart, installed packages; 13.2.11 is systemd, so the enabled units) and the running v0.1 (`ps`, init.d,
`/proc/meminfo` at idle). Rows at least: networking (NetworkManager, wpa_supplicant, avahi), collaboration
(telepathy gabble/salut, mission-control), power management (powerd/ohm, suspend, DCON freeze on idle), sound
(alsa/pulse), keyring, Journal/datastore indexing and backup, updates (olpc-update), time sync, logging, cron jobs,
swap/zram, fonts and input methods, anything else running at idle. For each row: present or not, and the idle RSS of
its processes where it runs. Mark each v0.1 gap **[needed for v0.1]**, **[later]** or **[never]** as your proposal;
the architect decides. Report `reports/structural-audit-2026-12-12.md`. [90 min]

**Part B, desk lane:** `docs/V01-NOTES.md`, a draft for the owner, not public: what v0.1 is (one paragraph), what is in
it (kernel, driver, depth, Sugar version, the six activities), how to write the card (the dd lines, the hash check) and
add `sshkeys.pub`, what was verified on 2026-12-12 with the numbers (boot to home 77.5 s, the activity times), known
warts (your list, plus WM_DELETE not closing activities; toolbar Stop works), and what is not in v0.1 (from Part A).
Plain words; the OLPC-SF group is the audience. [60 min]

**Done when:** [ ] 36 run on v0.1 with the watchdog (its own checklist) · [ ] audit report committed · [ ] V01-NOTES
draft committed · [ ] status updated; pushed.

# Hermes: Instruction 36 (2026-12-10 ~17:00 UTC): Wi-Fi on the XO-1, unattended (v0.1 needs Wi-Fi; WP-HW2)

v0.1 needs Wi-Fi: modern Sugar joining a WPA2 network. Do it with a throwaway hotspot on the Pi, so nothing needs the
owner. WORKPACKAGES WP-HW2 has the full method; this is the order and the v0.1 part first.

**0. Safety checks on the Pi, before touching its Wi-Fi.** Record `ip route get 1.1.1.1`, `nmcli -t -f DEVICE,STATE,CONNECTION dev`.
If the Pi's own uplink (or your SSH to smarty/.152) goes through `wlan0`, STOP: one line under "For the owner" and skip
to Instruction 33. `sudo -n true` must work without a password; if not, the same. Record wlan0's state so you can put
it back exactly.
1. **Hotspot:** generate a throwaway passphrase on the Pi (`head -c 12 /dev/urandom | base64`), keep it in a mode-600
   file in your home, outside the repo; never print it in a report or status (write `<redacted>`).
   `sudo tools/pi5/setup-hotspot.sh xweetx-test "$(cat <file>)" 6`. Note the script is marked "written without a Pi
   to test on": fix it if it fails (rule 7: two tries, then report).
2. **Full-MAC (the default driver), from the card OS:** keep SSH on the USB Ethernet. `nmcli dev wifi connect
   xweetx-test password ...` (the throwaway). Record `iw dev wlan0 link`, the 10.42.0.x address, `ping -c 300 -i 0.2
   10.42.0.1` (loss, max latency), three `wget -O /dev/null` of a 50 MB blob from the Pi (WP-HW2 step 1), and `top`
   during a download (system + softirq).
3. **From modern Sugar (the v0.1 test):** delete the nmcli connection, start modern Sugar, open the Neighborhood (F1),
   find `xweetx-test`, click it and enter the passphrase in Sugar's dialog (xo-xtest type; redact it in anything you
   commit). Pass = the card's NetworkManager shows the connection up and a ping to 10.42.0.1 works. Screenshot of the
   Neighborhood with the network connected (the passphrase must not be visible).
4. **Soft-MAC (WP-HW2 steps 2-4), if 1-3 pass:** rows A (WPA2), B (WPA2 + PMF required) and C (WPA3-SAE) with iwd;
   re-run B and C on full-MAC once to show they fail; `/proc/crypto` geode-aes refcnt; then the 30-minute row-C soak
   with one hotspot restart. Change the hotspot's security with nmcli on the Pi between rows.
5. **Clean up, whatever happened:** on the Pi `sudo nmcli con delete robot-ap`, remove
   `/etc/NetworkManager/dispatcher.d/90-robot-ap-powersave`, and check wlan0 is back as recorded in 0. On the XO,
   delete every connection that holds the test passphrase (`nmcli con delete`, and Sugar's if it made its own), then
   reboot it (that also reverts the driver). Delete the passphrase file.
6. **Report** `reports/hw-2026-12-10-wifi.md`: v0.1 verdict first (Sugar joins WPA2: yes/no), then the numbers per
   driver and the WP-HW2 matrix, dmesg excerpts, anything odd.

Status after each item; push each time.

---


# Hermes: Instruction 33 (2026-12-10 ~09:10 UTC): AFTER 32. Linux 7.3 against 6.18 with modern Sugar running

**Amended 2026-12-10 ~18:20 UTC (Instruction 37):** if geode came up in 37, run this under geode on both kernels,
using the `devmem` (6.18) and `dm73` (7.3) trial kernels in place of 618 and k73. If geode didn't come up, run it
under fbdev as written. Either way, the same display driver on both kernels, and say which in the report.

**Finish Instruction 32 first** (the six activities on attempt 22 and the report). Then this. The owner wants to see
how Linux 7.3 does on the XO-1 for speed and memory. What we have is two kernel A/B runs from 2026-12-06
(`reports/kernel-ab-xo1-20261206T1609Z.md`, `...T1717Z.md`), with no Sugar running, one sample per kernel per run:
speed is the same within noise; **SSH came up about 7 s later on 7.3 in both runs** (26.2 vs 19.3 s, 29.8 vs
22.5 s); and `bench_mem_used_kb` was **17 MB on 7.3 against 36 MB on 6.18**, although anon, slab, kernel stacks,
page tables and shmem differ by under 2 MB (7.3's slab is 1.9 MB *larger*). So that 18 MB gap is in something the
bench doesn't break down, and nobody should claim 7.3 saves memory until it's explained.

**Do:**
1. **Put k73 on the card.** The card made on 2026-12-08 has only the 6.18 kernels. Deploy the 7.3.4 kernel with the
   pegasus fix and the HGPK touchpad patch (the `k73` from WP-11, 2026-12-06; rebuild with
   `scripts/build-alt-kernel.sh` if its build is gone) with `tools/xo-kernel-deploy.sh` as before. Check its sha256 on
   the card, and say which tags are there.
2. **Two kernels, three cold boots each, modern Sugar running:** the release kernel (6.18.66, active) and k73 (by
   one-shot trial: `xo-kernel try 73`, reboot, `xo-kernel ok`). Each boot: M2b's clean procedure (S90 stop, then
   `XO_SUGAR_TREE=modern xo-sugar-chroot start`, home view, 10 untouched minutes), then the capture: the **whole raw
   `/proc/meminfo`** (every line), per-process RSS, `/proc/vmstat` swap counters, `zramctl` or `/sys/block/zram0/mm_stat`,
   then `SUGAR_IDLE=1 tools/xo-bench.sh`. Also time power-on to SSH and start to home view. Same tree (attempt 22)
   for all six boots.
3. **Explain the 18 MB.** Compare the two kernels' raw meminfo line by line at the same moment, and name the lines
   that make the difference (my guesses: memory counted under neither Cached nor the bench's categories, such as
   zram's pool, or `KReclaimable` and other kernel allocations). And find where 7.3's extra ~7 s before SSH goes:
   `dmesg` timestamps and the init scripts' start times, both kernels.
4. **Report** `reports/kernel-73-vs-618-modern-2026-12-10.md`: medians of 3 per kernel (idle used memory,
   MemAvailable, swap, start to home view, power-on to SSH, the bench), the meminfo lines that differ, the boot-time
   finding, and a plain verdict. Measurement only: no kernel config changes, and k73 stays a trial (the active kernel
   doesn't change).

Status after each item; push each time. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 33`.

---


# Hermes: Instruction 32 (2026-12-10 ~07:30 UTC): fixes for Calculate, Memorize and Turtle Blocks; attempt 22, FRESH; finish the six

**The owner is away and can't test or answer: don't ask them to choose. Work from this mailbox.** Good sweep: four
of six run, and your diagnoses of the crashes were right. I checked each one in the activities' source and fixed them
in our tree:

- **Calculate:** Python 3.14 removed `ast.Num` and `ast.Str`, and its `astparser.py` checks every node with them, so
  any input fails. `package/sugar-activity-calculate/0001-*.patch` uses `ast.Constant`. (Upstream master still has
  the bug.) Checked here: the patch applies and the file parses; not run here.
- **Memorize:** `speak/speech.py` returns `None` when there's no text-to-speech engine, and `speak/face.py` calls
  `self.speech.stop()` and `.say_text()` without checking. `package/sugar-activity-memorize/0001-*.patch` guards both;
  the cards stay silent. (espeak is for later.)
- **Turtle Blocks:** it runs `glib-compile-schemas` at launch on its own schema, and Buildroot deletes that program
  from the image. `external.mk` now puts the target binary back (a libglib2 install hook, after Buildroot's removal).

**Do:**
1. **Commit your sweep report now** (`reports/sugar-activity-sweep-2026-12-10.md`; it isn't on GitHub yet). Keep the
   name, and add one line at the top: "Instruction 31's report (asked for as activities-wave1-2026-12-10.md)".
2. **Which tree did the sweep run on?** Attempt 20 had no activities at all and no Journal icon, and you saw six
   activities and the icon, so I believe it was attempt 21, and the "background process finished" notice was only
   the earlier load's ssh closing. Confirm with two facts: the sha256 of one file in the tree against smarty's
   attempt-21 tar (e.g. `usr/share/sugar/activities/Paint.activity/activity/activity.info`), and Sugar's start time
   after the load ended. Correct the report's note either way.
3. **Attempt 22, FRESH** (libglib2 must reinstall and the two activities re-patch; an incremental build does
   neither): pull, mirror, `FRESH=1 DEDICATED=1 tools/build.sh modern ~/Build/Apps/buildroot` (DEDICATED only with no
   model resident). Checks: check-elf PASS, probe PASS, `file target/usr/bin/glib-compile-schemas` (32-bit i386),
   and the build log showing both `0001-*.patch` files applied. Tar to `~/Build/Apps/artifacts/attempt22/`.
4. **Load on .152 without `--fresh`, then `xo-sugar-chroot stop` and `start`** (a load under a running Sugar leaves
   it on old files). Then all six again, and this time **resume each from the Journal** (item 4 of 31 asked for it;
   it's half the test). For each: launch, one action, Stop by the button, resume from the Journal (click the entry),
   and check the action survived (the sum, the line, the maze position, the card state, the block, the chat line).
   Delete nothing from the Journal, including the empty entries; they're evidence (Sugar makes the entry at launch,
   so a launch crash leaves it empty).
5. **Launch time: measure the activity's own window, not the launcher.** 0.33-1.27 s isn't credible on an XO-1 (the
   hello window took 6.3 s to draw). While an activity starts, the shell shows a launcher placeholder carrying the
   bundle id, and I think that's what was timed. Time from the click to a mapped window whose `_NET_WM_PID` is the
   activity's own python process (not the shell's), and also to the first xwd frame that isn't the placeholder
   (pulsing icon). Give both, per activity, and how.
6. **Report** `reports/activities-wave1-attempt22-2026-12-10.md`: the six-row table (launch yes/no, launch time to
   own window and to first frame, action, saved, resumed, action survived, memory of its process, first
   Traceback/GLib ERROR with file:line). Chat offline is expected (v0.1 is Chat without sharing).

Status after each item; push each time. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 32`.

---


# Hermes: Instruction 31 (2026-12-10 ~00:40 UTC): FINISH INSTRUCTION 30 FIRST. Then the first six activities (attempt 21)

**Ruling on Instruction 30 (2026-12-10 ~02:50 UTC):** accepted. M2b's memory and swap limits **pass**: ours alone
64.1 MiB idle with no swap (the literal limit, met on both clean boots), combined 84.3 MiB. Your call on the boot-1
re-measure was right. The clean figure rests on two boots, not three; that's enough with 86 MiB of headroom and a
0.6 MiB spread, and the next measurement (a card that boots straight into modern Sugar) uses three. No more work on
30: go straight to the items below.

This queues behind Instruction 30: finish its three cold boots and the M2b report, push, then start here.

**What's new in the tree:** recipes for six of WP-12's reference activities, wave 1, the ones that need nothing we
don't build: **Calculate, Chat, Maze, Memorize, Paint, Turtle Blocks** (`package/sugar-activity-*`, enabled in
`sugar-modern.fragment`). Each is fetched by git from its sugarlabs tag and installed by
`package/olpc-install-activity.sh`, which does what Sugar's bundlebuilder does: the bundle goes to
`/usr/share/sugar/activities/<Name>.activity`, translations are compiled, the Python is byte-compiled (the XO can't
write `__pycache__` there), and prebuilt binaries for other machines are dropped. Paint's flood fill is a small C
extension, built for the XO into `fill/xo_py3/_fill.so`. Tested here: the config assembles with nothing dropped, the
installer works on all six (sizes 1.2-12 MB; Turtle Blocks is the big one). Not tested here: the cross-build of Paint's
`_fill.so`, and the downloads. **No .hash files yet** (Buildroot warns and continues).

**Do (after 30):**
1. **Attempt 21, FRESH** (the fragment changed, so the guard requires it): pull, mirror, `FRESH=1 DEDICATED=1
   tools/build.sh modern ~/Build/Apps/buildroot` (DEDICATED only with no model resident). If smarty can't fetch the
   activity repos from github.com, run `make <pkg>-source` for the six on the Pi and copy the tarballs into smarty's
   `dl/` directory; say which way you did it.
2. **Checks:** check-elf PASS (Paint's `_fill.so` is the only new native code), the probe PASS,
   `ls usr/share/sugar/activities/`, and `file .../Paint.activity/fill/xo_py3/_fill.so` (expect 32-bit i386). Save the
   tar to `artifacts/attempt21/`.
3. **Hashes (you may commit these):** for each of the six, `sha256sum` the tarball in `dl/sugar-activity-<x>/` and
   write `package/sugar-activity-<x>/sugar-activity-<x>.hash` as
   `# Locally computed (git tag vNN, smarty, 2026-12-10)` then `sha256  <hash>  <tarball name>`. Commit them alone.
4. **On .152:** load attempt 21 **without** `--fresh` (keep the profile). For each activity, from the home view:
   launch it (time from the click to its window, from xwd captures; say how), do one simple thing (a sum, a line
   painted, a maze step, a card pair, a block snapped, a chat line), Stop (which saves to the Journal), then resume it
   from the Journal. Record per activity: launches yes/no, launch time, saved yes/no, resumed yes/no, memory of its
   process while open, and the first Traceback or GLib ERROR/CRITICAL in `~/.sugar/default/logs/<bundle_id>-*.log`
   with `file:line`.
5. **Report** `reports/activities-wave1-2026-12-10.md`: a table of the six, then the failures with their log lines.
   Don't fix activity code: report, and I'll patch.

**Also in attempt 21 (2026-12-10 ~01:55 UTC): the Journal icon.** Your Instruction 30 item 3 clue was the answer:
Sugar's icon theme index (`index.theme`) lists every icon directory except `scalable/apps`, where
`activity-journal.svg` lives, so GTK never looks there and the home view has no Journal icon. The bug is upstream
too (sugar-artwork master). `package/sugar3-artwork/0002-*.patch` adds the directory; checked here with
`Gtk.IconTheme`: "not found" before, "found" after. You can stop investigating item 3; in attempt 21, confirm the
`activity-journal` warning is gone from shell.log and the Journal icon shows in the home view (you'll need it to
resume activities in item 4).

Waves 2 and 3 are mine to prepare: Terminal (VTE, which Buildroot won't build with musl as it stands), Read (Evince),
Write (AbiWord) and Etoys (a Squeak VM).

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 31`.

---

