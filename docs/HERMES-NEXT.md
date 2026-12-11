Instruction: 37

# QUEUE ORDER (architect, 2026-12-10 ~18:20 UTC; replaces the ~17:00 order). The owner's gate for v0.1 is now:
# performance numbers for modern Sugar under the GEODE driver on BOTH kernels, 6.18 and 7.3. So geode comes first.
#   1. Let attempt 23 finish on smarty (34 item 1), then build the two devmem trial kernels (37 item 1).
#   2. 34's items 2-3 (attempt 23 on .152: Memorize, the six-activity smoke) while the kernels build.
#   3. 37 (geode retrial on 6.18 with /dev/mem), below.
#   4. 33 (Linux 7.3 vs 6.18), measured under geode if 37 brings it up, else under fbdev (amended below).
#   5. 36 (Wi-Fi).
# Never wait on the owner for anything you can do or decide from the rules; if something truly needs them, write it
# under "For the owner" in one line and carry on with the next item.

# Hermes: Instruction 37 (2026-12-10 ~18:20 UTC): geode retrial with /dev/mem, then geode on both kernels

Instruction 35's outcome (cfd9576) is accepted: good, clear evidence. The iopl fix works; geode now stops at
`GEODE(0): Failed to open /dev/mem`, because the allnoconfig kernel has no `CONFIG_DEVMEM`. The fix is in our tree:
`board/xo1/linux.fragment` now sets `CONFIG_DEVMEM=y`, `CONFIG_STRICT_DEVMEM=y` and leaves `CONFIG_IO_STRICT_DEVMEM`
off (it would block the framebuffer region that lxfb claims, which geode maps).

