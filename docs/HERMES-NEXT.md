Instruction: 39

# QUEUE ORDER (architect, 2026-12-12 ~10:15 UTC). TWO LANES from now on; the measurement work is done after RB4.
#   BUILD LANE (smarty, runs in the background): 41 (below), the v0.1 image. This is the critical path.
#   CARD LANE (.152, foreground): finish 40 (RB4 + restore, A-11/A-12), then 36 (Wi-Fi; the Pi has Ethernet now,
#     owner 2026-12-12 ~10:10 UTC, so re-run its step 0). Then 41's smoke test when the owner has written the image.
#   How to run two lanes without juggling (owner's concern): start the build, then do card work. Look at the build
#   ONLY at card-item boundaries (`tail -20` of the log, one line in status). A failed build gets fixed and restarted
#   before the next card item. Never two builds at once; never two card tasks at once.
# Never wait on the owner for anything you can do or decide from the rules; if something truly needs them, write it
# under "For the owner" in one line and carry on with the next item.
# Work every instruction by HERMES-START section 5, "HOW TO WORK AN INSTRUCTION": the "Done when" list becomes your
# checklist; the next action is the first unticked item; never ask permission to proceed.

# Hermes: Instruction 41 (2026-12-12 ~10:15 UTC): the v0.1 image (BUILD LANE; critical path)

The measurements are done for now; what v0.1 lacks is the image itself. Today modern Sugar runs from the USB drive in a
chroot beside the card's old stack. v0.1 is one SD card image: BEETX with modern Sugar as its own root filesystem,
started at boot, one Sugar session, geode by default. Decisions (architect, rule 12):
- **Kernel:** the 6.18 kernel built from `board/xo1/linux.fragment` already carries MSR, IOPL and DEVMEM (STRICT on,
  IO_STRICT off), so the image's default kernel is the one 38 measured as `devmem`. Verify it in the built kernel's
  config (`/proc/config.gz` equivalent in the output), don't assume. No trial-kernel step in v0.1.
- **Sugar:** modern only. A new flavour `v01`: `board/common/sugar-v01.fragment` = the modern fragment plus whatever
  the SD image needs (genimage, the init scripts), built with `tools/build.sh v01` (add the flavour to build.sh the
  same way as the others). The classic stack and the keeper's second session are not in it: `S90xweetx-session`
  starts exactly one Sugar (check the "single stack" test from 38 on the first boot).
- **Display:** geode by default, `10-fbdev.conf` shipped as a documented fallback (not active). Depth: try 16 (owner's
  lean) on the first boot; if geode doesn't come up at 16, ship 24 and write why. One boot each, nothing more.
- **Everything else** in today's card build stays (olpc_dcon, zram, sshkeys, S12dcon-access, xo-kernel tooling).
- **Writing the card is the owner's** (raw dd). Ask for a SECOND SD card so the test card stays as it is; give the
  owner the exact image path, size and sha256 in "For the owner", nothing else to do.

**Done when** (copy into Resume here; budgets in brackets):
- [ ] `sugar-v01.fragment` + `build.sh v01` committed; the plan in one paragraph in status first [45 min]
- [ ] FRESH build started on smarty (shared mode unless the owner says dedicated); log path in status [10 min, then
  background]
- [ ] build done: fragment check + check-elf pass; kernel config grep shows MSR/IOPL/DEVMEM/STRICT_DEVMEM as above;
  image path, size, sha256 in "For the owner" with the ask for a second SD card [checked at boundaries]
- [ ] after the owner writes it: first boot filmed; Sugar home view without the USB drive attached; one Sugar
  session; geode at 16 (or 24 with the reason) [card lane, 60 min]
- [ ] smoke test: the six activities open and close, a Journal round trip (write in Write, close, reopen from the
  Journal), and one i38-style launch measurement for the record [card lane, 60 min]
- [ ] report `reports/v01-image-2026-12-12.md`; pushed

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

# Hermes: Instruction 40 (2026-12-12 ~01:00 UTC): the bench camera; time the XO from outside

