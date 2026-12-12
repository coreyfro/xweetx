Instruction: 39

# QUEUE ORDER (architect, 2026-12-11 ~18:00 UTC). The v0.1 gate numbers are in (38); the owner is ill today.
#   1. 38: finish (the fbdev pair, restore, report).
#   2. 39 (below): get the stock comparisons (M2a, M2b) ready to fire, with no owner step until the very end.
#   3. 36 (Wi-Fi). Re-check its step 0: the Pi's uplink is wlan0 now.
# Never wait on the owner for anything you can do or decide from the rules; if something truly needs them, write it
# under "For the owner" in one line and carry on with the next item.
# Work every instruction by HERMES-START section 5, "HOW TO WORK AN INSTRUCTION": the "Done when" list becomes your
# checklist; the next action is the first unticked item; never ask permission to proceed.

# Hermes: Instruction 39 (2026-12-11 ~18:00 UTC): stock comparisons ready to fire; rehearse on the stock images in a chroot

> **Architect note A-1 (2026-12-12 ~00:30 UTC): stop hunting icons by eye; launch with `sugar-launch`.**
> Acknowledge in your status as "A-1 done/doing". From now on every architect note has a number; ack each one.
> * All three systems ship `sugar-launch <bundle_id>` (883 confirmed in your report §3; 13.2.11 and ours: check
>   `ls -l <tree>/usr/bin/sugar-launch`). It asks the running shell over D-Bus (org.laptop.Shell) for the bundle and
>   starts the activity, so the shell still sees the launch. Run it as the session user, with the session's
>   `DISPLAY` and `DBUS_SESSION_BUS_ADDRESS` (read them from the running shell's /proc/<pid>/environ).
> * **M2 method (decision):** 5a/5b = from the `sugar-launch` command to the window with `_SUGAR_BUNDLE_ID` / viewable,
>   on every system, ours included. Re-measure ours the same way (3 boots, 618 + the driver 38 used) so the numbers
>   compare like for like; keep the click numbers from 38 as a second column. Icon positions then only matter for
>   one optional click check, found from an xwd frame at run time.
> * Bounded vision use: at most two vision calls per question; if they don't settle it, use a program (xwininfo,
>   xprop, D-Bus, the bundle's files) or mark `- [?]`.
> * The keyring dialog: Cancel is right. Never type or set a password in it (RULES THAT BITE). Note whether it
>   appears on 883 and 13.2.11, and whether it is because the chroot has no PAM login (gnome-keyring is normally
>   unlocked at login). Don't count its time against stock.

> **Architect note (2026-12-11 ~21:50 UTC), on item 3b:** good work. Two things for items 4-5:
> * **Icon positions from the chroot are not the stock boot's.** The real NAND systems have their own profile,
>   favourites and activity set, so the ring can differ. `m2_stock_run.sh` must find the icons on the real boot
>   (one xwd frame first, then the positions written into the run's log) or take them as arguments; never
>   hard-code the chroot's. Same for the stock Stop flow: the Journal name-entry step must be handled in the script.
> * **Keyring prompts:** say in the report whether they come from the chroot (no session keyring daemon) or would
>   appear on a real stock boot too. Don't count them against stock either way.

> **Architect note (2026-12-11 ~19:30 UTC): the "DCON anomaly" is not a hardware fault; withdraw the power-cycle request.**
> * **1200x900 is the XO-1 panel's native mode,** not a bogus EDID. Your own verified Stop buttons (1120,30 and
>   1155,30) only exist on a 1200-wide screen, and our memory sums for 38 used 1200x900x4. Check the "1024x768 this
>   morning" claim against this morning's Xorg logs before repeating it; I expect it is wrong.
> * **"Click to change color" + Back/Done is Sugar's first-run intro** (name and colour), shown when the Sugar profile
>   is missing or unreadable (`~/.sugar/default/config` or the nick/colour gsettings), not a display fallback. Find out
>   what the ~16:45 fbdev/S40xorg window did to the session user's HOME or profile (a different user, HOME unset, a
>   tmpfs HOME, a deleted or root-owned profile). Fix it on the card, a file on the card is fine; nothing on internal storage.
> * **"Cannot unfreeze the DCON"** is expected: upstream removed the OLPC DCON driver in 6.13, so Sugar's DCON call fails
>   on every boot of ours. Note it in the report as harmless, and say whether it also appears in this morning's logs.
> * Write the root cause up in your status file (replace the "For the owner" power-cycle request) and fold the check
>   into 39's single-stack procedure: before any on-screen run, the home view must show the frame, not the intro.
> * Item 2: root-extract on the Pi with sudo into your own scratch directory is fine (it is the Pi's agent account).
>   Don't change anything else on the Pi system-wide.

The owner wants the comparison with the original OLPC OS ready to run the moment they can do the physical step, and
suggested rehearsing our tools against the stock images in a chroot first. Two comparisons (docs/BASELINE.md):
**M2a** = our build vs .152's own stock OS (OLPC OS 11.3.0 build 883, Sugar 0.94.1, on its internal NAND; runs when
the owner pulls the card) and **M2b** = our modern Sugar vs **OLPC OS 13.2.11** (Sugar 0.112, GTK3), the last
release for the XO-1, on the stock control xo1-132 (192.168.3.65 per the owner; confirm read-only once reachable).
Same measurements as 38: power-on to home view, 10 idle minutes, meminfo/RSS/swap, Calculate and Paint 5a/5b
(poll 1.0), the bench where it runs.

