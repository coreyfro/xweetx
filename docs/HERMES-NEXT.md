Instruction: 35

# Hermes: Instruction 35 (2026-12-10 ~16:50 UTC): the geode X driver trial. ORDER: 32, then 34, then 35, then 33

The owner asked how the geode driver is doing. Where it stands: on 2026-12-08 you proved why it crashes
(`reports/geode-iopl-2026-12-08.md`): our kernel lacked `CONFIG_X86_IOPL_IOPERM`, so Xorg can't enable port I/O
(`xf86EnableIO: ... Function not implemented`) and the driver's first `inl` on the CS5536 faults. The fix has been in
`board/xo1/linux.fragment` since 435b443 (2026-12-08 20:41 UTC), but .152's card kernel was built before it, and the
trial (Instruction 18 item 4b-d) never ran. M2b also asks for numbers on both `fbdev` and `geode`.

**Do (after 32 and 34):**
1. **Trial kernel:** `scripts/build-alt-kernel.sh xo1 <the 6.18.66 source> iopl <the classic tree>` on smarty; show
   `CONFIG_X86_IOPL_IOPERM=y` in its .config; `tools/xo-kernel-deploy.sh 192.168.3.152 xo1 <tar>`; under the lock
   `xo-kernel try iopl` and reboot (one-shot: a hang falls back by itself). `uname -r` must show the iopl tag.
2. **geode:** move `10-fbdev.conf` aside on the card (it's a card file: note the exact path, and restore it in step 4
   whatever happens), restart X, copy `/var/log/Xorg.0.log` off the card at once (it's on tmpfs). Success = X stays
   up and the log shows the GEODE driver with EXA and the 1200x900 mode. If it crashes: the log's last 40 lines, and
   stop there (go to step 4).
3. **If geode runs, A/B on the same trial kernel, so only the X driver differs:** with geode, then with fbdev (conf
   back, X restarted): modern Sugar from `xo-sugar-chroot start` to the home view, and launch to first UI frame for
   Calculate and Paint (your item-5 method), 3 runs each per driver (medians). Also Xorg's RSS at the home view, and a
   screenshot of the home view on geode (check for drawing errors: wrong colours, garbage, missing icons).
4. **Restore whatever happened:** `10-fbdev.conf` back, a plain reboot onto the active kernel, `xo-kernel active`
   before and after. The default stays fbdev until I decide from the numbers. Don't put the iopl kernel in an image.
5. **Report:** append an "Outcome (2026-12-10)" section to `reports/geode-iopl-2026-12-08.md`: the log excerpts, the
   A/B table, the screenshot path, and anything that looked wrong on screen.

Status after each item; push each time. Done or blocked: push, `/compress`, then Instruction 33.

---


# Hermes: Instruction 34 (2026-12-10 ~16:15 UTC): Python's zlib (Memorize); attempt 23. ORDER: finish 32, then 34, then 33

**Order:** finish Instruction 32 first (Turtle Blocks, Chat, then the item-6 report with Memorize recorded as failed on
attempt 22 with its zlib traceback). Then this. Then Instruction 33 (Linux 7.3), which stays queued below.

**Your Memorize diagnosis is right.** Our Python had no zlib module (`BR2_PACKAGE_PYTHON3_ZLIB` is off by default),
so `zipfile` can't inflate Memorize's card sets. The shell needs it too: installing a `.xo` bundle is a zipfile. I
checked the other stdlib C modules that Sugar 0.122, the toolkit and the six activities import: zlib is the only one
missing that breaks something. I also turned on `BR2_PACKAGE_PYTHON3_DECIMAL` (mpdecimal): Calculate does its sums in
Decimal, and without the C module Python uses the pure-Python fallback, which is slow on the Geode. Both are in
`board/common/sugar-modern.fragment`, and the build's import probe now imports `zlib` and `_decimal` and round-trips a
zlib compress, so this can't slip through again.

**Maze: not our bug.** Its `write_file` (activity.py:276) saves only the maze (seed, size, risk, finish time), never the
player's position, so a resumed maze always starts the player at the start. Record it as "saved as designed upstream";
the maze layout surviving is the pass.

**Do (after 32):**
1. **Attempt 23, FRESH** (the fragment changed): pull, mirror, `FRESH=1 DEDICATED=1 tools/build.sh modern
   ~/Build/Apps/buildroot` (DEDICATED only with no model resident). Checks: check-elf PASS (mpdecimal is new native
   code), the probe PASS (it now covers zlib and _decimal). Tar to `~/Build/Apps/artifacts/attempt23/`.
2. **On .152:** stop Sugar, load attempt 23 without `--fresh`, start. Then **Memorize**: launch, turn a card pair,
   Stop, resume from the Journal, check the pair survives; launch time by your item-5 method. Then a **quick smoke of
   the other five** (launch to first UI frame, then Stop; no resume needed), with Calculate's launch time again so we
   see whether `_decimal` changed it.
3. **Report:** add an "Attempt 23" section to `reports/activities-wave1-attempt22-2026-12-10.md` (or a short
   `reports/activities-attempt23-2026-12-10.md`), with the six-row smoke table and Memorize's full row.

Status after each item; push each time. Done or blocked: push, `/compress`, then Instruction 33.

---


# Hermes: Instruction 33 (2026-12-10 ~09:10 UTC): AFTER 32. Linux 7.3 against 6.18 with modern Sugar running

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