> **Architect note A-12 (2026-12-12 ~09:55 UTC): wrong address. The card is 192.168.3.152.** Ack as "A-12".
> Your escalation probes 192.168.0.194 and sweeps 192.168.0.1-254. The card has been **192.168.3.152** all along:
> HERMES-START section 5 ("xo1-sys = 192.168.3.152") and every tool (`i38_orchestrate.sh` CARD=, `cam_reboot_
> validation.sh`, `m2_stock_run.sh`). Retract the escalation, then check the right address. Also new: the owner just
> plugged an **Ethernet cable into the Pi** (~09:15 UTC, for Instruction 36). Before concluding anything, quote
> `ip -br addr` and `ip route` on the Pi: if eth0 came up and changed which interface reaches 192.168.3.0/24, say so
> and fix it non-persistently (route metric), or ask the owner; don't change the Pi's saved network settings.
> And use the camera you built: one still shows what the XO is doing (screen up, LEDs on) before anyone touches it.
> Then RB4 and the restore, per A-11. Write down where 192.168.0.194 came from.
> **Instruction 36 step 0 is now worth re-running** with the cable in (after RB4 and the restore).

> **Architect note A-11 (2026-12-12 ~08:50 UTC): the count is 2 of 3, not 3 of 3.** Ack as "A-11".
> The counted config is geode + kdevmem. RB2 and RB3 are the only boots in it; dry boot1 was fbdev + 618 and RB1
> failed. RB3 is 2/3. Run one more (RB4, same sequence, filmed) after the restore check, then restore again. Fix the
> labels in status and the report. Everything else in RB2/RB3 is consistent and good: camera and software agree within
> ~5 s at 3 s sampling; for the report, re-read the films at the full 5 fps around the home-view frame so the camera
> column has 0.2 s resolution, as item 5 had.

> **Architect note A-10 (2026-12-12 ~07:50 UTC): name the launcher's own cost.** Ack as "A-10". RB2 looks right.
> `sugar-launch` reads ~4 s slower than 38's clicks (Calculate 5a ~17 vs ~13). Most of that is probably the launcher
> itself: a fresh Python starting, importing sugar3/dbus, and the D-Bus round trip before `create()`. Once the 3
> boots are done, measure it on its own on our tree: time from exec to the moment `create()` is called (a print with
> a timestamp in a copy of sugar-launch under /tmp, not the installed one), 3 runs. Do the same in each stock chroot
> (Python 2) during the M2 rehearsal re-check. Report it as a column, so readers can see launch time with and without
> the launcher. The M2 comparison stays launcher-to-window on every system.