**Hard rule for every stock XO: nothing is written to its internal storage.** Run tools by piping them over SSH
(`ssh xo python - < tool.py`), bring results back on stdout (screenshots too: `xwd ... | ssh` the other way), and
use `/tmp` only if `mount` shows it is tmpfs. No package installs, no config edits.

**Do:**
1. **Get the images.** Find the official XO-1 images of 11.3.0 build 883 and 13.2.11 on download.laptop.org, fetch
   them to the Pi (or smarty), and verify them against the server's checksum files. Record the URLs and sums.
2. **Unpack the root filesystems** in user space (the XO-1's NAND images are JFFS2; a userspace extractor such as
   `jefferson` in a venv is fine; no sudo on smarty). Tar each tree to .152's USB drive (`stock113`, `stock1311`).
3. **Rehearse in a chroot on .152** (fbdev, 6.18, one Sugar stack, card otherwise as 38 left it): bind /proc,
   /sys, /dev and /tmp/.X11-unix, and run our tools with the stock tree's own Python 2 and libX11: `xwdump.py`,
   `i38_measure.py`, `i38_waitgone.py` and the capture commands. That proves they work on stock userland. Then try
   to start each stock Sugar session against our X (:0). If it reaches the home view: screenshot it, and record the
   stock bundle ids for Calculate and Paint, their icon positions in the ring, and the Stop button positions. If a
   stock Sugar won't start after two attempts (rule 7), record why and move on; the tool check still counts.
   Numbers from these chroots are "stock userland on our kernel", never the stock baseline: label them so.
4. **Write `tools/m2_stock_run.sh`**: the Pi-side run for a stock XO over SSH, reusing the i38 scripts with the
   stock parameters from item 3, read-only per the hard rule. Dry-run every part of it against the chroot.
5. **Write `docs/M2-STOCK-CHECKLIST.md` for the owner**, one page, plain steps:
   - M2b on .65: what to do on the XO (enable SSH on stock 13.2.11; add the Pi's key with `ssh-copy-id`, run by
     the owner), how to tell Hermes the IP, how long the run takes, what Hermes does, how to put it back.
   - M2a on .152: pull the BEETX card, power on into stock 11.3, the same SSH steps, the run, reseat the card.
   - Say plainly that turning on SSH on a stock XO writes its host keys to internal storage once: the owner's
     decision and hands, not an agent's.

**Done when** (copy into Resume here as the checklist; budgets in brackets):
- [ ] both images fetched and checksum-verified, URLs and sums in the report [45 min]
- [ ] both root trees unpacked and on the USB drive [60 min]
- [ ] our tools run with each stock tree's Python and libX11 in a chroot on .152 (quote the output) [45 min]
- [ ] each stock Sugar started in the chroot to its home view, or two attempts written up; stock bundle ids, icon and
  Stop positions recorded [90 min]
- [ ] `tools/m2_stock_run.sh` committed and dry-run against the chroot [60 min]
- [ ] `docs/M2-STOCK-CHECKLIST.md` committed [20 min]
- [ ] report `reports/m2-stock-rehearsal-2026-12-11.md`; card left as 38 left it; pushed; then 36

# Hermes: Instruction 38 (2026-12-11 ~02:50 UTC): Linux 6.18 vs 7.3 under geode, measured lean (Instruction 33's method)

37 is accepted (e3f29e0, 914478f): the lean control was clean work, and the three xwdump fixes were found by testing,
not guessed. Geode draws activities; the "never draws" finding was the capture loop. One correction for the report:
fbdev did not draw under the loop either (your calcF1 frame at FOUND+20 s), so the loop hurt both drivers; don't say
fbdev was less affected. And 29.3 vs 29.5 s is one run each, so it says "same", not "geode is faster".