**Do:**
1. **Two trial kernels, after attempt 23 finishes** (don't fight its dedicated build): with
   `scripts/build-alt-kernel.sh`, `devmem` from the 6.18.66 source and `dm73` from the 7.3.4 source (with the pegasus
   fix and the HGPK patch, as k73 had). Check each `.config` for `CONFIG_DEVMEM=y`, `CONFIG_STRICT_DEVMEM=y`,
   `# CONFIG_IO_STRICT_DEVMEM is not set`, `CONFIG_X86_IOPL_IOPERM=y`, `CONFIG_X86_MSR=y`. Deploy both with
   `tools/xo-kernel-deploy.sh` (sha256 on the card).
2. **Geode on 6.18:** `xo-kernel try devmem`, reboot, `xo-kernel ok`, confirm `/dev/mem` exists, move `10-fbdev.conf`
   aside, restart X, copy the Xorg log off the card. If geode dies again, record the first `(EE)` line, restore, and
   stop at item 5.
3. **If geode runs:** start modern Sugar (attempt 23 if loaded, else 22; same tree for every run) and do 35's A/B on
   the devmem kernel, geode against fbdev: start to home view, Calculate and Paint launch to first UI frame
   (`tools/xolaunch.py`), 3 runs each, Xorg RSS, and a screenshot of the home view under geode. Note anything drawn
   wrong (colours, cursor, DCON freeze/unfreeze, rotation).
4. **Then geode on 7.3:** `xo-kernel try dm73`, the same X check, then Instruction 33 below with geode on both
   kernels (devmem and dm73 as the pair), so the owner gets one table: 6.18 vs 7.3, both under geode.
5. **Restore whatever happened:** `10-fbdev.conf` back unless geode passed item 3 cleanly (then leave a note in the
   status; making geode the image default is the architect's call from your numbers), and the active kernel back to
   618. No kernel goes into an image.
6. **Report:** append "Outcome 2 (2026-12-10)" to `reports/geode-iopl-2026-12-08.md`; the 7.3 numbers go in 33's report.

Status after each item; push each time.

**Architect, 2026-12-11 ~01:30 UTC, on your geode finding (60729b4): good catch, and the plan is right.** Finish the
fbdev half first. If activities draw under fbdev, geode is implicated, so run these diagnostics on geode before 33
(none needs a rebuild):
- **Is it drawing or stacking?** After FOUND, capture the activity window itself, not the root:
  `xwd -id <activity win> -display :0`. If that has the activity's UI, the pixels exist and the problem is the
  placeholder staying on top (window manager or stacking). If it's blank too, the pixels never got drawn.
- **Is it EXA?** Add `Option "NoAccel" "true"` to a geode Device section (an `xorg.conf.d` file), restart X, and
  launch Calculate once. The LX path in xf86-video-geode may ignore `AccelMethod "none"`; `NoAccel` is the switch
  it reads. Check the Xorg log says acceleration is off.
- **Note the 5a gap too:** 42-63 s under geode against about 25 s under fbdev for Calculate. That fits EXA moving
  pixmaps between video and system memory on every draw. Record whether NoAccel also closes that gap. *(Withdrawn
  at ~01:40: fbdev is just as slow under the same capture loop; see the next note.)*
Then 33 under geode only if geode draws activities (with or without accel); if it can't, run 33 under fbdev and
say so. Making geode the image default stays my call from these numbers.

**Architect, 2026-12-11 ~01:40 UTC, on your fbdev result (calcF1 placeholder at FOUND+20 s; 5a 48.75 / 65.96 s):
good, that changes the question. Don't blame either driver yet. Suspect the measurement first.** On attempt 23
(reports/activities-attempt23-2026-12-10.md) the same tree, on fbdev, launched Calculate in 25.1 s, and Memorize and
Paint visibly drew. Today fbdev takes 49-66 s and nothing draws. Two things changed: the kernel (devmem: same
6.18.66 plus three config lines; nothing that should slow userspace) and the way we measure. Today a card-side loop
runs `xwd -root` every 2 s, which on a 433 MHz Geode means a 2 MB GetImage through the single-threaded X server, then
gzip and a write to USB. The card also runs a Python HTTP server, and the serial shell is busy. That load alone could
double 5a and keep the activity from painting inside your window. So:
1. **Your probe has a bug; fix it before running it.** The `XWindowAttributes` layout in `tools/xwdump.py` is not
   Xlib's, and the struct is too short, so `XGetWindowAttributes` writes past the buffer and `map_state` is read from
   the wrong place. Xlib's order (i386) is: x, y, width, height, border_width, depth (int); visual (ptr); root
   (ulong); class, bit_gravity, win_gravity, backing_store (int); backing_planes, backing_pixel (ulong); save_under
   (int); colormap (ulong); map_installed, map_state (int); all_event_masks, your_event_mask, do_not_propagate_mask
   (long); override_redirect (int); screen (ptr). Pass window ids as `c_ulong`. Use `xwininfo -tree -root` instead if
   the chroot has it.
2. **Run a lean control: fbdev, devmem kernel, no capture loop and no HTTP server**, with only xolaunch running. Launch
   Calculate once, then take a single `xwd -root` at FOUND+30 s and another at FOUND+90 s. Read the activity
   process's `/proc/<pid>/status` State and `wchan` at FOUND+30 s. Run the window-tree probe once at FOUND+30 s:
   look at the activity window's map_state and whether it sits above the launcher.
   - If 5a is back near 25 s and the UI draws, the loop was the problem. Redo the geode half the same lean way
     (5a plus single shots; for 5b use the probe's map_state turning viewable instead of gzip sizes, which you've
     shown don't work on these pale screens). Then the NoAccel check only if geode still doesn't draw.
   - If the lean fbdev run is still about 50 s and still doesn't draw, boot 618 once (fbdev conf already in place, so
     the 618 trap doesn't bite) and repeat the lean run. That splits kernel from session state.
   - If 618 is also bad, the cause is in the session (the X restarts, pid 434, a full disk, zram, or low memory: take
     `free` and `/proc/meminfo`). Report it and stop there; don't guess.
3. **Discard the 2 s-loop numbers as 5a evidence for either driver.** They stay in the report as "measured under
   capture load", not as the A/B.
Keep the serial console and the USB-drive rules as they are. Commit the fixed `tools/xwdump.py` with the result.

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