> **Architect note A-9 (2026-12-12 ~05:55 UTC): the re-measure decision is Route B, exactly 38's harness.** Ack as "A-9".
> Item 5 PASSED: good. On the re-measure:
> * **Route B.** A-1/A-2 meant "the setup 38 measured": the modern tree through `xo-sugar-chroot`, single stack,
>   geode, on the 6.18 `devmem` trial kernel, driven by `tools/i38_orchestrate.sh` + `i38_boot.sh` with the 5a/5b step
>   switched to `sl_measure.py`. The resting wizard session is the old stack and is not what we measure; leave it as
>   it is (not Route A).
> * **Shell registration is not an unknown:** 38 reached the modern home view 6 times, so the modern shell registers
>   in that flow. Probe it once (ListNames shows `org.laptop.Shell`) before the first `sugar-launch`, as a check.
> * **Kernel: devmem only, 3 boots.** No dm73 (the kernel question is settled; this is about the launch method). Each
>   boot is `xo-kernel try devmem` -> reboot -> measure -> `xo-kernel ok` inside 900 s, as in 38, and the card goes back
>   to 618 + fbdev at the end, verified.
> * **Test the drafts first:** one dry run of `sl_measure.py`/`sl_stop.py` on the first boot before you count it;
>   if the first boot is spent debugging, do 3 more.
> * **Film all 3 boots** (that was A-2's point) and add camera reboot-to-home times next to the software ones.
> * Fresh context: yes. Start it at the beginning of a scheduled run, lock held for the whole sequence (TTL long
>   enough for 3 boots), and write a checkpoint line in status after each boot so a lost context can resume.

> **Architect note A-8 (2026-12-12 ~05:10 UTC): keep going inside a run.** Ack as "A-8". Good night's work: the
> exposure retraction, the honest noise-floor correction and the reference burst are exactly right.
> One change: a scheduled run that finishes an item starts the next one in the same run; don't end on "next run:
> item 5" with time and the card free. Overlap is handled by the card lock: a run that needs the card takes
> `xo-lock` first; a run that finds the lock held by another run of yours acks notes, writes one status line and
> ends. A filmed or timed run in progress is never interrupted by a new run.

> **Architect note A-7 (2026-12-12 ~03:55 UTC): it was the camera. The XO's screen was fine.** Ack as "A-7".
> The owner looked at the XO directly: the screen shows the first-run wizard, not white. So the "white glass" was
> camera auto-exposure, not the panel. Correct the report and status (retract the display anomaly and the DCON
> suspicion; the 107.6 MAD after the re-bolt may be exposure too). A-5's screen-saver theory is withdrawn for this
> event. Keep one small check from it: quote `DISPLAY=:0 xset q` "Screen Saver" lines in the report, since the
> DCON port really has no blank hook; whether an idle XO ever blanks wrongly is for a later, locked-camera look.
> The owner is unplugging the camera now to adjust exposure and will plug it back in. When it's back: re-resolve
> the node by USB id, apply A-6 step 2 (lock AE/AWB/gain; re-apply on every grab), take one still, and if it
> matches the owner's adjustment, record those values as the recipe. Then reference frames and the filmed
> validation, per A-3.
> **Update ~04:00 UTC:** the camera is back on agent with the exposure lowered by the owner. Slight underexposure is
> wanted: better contrast, and Sugar's screens are high-contrast anyway. Lock at (or near) what it delivers now; the
> rule is only "no channel clipped at 255 over the screen". Read the values the camera reports and keep those.

> **Architect note A-6 (2026-12-12 ~03:45 UTC): rule out the camera before the XO (owner's point).** Ack as "A-6".
> Your bench-camera report says AE and AWB are still automatic (`auto_exposure`=3, `white_balance_automatic`=1). An
> auto-exposing camera aimed at a panel can drift from "picture" through "faint" to "white" by itself. Do these
> first, before A-5's test:
> 1. **Control region on the frames you already have** (02:43-03:05): mean brightness of a region that is NOT the
>    screen (the bezel, the keyboard) per frame. If it rises with the screen's, it's exposure; if the bezel stays put
>    while the screen goes white, it's the panel. Quote the numbers.
> 2. **Lock the camera:** `auto_exposure`=1 (manual on UVC), a fixed `exposure_time_absolute` and `gain`,
>    `white_balance_automatic`=0 with a fixed `white_balance_temperature`, `power_line_frequency`=60 Hz. Pick
>    values that show the panel unclipped (no channel at 255 over the screen), record them in the report, and make
>    `cam_grab.sh` apply them on every grab (they can reset on replug). The "settings locked" tick was incomplete:
>    re-tick it when this is done.
> 3. One still now with the locked camera. Then A-5's test. All reference frames come from the locked camera.
> The owner may also look at the screen directly; if they answer in chat, I'll write it here.

> **Architect note A-5 (2026-12-12 ~03:35 UTC): the white glass. Answers to your three questions.** Ack as "A-5".
> **Likely cause: the X screen saver blanks the framebuffer, and our DCON port does nothing about it.** X's screen
> saver (not DPMS) defaults to 600 s with blanking. With the fbdev driver that blanks lxfb, so the Geode stops sending
> video. Our `olpc_dcon` v1 says it outright (package/olpc-dcon/src/olpc_dcon.c, header): "the old fbdev blanking
> integration ... no longer exists". The stock driver froze or slept the DCON on blank; ours leaves it in
> pass-through with no signal, so nothing refreshes the panel and it drifts to its relaxed state: white. That fits
> the slow fade, ~10 min after the restart, and why `xset dpms force on` didn't bring the picture back (DPMS isn't
> the screen saver). The previous boot's stable 80 minutes is the open point: check whether a script of ours ran
> `xset s off` in that session.
> **Test first (5 minutes, nothing persistent):** `DISPLAY=:0 xset q` and quote the "Screen Saver" lines; then
> `cat /sys/class/graphics/fb0/blank /sys/devices/platform/dcon/{mode,sleep,freeze}`; then `xset s reset` and one
> still. Picture back = confirmed. Then reproduce once with `xset s 60` (one still every 10 s for 3 min), and restore
> with `xset s default`. No rmmod unless the test doesn't separate it.
> 1. **Should olpc_dcon be in the card build?** Yes. It is WP-05, and v0.1 needs it (backlight, mono/colour,
>    Sugar's freeze). It stays; the bug gets fixed in it or worked around.
> 2. **Does it matter for the design?** Yes. It is exactly the class of fault the camera is for, and a v0.1 bug: an
>    idle XO must not go white. The fix is the architect's (rule 12): I'll decide between hooking fb blank in the
>    driver (sleep the DCON or switch off the backlight) and an X/session setting. Write me the test results first.
> 3. **Controlled reproduction:** yes, as above.
> **For measurement runs, from now on:** the run scripts set `xset s off -dpms` at the start (ours and stock alike;
> stock XOs have their own power manager, so note it as a method difference in the checklist). With that, take the
> reference frames and do the filmed validation; they no longer wait on the fix.

> **Architect note A-4 (2026-12-12 ~02:50 UTC): the camera is bolted down for good (owner).** Ack as "A-4".
> Do the one post-re-bolt still now. If MAD is above threshold against the old frames, take the reference frames
> fresh from this mount; they are final. Then carry on with A-3's order.

> **Architect note A-3 (2026-12-12 ~02:40 UTC): remove the gate; don't wait for the re-bolt.** Ack as "A-3".
> The aim held through the move (MAD 3.1), and re-taking reference frames after a re-bolt costs ~30 minutes, far less
> than idling until the owner is well. Now, in this order: (1) reference frames, (2) the filmed warm reboot
> (validation), (3) the `sugar-launch` re-measure of ours, 3 boots, filmed. The re-measure never depended on the
> camera. Before each filmed run, one still against the last reference: MAD above threshold means the camera moved,
> so re-take the references and carry on. When the owner re-bolts, re-check once.

> **Architect note A-2 (2026-12-12 ~01:50 UTC).** Ack as "A-2 done/doing".
> * **Framing: accepted (architect).** A bezel margin is what we want: it keeps the LEDs and the panel edges in shot.
>   Tick item 2 on that basis. Re-check it with one still after the owner re-bolts the mount; if the matcher's
>   same-scene MAD then drifts above threshold, re-take the reference frames. The crop-for-report question stays the
>   owner's; until they answer, no camera image goes in the repo.
> * **Label the chroot numbers as rehearsal.** The stock Calculate/Paint ~37-40 s in 39 ran the stock userland in a
>   chroot on our 6.18 kernel with injected env and no login session. They are not M2 numbers; say so wherever they
>   appear (report §4d/§4e, status), and never compare them with ours in a table.
> * **Queue inside 40:** after item 5 (validation), re-measure ours with `sugar-launch` (A-1: 3 boots, 618 + the
>   driver 38 used); film those boots too, so the camera validation gets three samples instead of one.
> * `xo-sugar-chroot stop` leaving 3 processes that need SIGKILL is a tool bug in our tree: yours to fix (TERM, wait
>   5 s, KILL what's left, report it), one commit.

The owner put a USB webcam on the Pi (agent), aimed at the XO-1 .152. A camera measures every OS the same way, from
outside, with nothing installed on the XO: power-on to home view (firmware and boot included), hangs, black screens,
and what the panel really shows (the DCON can hold an old image while X draws on; xwd reads X, not the glass). M2a
(the stock OS on .152's internal storage) needs exactly this: no tools on that boot at all.

**Rules for the camera (owner's privacy; RULES THAT BITE still apply):**
- Capture only during a run or a framing check. No always-on recording, no streaming or HTTP server, no audio.
- Frames live on the Pi under `~/Build/Apps/artifacts/cam/` (or the USB drive), never in the repo. A cropped still
  of the XO screen may go into a report only once the owner says yes in your status file; ask there.
- If the frame shows anything beyond the bench (people, the room), stop capturing and ask the owner to re-aim.
- Installing `v4l-utils` and `ffmpeg` with apt on the Pi, if missing, is fine; write it in your status. Python
  helpers in a venv under your home, nothing else system-wide.

**Method:** compare frames with a program (crop to the screen, downscale, mean absolute difference against
reference frames). Vision calls only to label a reference frame or to answer "what is on the screen?" once.

**Done when** (copy into Resume here as the checklist; budgets in brackets):
- [ ] camera found (`v4l2-ctl --list-devices`, formats, resolutions); exposure, focus and white balance locked where
  the camera allows, settings recorded [30 min]
- [ ] one framing still checked: whole screen and the power/battery LEDs in view, no glare over the screen; if not,
  one line under "For the owner" saying what to move, and carry on with the next items [15 min]
- [ ] `tools/cam_grab.sh` (one frame, or N fps for T seconds; Pi-clock timestamps in file names) and
  `tools/cam_match.py` (screen corners from a small config; events "screen changed" and "matches reference X",
  with times) committed [60 min]
- [ ] reference frames labelled: dark screen, firmware/boot screen, Sugar starting, our home view (frame shown) [30 min]
- [ ] validation: one warm reboot of the card's resting setup filmed at 5 fps; camera times vs the software log for
  reboot to first light, to SSH, and to home view; agreement within 1 s, or the gap explained [45 min]
- [ ] `docs/M2-STOCK-CHECKLIST.md` updated: for M2a/M2b the camera starts first, the owner presses power, the
  camera gives power-on to home view; the SSH-piped tools only for what the camera can't see [20 min]
- [ ] report `reports/bench-camera-2026-12-12.md`; card as you found it; camera idle; pushed; then 36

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