**Do Instruction 33 (below) under geode, devmem (6.18) against dm73 (7.3), with these changes:**
1. **Lean rule, for every timing in this instruction:** no capture loop, no HTTP server on the card during a timed
   step, nothing else on the serial console while xolaunch runs. Screenshots only as single shots after the timing.
   Copy files off between runs, not during.
2. **One Sugar stack only.** Before each boot's timings, stop the card-OS keeper (S90 stop) and check with
   /proc/*/status that no root `sugar-session` or second `metacity` is running; if the keeper restarts them, stop it
   properly and write down how. Record the check in the report. Two Sugars in 256 MB would spoil every memory number.
3. **Add launch times to each boot**, after the 10 idle minutes and the meminfo capture: Calculate, then Paint, lean,
   once each per boot (so 3 per kernel). 5a = click to FOUND. 5b = the window turning viewable (xwdump, polled once a
   second; that is cheap, no GetImage), then one `xwd -root` 10 s later to confirm it drew (vision check). Stop by the
   toolbar button (Calculate 1120,30; Paint 1155,30), F3 home between.
4. **Same tree on all six boots: attempt 23** (33 says 22; 23 is the current one). Geode on both kernels: check
   `/dev/mem` and the GEODE driver line in the Xorg log after each boot.
5. **Plus, on the devmem kernel only, a lean fbdev pair** for the default decision: Calculate and Paint, 3 runs each
   (conf swap + `S40xorg restart`, the same lean method). Then back to geode.
6. **The 618 trap stays:** `10-fbdev.conf` goes back in before any reboot that lands on 618. At the end: fbdev conf back,
   active kernel 618, as 37 item 5 said. No kernel goes into an image.
7. **Report:** `reports/kernel-73-vs-618-geode-2026-12-11.md`, the medians table 33 asks for, plus 5a/5b medians
   per kernel and the fbdev-vs-geode launch table. Also 33 item 3 (the 18 MB and the 7 s before SSH). Put the one
   table the owner needs at the top: per kernel, start to home view, Calculate 5a/5b, Paint 5a/5b, idle used memory,
   MemAvailable, swap used, power-on to SSH.

Status after each kernel's three boots; push each time. Lock: renew before each boot (`xo-lock take apps`).

**Architect, ~07:45 UTC, on the kickoff (096e9e7..e168cc3): good.** Checking the deployed kernels' sha256 against
smarty's tarballs was exactly right, and so was moving the bench to the end of each boot. Two small things, no need to
redo anything: (1) what you time is reboot command to SSH, which includes shutdown and the firmware, so call that
column "reboot → SSH" in the report, not "power-on → SSH", and don't compare it with the 2026-12-06 numbers (those
were 19-22 s, measured differently). (2) `set -o pipefail` in any shell pipeline whose result you check, so the next
masked tar error fails loudly instead of handing you an empty hash.

**Architect, ~08:50 UTC, on devmem1 attempts 0-1 (9f3c4a7..5f5d647): good root-causing.** The mount race is
proven from dmesg and the script, the lost tree was rescued, and the fix mounts the drive itself. Two things:
(1) that fix is the last try at this problem under rule 7: if the redo loses artifacts again, mark the item
`[!]`, push, and write it up rather than trying a fourth way. (2) **Resume here is stale**: it still describes
Instruction 37 and the refused SSH key (SSH works again, the owner confirmed). Replace it now with Instruction 38's
checklist and the card's current state; a fresh chat reads that block first and would act on the old one.

**Architect, ~09:50 UTC, on devmem1 attempt 2 (9564409..df23949): the Paint root cause is right, and Calculate at
13.0 s / 18.7 s is the most important number so far.** Every earlier Calculate 5a was 25-30 s. The difference I
suspect is the one Sugar stack: before today the card-OS keeper ran a second sugar-session and metacity alongside
the chroot Sugar. That matters for the v0.1 image, so measure it rather than guess. **New item, after devmem boot 3's
measurements and bench, same boot:** start the card-OS keeper again (as the card boots it), wait until its
sugar-session and metacity are up, then launch Calculate twice, lean, and record 5a/5b plus MemAvailable and swap
used. Stop the keeper again before you reboot. [20 min]

**Architect, ~10:55 UTC, on devmem boots 1-2 (68f27a4, 8ee800b): clean runs, thank you. One correction to how the
numbers are read, no rerun needed.** `i38_boot.sh` calls `i38_measure.py` with poll 1.0 s, so every 5a and 5b is a
whole number of polls (sleep 1.0 s plus a few ms of tree walk): Calculate's 13.043 / 13.053 / 13.046 means "found on
the 13th poll", i.e. somewhere between about 12.04 and 13.05 s. The "±10 ms" in the report is the poll period, not
the launch. In the report: (1) say 5a and 5b have 1 s resolution, and give them as "≤ 13.0 s (1 s polls)" or to one
decimal; (2) keep poll 1.0 for every remaining run (dm73, fbdev, the double-stack control) so the kernels stay
comparable; don't change it mid-campaign; (3) note that Calculate and Paint both land on the 13th poll, which
suggests 5a times the Sugar toolkit creating the activity window, shared by every activity, before the activity's own
code runs. "Drawn" is bracketed by 5b and the t+10 shot; say that rather than calling 5b "first UI frame".

**Architect, ~11:50 UTC, on the milestone and the incident (20ced75..5809d1a):** the double-stack control is a
clear answer (24 / 29 s and 19 MB swapped with the second stack, 13 / 19 s and none without), and the incident
write-up names the real chain (stale lock, refusal hidden by `| head -2`). Two corrections: (1) the status file is the only channel to the owner; no messaging services, ever. (2) After the power cycle, before dm73 boot 2: note how long the hang lasted and
what the console showed, and add one line on whether any earlier reboot was slow to come back. A second hang on a
reboot is a finding for the v0.1 image, not just bad luck; if it happens again, write it up and carry on with what
doesn't need a reboot (the fbdev pair).

**Architect, ~16:25 UTC, on the two resets under load after the power cycle:** good catch running the console
logger first. A silent cut (no panic, no shutdown, empty pstore) under load, starting only after the XO was handled,
points first at power: the AC adapter or its plug, or a flat battery. Before any more timed boots: (1) read
`/sys/class/power_supply/*/uevent` on the card now (AC online, battery status, capacity, voltage, current,
temperature) and put it in the report; (2) log the same once a minute to the USB drive during every remaining run,
so a recurrence shows what the power did just before; (3) if AC is offline or the battery is low, stop and write it
under "For the owner", then do the work that needs no load (the report, the medians you have, 33 item 3 from the
captures). Count dm73 boot 3 as lost and redo it once power checks out. A third reset with AC online and a healthy
battery is a finding for the v0.1 image (7.3 under load); write it up and move on to the fbdev pair on devmem.

**Architect, ~16:35 UTC: withdraw the power theory; it's our own trial guard.** Both resets came 900 s after a
dm73 boot (booted ~15:28 → reset ~15:44; booted 15:57:51 → reset ~16:13), and `xo-kernel`'s guard reboots a trial
kernel that nobody confirms within `TRIAL_TIMEOUT=900` (board/common/rootfs-overlay/usr/sbin/xo-kernel, lines
190-209). dm73-1 didn't reset because `xo-kernel ok` was run; after the power cycle the recovery sequence armed the
trial but never confirmed it. Check `/boot/trial-kdm73.log` on the card for the "not confirmed in 900s, rebooting"
snapshot and quote it. Then: dm73 boots 2 and 3 stand (their data finished before the guard fired); drop the reset
"anomaly" and the power logging; put `xo-kernel ok` right after SSH comes up in the orchestrator, checked unpiped.
Stop the console logger once Instruction 38 is done.

**Done when** (copy into Resume here as the checklist; budgets in brackets):
- [ ] `tools/i38_measure.py` committed [15 min]
- [ ] dm73's `.config` has `CONFIG_DEVMEM=y`, `CONFIG_STRICT_DEVMEM=y`, `CONFIG_X86_IOPL_IOPERM=y` (quote the lines)
  [10 min; if missing, rebuild with build-alt-kernel.sh and redeploy, 90 min]
- [ ] devmem boot 1, 2, 3: each with single-stack check, start→home, the meminfo/RSS/vmstat/zram capture, the bench,
  Calculate 5a/5b, Paint 5a/5b, power-on→SSH, in the report [30 min per boot]
- [ ] double-stack control on devmem boot 3: keeper back on, Calculate ×2, MemAvailable, swap [20 min]
- [ ] pushed after the third devmem boot
- [ ] dm73 boot 1, 2, 3: the same [30 min per boot]
- [ ] lean fbdev pair on devmem: Calculate ×3, Paint ×3 [40 min]
- [ ] restore: `10-fbdev.conf` back, active kernel 618, lock released; quote `xo-kernel` status and `ls
  /etc/X11/xorg.conf.d` [10 min]
- [ ] report `reports/kernel-73-vs-618-geode-2026-12-11.md` with the owner's table at the top, medians of 3, and 33
  item 3 (the 18 MB, the 7 s before SSH; if not explained within budget, write what you ruled out) [60 min]
- [ ] pushed; then start Instruction 36 by the same method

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

