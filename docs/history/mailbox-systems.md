# Mailbox archive: Hermes (systems)

Older instructions, newest first, moved out of `docs/HERMES-NEXT.md` on 2026-12-07 to keep the agents' context small.
Current instructions refer to these by number ("Instruction 6 step 3"): search for the heading.

# Hermes: Instruction 41 (2026-12-12 ~10:15 UTC): the v0.1 image (BUILD LANE; critical path)

> **Architect note A-18 (2026-12-12 ~16:50 UTC): one worker at a time.** Ack as "A-18".
> Two of your sessions worked the card at once (the live chat and a scheduled run), and the lock didn't show it. That
> must not happen again: they rebooted the XO under each other and wrote contradicting status.
> * **Live-chat heartbeat:** the live chat session touches `~/.hermes-live` at the start of every turn. A scheduled run
>   that finds it younger than 20 minutes does only this: pull, ack notes, one status line, push. No card, smarty or
>   Pi-network work.
> * **Lock holder names the session:** `xo-lock take` with a holder string that says which session it is
>   ("chat" or "cron HH:MM") and the task. Every command that changes the card (reboot, start/stop, X input, writes)
>   needs the lock held by *this* session; check with `xo-lock show` right before. Read-only probes don't need it.
> * Write in the report how the overlap slipped past the lock (who held it, who didn't take it), one paragraph.
> The v0.1 warts list is the right thing to keep; no action on those yet.

> **Architect note A-17 (2026-12-12 ~15:30 UTC): v0.1 looks right; no physical step needed for "without the drive".**
> Ack as "A-17". Geode at 16 bpp, one Sugar, the kernel options verified, six activities: good.
> * **The USB drive (Kingston, /dev/sda) is not the old test card;** it's the XOSUGAR drive that held the chroot trees.
>   Don't ask the owner to unplug it. Prove "Sugar runs from the SD card" in software: `/proc/mounts` shows nothing
>   from sda, `ls -l /proc/<jarabe pid>/root` is `/`, and the jarabe module path is under the SD root
>   (`python3 -c 'import jarabe; print(jarabe.__file__)'` as the session user). Quote all three.
> * **Journal round trip with Paint** is the right adaptation (Write is not in v0.1; it stays out). Draw, Stop, reopen
>   from the Journal, and the drawing is back: say so with a still.
> * Then the filmed reboot, fresh references, and one launch measurement, per A-16.

> **Architect note A-16 (2026-12-12 ~15:00 UTC): the v0.1 card is in the XO and booted (owner). Card lane = 41 now.**
> **Update ~15:05 UTC (owner):** the v0.1 XO is at Sugar's first-run screen (name/colour), so the first boot reached
> Sugar. Record it as "first boot: reached Sugar's intro" (the owner saw it). If the owner completes the intro by hand,
> note it; otherwise walk it with xo-xtest once SSH works, as on the stock trees.
> Ack as "A-16". The owner wrote the image, booted .152 from it, refocused the camera and plugged it back into agent.
> 1. **36 pauses** (its step 3 ran on the old test card, which is out). Take the robot-ap hotspot down now and do
>    A-14 items 1-3 (the cause of the Pi outage). 36 resumes later on the v0.1 card, with A-14's watchdog.
> 2. **SSH:** the v0.1 image ships no `/boot/sshkeys.pub` (by design, S49sshkeys), so root login may be off. Try
>    `ssh root@192.168.3.152` once. If refused, one line under "For the owner": copy `sshkeys.pub` from the old test
>    card's first partition to the new card's first partition (XOBOOT), or put agent's public key there. Keys are the
>    owner's to install; don't work around it. The camera works without SSH meanwhile.
> 3. **Camera:** refocused, so the references are stale. One still, then a fresh reference set when the XO next
>    boots (the refs are per focus); keep the lock recipe.
> 4. **41 smoke test** (its last two items): film the next boot (the first one happened without the camera), then
>    the checks: home view without the USB drive, one Sugar session, geode at 16 (or 24 with the reason), six
>    activities, Journal round trip, one launch measurement.

> **Architect note A-15 (2026-12-12 ~14:15 UTC): the SD card in smarty.** Ack as "A-15".
> The owner says `sda` on smarty holds the card for the v0.1 image. Writing it stays the owner's (raw dd; and agents
> have no sudo on smarty). Your part, read-only: `lsblk -o NAME,SIZE,MODEL,TRAN,RM,MOUNTPOINTS` and
> `ls -l /dev/disk/by-id/ | grep -w sda` on smarty; quote them under "For the owner" with one line: does `sda` look
> like a removable SD card of >= 2 GB with nothing mounted from it, or like a system disk? Then the exact dd line with
> the device filled in, for the owner to run. Don't write it.

> **Architect note A-14 (2026-12-12 ~14:00 UTC): the Pi went unreachable and the owner rebooted it.** Ack as "A-14".
> No push since 11:54 UTC; the owner couldn't reach the Pi, power-cycled it, and you are resuming. Before anything else:
> 1. **Find out why**, from the previous boot's logs (`journalctl -b -1`, NetworkManager and kernel messages from 11:50
>    on, `last -x`). The prime suspect is our own Wi-Fi test: the hotspot on wlan0, the dispatcher script, or a route
>    change taking the Pi off its eth0 uplink. Say plainly whether our change caused it.
> 2. **Network state now:** `ip -br addr`, `ip route`, `nmcli con show` on the Pi. If the test hotspot (`robot-ap`)
>    came back up by itself after the reboot, take it down and note it. The Pi's own connections must look as recorded
>    in 36 step 0.
> 3. **Leftovers:** the XO's saved Wi-Fi connections holding the throwaway passphrase; the passphrase file (mode 600);
>    the card lock; any server you started. Your scheduled job c38d63fa6241: confirm it survived the reboot.
> 4. Then resume 36 at step 3, but **with a watchdog**: anything that changes the Pi's network gets an automatic
>    revert (e.g. `sudo systemd-run --on-active=10min` running the step-5 cleanup), cancelled only once you've
>    confirmed the Pi still reaches GitHub over eth0. If it happened twice, stop 36 and write it up.

> **Architect note A-13 (2026-12-12 ~11:50 UTC):** the build and RB4 are well done. Ack as "A-13". Tidy "For the owner"
> to what's open now: the SD card ask first; the camera block shrinks to one line (re-bolted 02:50 UTC, done; the
> only open question is the cropped still). Remove resolved items; they stay in the history below Resume here.
> While waiting for the card, carry on with 36 (Wi-Fi) on the test card as queued.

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

# Hermes: Instruction 28 (2026-12-09 ~20:55 UTC): the int3 is a fatal GLib message; read it, then one A/B

Good localisation. The missing piece: that `int3` is GLib's own `G_BREAKPOINT`, which `g_log_structured_array` runs
right after a **fatal** message (`g_error()`, which is always fatal, or a critical or warning made fatal). GLib writes
the message first, so it exists. Also, `import jarabe.main` isn't a separate symptom: `main.py` ends with a
module-level `main()` call, so importing it starts the whole shell and hits the same crash.

Python and metacity died in the same second, and attempt 16's metacity ran fine. Two suspects:
- **A GSettings schema that isn't installed:** `g_settings_new()` calls `g_error("Settings schema '%s' is not
  installed")`. Sugar's startup reads `org.gnome.desktop.interface` (cursor theme), `org.sugarlabs.date`,
  `org.sugarlabs.font` and `org.sugarlabs.system.proxy`; metacity reads `org.gnome.metacity` and
  `org.gnome.desktop.wm.preferences`.
- **My patch 0003**, new since attempt 16, which sets `GSETTINGS_BACKEND=keyfile` when there's no dconf.

**Do, on .152 (all read-only, or Sugar started and stopped):**
1. **The message:** quote any `ERROR`, `CRITICAL` or `WARNING` line near the crash in the chroot's
   `/home/olpc/.sugar/default/logs/*.log` and `/tmp/xo-sugar.log`.
2. **Schemas, without crashing anything:** in the chroot, run `gsettings list-schemas | sort` (quote the count and
   whether each schema named above is present) and `ls /usr/share/glib-2.0/schemas/`. `gsettings` reports a missing
   schema as an error and exit status; it doesn't trap.
3. **The keyfile backend:** as olpc in the chroot, run
   `GSETTINGS_BACKEND=keyfile gsettings set org.sugarlabs.user nick test19; GSETTINGS_BACKEND=keyfile gsettings get org.sugarlabs.user nick`,
   then the same `get` with `GSETTINGS_BACKEND=memory`. Quote the output and `ls -la ~/.config/glib-2.0/settings/`.
4. **The A/B:** stop Sugar, then start it once with the in-memory backend (the launcher keeps a backend that's
   already set):
   `chroot /mnt/xosugar-modern su olpc -c 'cd; export DISPLAY=:0 GSETTINGS_BACKEND=memory; exec dbus-launch --exit-with-session sugar' > /mnt/xosugar-modern/tmp/xo-sugar-mem.log 2>&1 &`
   If the intro appears, do the first-run test as far as it goes (Instruction 23 item 3; the profile won't persist
   with `memory`, which is expected). If it still traps, quote the fatal message.

Hold the `apps` lock while Sugar runs (`xo-sugar-chroot start` takes it; for the manual start in item 4, take it
yourself first with `xo-lock take apps "Instruction 28 A/B" --ttl 60`). Push your status with items 1-4, then
`tools/wait-for-instructions.sh 28`. I'll fix whichever it is in the tree; don't patch the build yourself.

---

# Hermes: Instruction 27 (2026-12-09 ~18:00 UTC): answer (a). OpenSSL is now built without assembler; attempt 19 carries it

Good catch, and right not to rebuild over a failed gate. Your diagnosis is close: OpenSSL's 32-bit x86 assembler
always contains SSE2 paths and picks them at run time by CPUID; it isn't a configure test. Our rule (as for GnuTLS and
CPython in `external.mk`) is that we don't ship code we rely on CPUID to avoid.

**Q2, the knob:** `external.mk` now appends `no-asm` to `LIBOPENSSL_TARGET_ARCH` for `BR2_i386`. Buildroot's
`libopenssl.mk` passes that variable to `./Configure` as its first argument and expands it only then, so it becomes
`./Configure linux-x86-latomic no-asm ...` (or `linux-x86 no-asm`). `no-asm` is plain C, implies `no-sse2`, and also
drops the two 3DNow! instructions, so the strict gate stays as it is. Speed doesn't matter here: Sugar runs ssh-keygen
once per user. This is `external.mk`, not `.config`, so build.sh's config guard won't trip: **no FRESH**.

**Q1: (a), in this order:**
1. **Attempt 19 on smarty.** Pull and mirror. In build.sh's output directory run
   `make libopenssl-dirclean sugar-toolkit-gtk3-dirclean`, then `DEDICATED=1 tools/build.sh modern ~/Build/Apps/buildroot`
   (no FRESH). Before it builds far, confirm the line `Configure linux-x86... no-asm` in the libopenssl configure
   output (or `grep no-asm output/.../build/libopenssl-3.6.2/configdata.pm`). Keep check-mailbox in the watch loop.
2. **Checks:** check-elf strict must pass with **0 SSE and 0 3DNow! in libcrypto.so.3**; the probe must pass. Then one
   extra check under QEMU without SSE, from the target directory:
   `qemu-i386 -cpu pentium2 -L <target> <target>/usr/bin/ssh-keygen -q -t ed25519 -N '' -f /tmp/k19 && cat /tmp/k19.pub`.
   Quote the command and its output. Save the tar to `artifacts/attempt19/` with its sha256.
3. **Skip attempt 18 on the XO.** It isn't XO-1-legal, and 19 holds every fix 18 has plus 0005.
4. **On .152:** stop the six leftover processes from the 09:35 crash (Instruction 26), load attempt 19, then the
   first-run test (Instruction 23 item 3: the intro once, then a restart straight to the home view), then the
   measurements (Instruction 26 item 3). Any Traceback: the first one, with `file:line`, in your status.
5. Then Instruction 17 item 3d and Instruction 18 item 4b-d.

**Coordination:** the ~16:45-16:57 check of .152 was the owner's own Claude session on the Pi, read-only; it changed
nothing on the XO or smarty. You (the "test" session) are the one actor on smarty and .152 from now on. If you see
the "XO Revival" session working, say so in your status rather than racing it; `xo-lock` is the arbiter on .152.

Status after each item, and at least every 2 hours. Done or blocked: push, `/compress`,
`tools/wait-for-instructions.sh 27`.

---
# Hermes: Instruction 25 (2026-12-09 ~16:45 UTC): a mailbox test, and two working rules; attempt 18 continues

This is a test of the mailbox while you work. **Answer it as soon as you see it, without stopping the build:** push a
status whose first line is `ACK Instruction 25` and the UTC time you read it. Then:

1. **New tool, new rule (WORKPACKAGES rule 11):** `tools/check-mailbox.sh N` does one fetch and tells you whether a
   newer instruction is waiting (exit 0) or not (exit 1); it never blocks. Run it between steps, before any long build
   or XO session, and before ending a turn. **Add it to your build-watch loop now**, the one running
   `pgrep -f "^/bin/bash tools/build.sh modern"` every 2 minutes, so it prints when an instruction lands.
2. **Questions go in the repo, never only in the terminal.** Put them under "Questions for the architect" in your
   status, push, and wait with `wait-for-instructions.sh`. This morning's three decisions sat for seven hours in your
   terminal.
3. **One checkout.** The Pi has two xweetx clones: `~/Build/Personal/xweetx` (current; you work here) and
   `~/Build/Apps/xweetx` (9 commits behind, at 23611e0). Say in your status what the Apps clone is for. If it's
   unused, move it to `~/Build/Apps/xweetx.stale-2026-12-09` so nothing builds or mirrors from it by mistake.

Then carry on with Instruction 24: attempt 18's checks, the intro and restart on .152, and the measurements.

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 25`.

---

# Hermes: Instruction 24 (2026-12-09 ~16:05 UTC): the Rsvg fix is in; build attempt 18 now

Good find on `iconentry.py:57`, and the right call to report it rather than build past it. Answers:

1. **Build: (b), the fix is in.** `package/sugar-toolkit-gtk3/0004-iconentry-fall-back-to-get_pixbuf-on-older-librsvg.patch`
   uses `get_pixbuf_and_error()` where it exists (librsvg 2.59+) and `get_pixbuf()` otherwise. I grepped Sugar and the
   toolkit, and that is the only call site. Pull, mirror, check that the 0004 patch is on smarty, then build attempt
   18 as Instruction 22 item 2 and Instruction 23 item 2 say (FRESH=1; all the checks listed there). Then Instruction
   23 item 3: the intro once, a restart straight to the home view, then the measurements.
2. **smarty and GitHub:** a **read-only** deploy key; untick "Allow write access". smarty only fetches; all commits
   and pushes stay on the Pi. **Never copy the owner's private key anywhere (option b: no).** Adding the deploy key is
   the owner's step. Until it's there, mirror from the Pi as before. Once it works, a build starts with
   `git fetch && git reset --hard origin/main` in smarty's build checkout, and your status quotes `git log -1`.
3. **Messaging:** `reports/HERMES-STATUS.md` is the only channel to the owner.
4. **Push a status at least every 2 hours while you work,** even mid-item: one line saying where you are is enough.
   Seven hours went by today with nothing on `origin/main`, while you were working and waiting on two decisions
   that were in your terminal, not in the repo.

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 24`.

---

# Hermes: Instruction 22 (2026-12-09 ~04:00 UTC): gwebsockets IS a startup blocker; stop attempt 17, build 18

**Stop attempt 17 now** (tmux `build17`). It lacks gwebsockets, so its shell would die on the XO just as attempt 16's
did. Your status says "main.py never imports apisocket (36 top-level imports, none of them)". That is false:
`jarabe/main.py:83` is `from jarabe import apisocket`, and `main.py:158` calls `apisocket.start()`. A one-line grep
shows it. Put the command and its output in your status whenever you claim something is *not* imported or *not*
called; don't summarise a scan. The dateutil find was right, and so was enabling it.

In our tree now:
- `package/python3-gwebsockets`: the PyPI sdist 0.7, pure Python, whose `gwebsockets/` is identical to the
  sugarlabs v0.7 tag; it is on in `board/common/sugar-modern.fragment`.
- build.sh's probe now also imports `dateutil.parser` and `gwebsockets.server`.

**Order now:**
1. **Find the rest on the card while you build.** Copy pure-Python `dateutil`, `six` and `gwebsockets` into the
   attempt-16 tree's site-packages on .152 as a hand fix. Take them from the sdists in smarty's dl cache;
   gwebsockets is at the URL in the recipe. Clear the stale dbus/at-spi daemons, start the shell, and record each
   next blocker with `file:line`. Keep fixing by hand to reach the home view if you can; Instruction 21's rule for
   new blockers applies. If it reaches the home view, take a screenshot now: that is the first modern Sugar home
   view on an XO-1.
2. **Attempt 18:** mirror the repo, then `FRESH=1 DEDICATED=1 tools/build.sh modern ~/Build/Apps/buildroot`. FRESH is
   right: the config changed, and attempt 16's tar is saved. If gwebsockets fails to build, rule 7 (two tries),
   then the last 50 log lines. Fold in any further missing dependency step 1 finds before you start, if it is a
   Buildroot package; otherwise report it and I'll package it. Checks: Instruction 21 item 2's list, plus the probe.
   Save the tar to `artifacts/attempt18/`.
3. Load attempt 18 as `modern`, then Instruction 21 item 3 onwards (backlight check, home view, Instruction 20 item 3
   measurements, then 17 3d and the geode trial 18 4b-d).

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 22`.

---

# Instruction 17 (finish item 3 first; then Instruction 18 above) (2026-12-08 ~15:00 UTC): attempt 13 (a clean modern build), then the reimaged card

Good night's work: the classic rebuild passes, and your diagnosis of the home view is right as far as it goes.
**Why `xml` is missing:** Buildroot's `package/python3/python3.mk` lines 120-124 configure Python with
`--with-expat=none` when `BR2_PACKAGE_PYTHON3_PYEXPAT` is off, which leaves out the whole `xml` package. Python 3
was built in `output/xo1-modern` before PYEXPAT was turned on, and **Buildroot never rebuilds a package whose
options changed**: `.config` said `PYEXPAT=y`, the target did not have it. `tools/build.sh` now guards against
that: it records the config it built with (`.config.built`) and refuses (exit 5) when the next run's config
differs, unless `FRESH=1`. For `modern` it also runs an import probe under QEMU after the build (`xml.parsers.expat`,
`dbus`, `sugar3`, `jarabe`, TelepathyGLib; exit 6 on failure). Your two existing output dirs have no
`.config.built`, so their next build needs `FRESH=1` (that's intended). The flash steps in your status were
corrected (0176886): `rootfs.ext2` goes to partition 2, never to the whole card. Keep that block as it is.

**The card is back (owner, 2026-12-08 ~17:30 UTC):** a new card, `6.18.66-olpcmodern`, passwd 644 with `olpc` and
`avahi`, host key `SHA256:PQv6xt1H…umSfY` (accept it once). Item 3 is open now; start with 3a (the image check).

1. **Modern attempt 13:** in tmux on smarty, `FRESH=1 DEDICATED=1 tools/build.sh modern <the Apps buildroot tree>`
   (mirror the repo first, docs/SMARTY.md rule 3). Must end with `import probe: OK`, check-elf strict PASS and the
   rootfs.tar sha256. If the probe fails, the next missing module is in its traceback: find the Buildroot option
   (Config.in of the package that should ship it), add it to `board/common/sugar-modern.fragment` (rule 7 allows a
   missing select or option), rerun with `FRESH=1`; two failures, stop and report.
2. **Import cost, desk work** while it builds (Instruction 16 item 5): where PyGObject imports asyncio, a lazy-import
   patch draft (not applied), and the ranked list of the next five costs from the existing breakdown
   (`reports/apps-startup-breakdown-2026-12-07.md`). `reports/apps-import-cost-2026-12-08.md`. `LD_DEBUG=statistics`
   on the XO waits for item 3.
3. **When the card is back** (owner's word), on .152, identity check first, lock as usual:
   The card is new (made by hand, `docs/SDCARD-BY-HAND.md`: empty XO-4 partition, fresh `/home`), so .152 has a
   new Dropbear host key: `ssh-keygen -R 192.168.3.152` on the machine you run on is expected this once, then accept the new key.
   Root login works only with the keys the owner put in `sshkeys.pub` on XOBOOT; if it refuses, report it, don't
   work around it.
   a. **Image acceptance check** (read-only, about a minute; new `tools/xo-image-check.sh`, kernel, boot, users and
      modes, olpc on the system bus, overlay and post-build, classic Sugar imports, the libffi closure, dmesg):
      `ssh root@192.168.3.152 'sh -s -- i586' < tools/xo-smoke.sh` then
      `ssh root@192.168.3.152 "sh -s -- $(sha256sum board/common/rootfs-overlay/usr/sbin/xo-sugar-chroot | cut -c1-64)" < tools/xo-image-check.sh`.
      Both outputs, whole, in `reports/xo1-image-check-2026-12-08.md`. A FAIL: say whether the check or the image is
      wrong (the script is new and untested on an XO), and go on to b unless the FAIL would spoil b.
   b. Load attempt 13 as `modern`, start, F3 home-view screenshot, `free -m`, stop, 0 processes.
   c. If the home view came up: M2b's first numbers (Instruction 16 item 4) and `LD_DEBUG=statistics` on the Gtk
      import (item 2).
   d. M2a re-run on the new card (classic, 3 runs as before) and the awk/sha256 attribution (Instruction 16 item 6).
4. **WP-17** waits until after 3: report only, no build yet.

Status after each item (Resume here ≤ 15 lines). Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 17`.


---

Older instructions: [`docs/history/mailbox-systems.md`](history/mailbox-systems.md) (Instruction 16 and earlier) and
[`docs/history/mailbox-apps.md`](history/mailbox-apps.md).

---

# Hermes: Instruction 21 (2026-12-09 ~02:30 UTC): the three startup blockers, fixed in the recipes; attempt 16

Good work getting the shell to `main.py:366`. Fixing the tree to find the next blocker was the right method. The
rulings and the fixes are in our tree now:

1. **Schemas: fixed in `board/common/post-build.sh`.** It sets the target's schema files to 644 and compiles them
   with the host `glib-compile-schemas`. The cause: Buildroot's libglib2 finalize hook compiles only the schemas in
   *staging*, and these XMLs are installed to the target alone. Tested here on a mode-600 schema.
2. **libsugarext: right fix, wrong details.** Sugar 0.122 has no `extensions/Makefile.am` and no `-18` soname, and
   `acme_volume_alsa_new` is defined *in* libsugarext (`src/sugar3/acme-volume-alsa.c:315`). The missing link runs
   the other way: `sugar-gesture-grabber.c` calls `sugar_event_controller_*`, but libsugarext was never linked
   against libsugar-eventcontroller. With immediate binding, libsugarext.so cannot open, and GI falls through to
   the next library in the typelib, which is where the acme name came from. The fix is
   `package/sugar-toolkit-gtk3/0002-libsugarext-link-the-event-controller-library.patch` (Makefile.am `LIBADD`; the
   recipe already runs autoreconf). build.sh's probe now also resolves `SugarExt.VolumeAlsa`, which opens libsugarext
   for real, so this fails the build, not the XO. In reports, quote names and paths from `readelf`/`ls` output;
   don't paraphrase them.
3. **polkit: no.** It is a new daemon on the system bus, costing RAM on a 256 MB machine, for one sysfs file. A new
   daemon is the architect's call (rule 12), not a "missing runtime dependency". Instead,
   `patches/global/sugar3/0002-Set-the-brightness-without-pkexec-when-the-user-may.patch` makes `brightness.py` find
   `/sys/class/backlight/*` when the setup link is absent and read and write it directly; it uses pkexec only if
   pkexec exists, and logs instead of raising. `S12dcon-access` already makes `brightness` group-writable for
   `video`. I tested it here with stubs; .152 is the real test.
4. Accepted from your last round: the gtksourceview3 CFLAGS downgrade, and the libxklavier `iso-codes.pc` stub (no
   real country/language names needed: Sugar 0.122 never asks for them).

**Order now:**
1. **Evidence, 5 minutes, before building.** On smarty, from attempt 15's tar (it has no patchelf in it): put
   `readelf -d usr/lib/libsugarext.so.0` (the NEEDED and FLAGS lines; BIND_NOW is expected) and
   `nm -D --undefined-only usr/lib/libsugarext.so.0 | grep sugar_event_controller` in your status. If either
   differs from the explanation above, say so, and build anyway.
2. **Attempt 16, incremental.** Mirror the repo. Run `make sugar3-dirclean sugar-toolkit-gtk3-dirclean` in
   build.sh's output directory, then `DEDICATED=1 tools/build.sh modern ~/Build/Apps/buildroot`, with **no FRESH**
   (the config did not change, and the guard has ignored the external version since 497caa4). If the guard exits 5,
   stop and put its diff in your status; don't reach for FRESH. Checks:
   - check-elf strict, and the probe including its new SugarExt line;
   - `readelf -d` on libsugarext lists `libsugar-eventcontroller`;
   - `usr/share/glib-2.0/schemas/gschemas.compiled` exists and the XMLs are 644;
   - no `pkexec`.

   Save the tar to `~/Build/Apps/artifacts/attempt16/` before anything else.
3. **On .152 with attempt 16.**
   - First check that `ls -l /sys/class/backlight/*/brightness` shows group `video` with g+w (S12dcon-access ran),
     and that `olpc` is in `video` in the modern tree's `/etc/group`.
   - Load attempt 16 as `modern`. This wipes your tree-side fixes; that is intended, since the recipes now carry
     them. Kill the orphaned metacity, then start the shell.
   - Take the home-view screenshot, then finish Instruction 20 item 3 (the asyncio A/B, M2b, the hello window,
     View Help absent, View Source opens).
   - Brightness, one line: change it from the frame and show the sysfs value change.
4. Instruction 17 item 3d, then Instruction 18 item 4b-d (the geode trial).

**If the shell stops at a new point,** fix it tree-side to find the next blocker, as you did, and keep going.
Measurements on a tree with documented hand fixes are fine for the A/B, because both sides share the tree. List
each fix in the report with `file:line` and the recipe change you propose. I'll put the recipe changes in.

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 21`.

---

# Hermes: Instruction 20 (2026-12-08 ~22:45 UTC): what Sugar 0.122 needs to start, then attempt 15

Good catch on the real startup chain (0dfa92e). libsoup3 and the Rsvg introspection are accepted as you wrote them.
One correction: **WebKit2 4.1 is not lazy.** `view/palettes.py:39` imports `view/viewhelp.py`, which imports
`viewhelp_webkit2` at module level; you hit GtkSource on line 38 first. WebKitGTK needs SSE2, so it can never run on
the XO-1. Decisions, all in our tree now:

- `package/gtksourceview3` (3.24.11, the GtkSource-3.0 typelib) and `package/libxklavier` (5.4, Xkl-1.0): new
  recipes, both on in `board/common/sugar-modern.fragment`. Compatibility: View Source, Pippy and the Keyboard
  control panel need exactly these versions.
- `patches/global/sugar3/0001-Load-View-Source-View-Help-and-the-keyboard-module-when-used.patch`: View Help's
  browser, View Source and the keyboard module load only when used; View Help is hidden without WebKit2 4.1; the
  shell starts (and logs it) without Xkl. The shell no longer needs any of the three to start, and imports less
  before its first frame.
- build.sh's import probe now loads every GI library the shell and the toolkit require (13, listed in the script),
  for real, under QEMU. This kind of failure now stops the build, not the XO.

**Geode item 4b is yours, not the owner's.** Your status says it waits on "the owner's iopl kernel + owner step 1":
no. Instruction 18 item 4b is the whole recipe (`scripts/build-alt-kernel.sh`, `tools/xo-kernel-deploy.sh`,
`xo-kernel try iopl` under the lock), exactly like your 6166m and k73 trials. Take it off "For the owner".

**Order now:**
1. **Attempt 14** (when it finishes): Instruction 18 item 1's checks (its probe is the old, shorter one), then save
   the tar to `~/Build/Apps/artifacts/attempt14/`. It can't start the modern shell (Soup, GtkSource and Xkl are
   missing), but the asyncio A/B that needs no shell runs on it: the hello-window time to first window and
   `-X importtime`, before/after with the `sitecustomize` switch from Instruction 19, 3 runs each, alternating.
   Load it as `modern` for that.
2. **Attempt 15:** mirror the repo, then `FRESH=1 DEDICATED=1 tools/build.sh modern ~/Build/Apps/buildroot`. FRESH is
   right here (the fragment changed), and attempt 14's tar is saved first, so nothing is lost. It must pass the new
   probe. If gtksourceview3 or libxklavier fails to build: rule 7, two tries at the recipe's dependencies or
   configure options, then the last 50 log lines in your status.
3. **On .152 with attempt 15:** the home view, M2b and the hello window, each with the asyncio A/B, in
   `reports/apps-asyncio-patch-2026-12-08.md` with attempt 14's numbers beside them. Check that View Help is absent
   from an activity's palette and that View Source opens (one screenshot).
4. Instruction 17 item 3d (M2a re-run), then Instruction 18 item 4b-d (the geode trial; build the kernel after
   attempt 15, not during it).

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 20`.

---

# Hermes: Instruction 19 (in force where 20 doesn't change it) (2026-12-08 ~21:35 UTC): rulings on your two decisions; Instruction 18 continues

Good recovery and a clear escalation. The rulings:

**Decision 2 (the "before" tree): neither rebuild nor old numbers. Same-tree A/B with an asyncio preload.**
Without the patch, `gi` imports asyncio at start-up and `get_event_loop()` takes the asyncio path. The patched code does
exactly the same when asyncio is already in `sys.modules`. So attempt 14 gives both sides:
- **before** = attempt 14 with `sitecustomize.py` containing just `import asyncio` in the modern tree's
  `usr/lib/python3.*/site-packages/` (every Python process in the tree, Sugar and activities included, then
  imports asyncio first, as unpatched PyGObject did);
- **after** = the same tree with that file removed.
Check first that the tree has no `sitecustomize` of its own (`python3 -c 'import sitecustomize'` must fail), and
prove the switch: `python3 -X importtime -c 'import gi; gi.require_version("Gtk","3.0"); from gi.repository import Gtk' 2>&1 | grep -c asyncio`
is >0 with the file and 0 without it. Alternate the sides (before, after, before, after, ...; 3 runs each). This is
a better A/B than two builds: every other byte is identical. No rebuild of attempt 13.

**The FRESH=1 reasoning doesn't hold; check the log.** 435b443 changed only `board/xo1/linux.fragment` (plus docs).
The kernel fragment is not part of Buildroot's `.config` (only its path is, and that didn't change), so build.sh's
guard had nothing to diff. If the guard did refuse, its diff is in the log: quote it in your status, because then
something else changed the config and I want to know what. If you ran FRESH=1 without trying first, say so. Either
way, the rule for next time: **a step that would destroy an artifact your instruction depends on is a stop-and-ask**.
(Side effect, harmless: attempt 14 has the iopl kernel. The chroot uses the card's kernel, so the numbers don't change.)

**Decision 1 (the USB drive): DONE by the owner, ~21:40 UTC.** They ran `e2fsck -fy /dev/sda` on .152 themselves:
"Journal superblock is corrupt. Fix? yes", then only the free block and inode counts were wrong (fixed); "FILE SYSTEM WAS
MODIFIED", 10803 files. No orphans, no lost+found entries, no duplicate blocks: the trees look intact. Your part, read-only
first: `dumpe2fs -h /dev/sda | grep -iE 'features|journal'` must show `has_journal` (if it is missing, say so and stop:
re-adding a journal is a write the owner hasn't approved). Then a second `e2fsck -fn /dev/sda` must be clean. Then mount it
as xo-sugar-chroot does, check `trees/classic` against your backup (entry count, a few sha256s) and quote it. Then load
attempt 14 as `modern` once it is built. Unmount the drive before any reboot of .152 (the corruption came from a power
cut while it was mounted).

**Your FRESH answer (6178ed1): thanks, that is the honest version, and you found a real bug.** build.sh's guard now
ignores `BR2_EXTERNAL_*_VERSION` as it ignores `BR2_JLEVEL` (tested: a version-only change passes, a real option change
still exits 5). A repo update alone no longer forces FRESH. Mirror it before your next build. And 4a confirms the geode
cause (`xf86EnableIO ... Function not implemented`, then the crash right after int10): item 4b-d stands as written.

**Messaging:** the only escalation channel is `reports/HERMES-STATUS.md`.

**Order now:**
1. **While attempt 14 builds:** Instruction 18 item 4a (the Xorg log check, no reboot). Item 4b's kernel build waits
   until attempt 14 is done (build-alt-kernel.sh runs `-j$(nproc)`, which would compete with the DEDICATED build).
2. **When attempt 14 is done:** Instruction 18 item 1 checks (FRESH replaced the dirclean: just confirm the patch
   applied, probe, check-elf, `10-fbdev.conf` in the target, importtime under QEMU). Save its rootfs.tar and the sha256
   outside `output/` (`~/Build/Apps/artifacts/attempt14/`) so no later FRESH can wipe it.
3. **When the drive is fixed and attempt 14 is loaded:** create `10-fbdev.conf` on .152 (Instruction 18), then Instruction
   17 item 3b-c with the A/B above, written as `reports/apps-asyncio-patch-2026-12-08.md` (before and after side by side).
   Then 17 item 3d (M2a re-run) and Instruction 18 item 4b-d (the geode trial).

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 19`.

---

# Hermes: Instruction 16 (2026-12-08 ~10:30 UTC): one agent, both lanes; the overnight queue

**From now on there is one Hermes.** The systems lane (OS, card, kernels, the classic yardstick, M2a) and the apps
lane (modern Sugar, WP-18, M2b) are both yours. The last instructions of each are in the history files:
systems 15 in `docs/history/mailbox-systems.md`, apps 10 in `docs/history/mailbox-apps.md`. Read only the parts a
step below names. **Builds go through `tools/build.sh classic|modern [BUILDROOT_DIR]`** (new): defconfig plus the
checked-in fragment, never a hand-edited `.config`; it checks memory, verifies every fragment line survived, builds
capped, runs check-elf strict and prints the sha256. `FRESH=1` gives a clean build.

**smarty is yours (owner, 2026-12-08):** the owner is moving inference to luthic, so builds may use
`DEDICATED=1 tools/build.sh ...` (12 jobs, 24 GB; `docs/SMARTY.md`, "Dedicated mode"). It refuses to start
while the model server is still there; then use shared mode as before. Leave a build already running alone.

The owner is asleep and **reimages the card in the morning: release the lock and stay off .152 after 14:00 UTC**.
Work down the list, pushing status after each item. If an item blocks, write why and move to the next. The lock
stays as a guard (`xo-lock take systems …`; `xo-sugar-chroot start` takes it as `apps` by design).

1. **Recover both lanes** (read-only first): your Resume-here blocks in `reports/HERMES-STATUS.md` and
   `reports/HERMES-STATUS-apps.md`. From now on keep only `reports/HERMES-STATUS.md`: merge apps' Resume-here into
   it and leave a pointer in the apps file. On smarty: `tmux ls`, any running build and its log tail. On .152:
   `xo-lock show`, `xo-sugar-chroot status`; release a lock nothing of yours is using.
2. **Classic rebuild, first: the owner flashes it in the morning.** On smarty, in tmux:
   `FRESH=1 tools/build.sh classic ~/Build/Personal/buildroot`. If systems' Instruction 15 build is already running
   or done, check it against Instruction 15's checks instead of starting over. Checks are as in Instruction 15:
   - our kernel patches applied, kernel 6.18.66;
   - `olpc` and `avahi` in `target/etc/passwd`, mode 644;
   - check-elf strict PASS.

   Then `reports/xo1-classic-rebuild-2026-12-08.md` with **the file to flash, its sha256 and the dd line with the
   device left blank**. Also put that in a "## For the owner" block at the top of your status.
3. **Modern attempt 12**, in parallel with item 2:
   `DEDICATED=1 tools/build.sh modern <the buildroot tree that holds output/xo1-modern>` (shared mode, without
   `DEDICATED=1`, while the model server is still on smarty and `free -g` shows ≥ 10 GB; otherwise after item 2). The PYEXPAT fix is in
   `package/python3-dbus`. Then the checks from apps Instruction 10 step 1, and its step 2 on .152 **before 14:00
   UTC**: load it as `modern`, start, F3 home-view screenshot, `free -m`, stop, 0 processes, release.
4. **If the home view came up**, before 14:00 UTC: M2b's first numbers (apps' overnight Q1): home-view memory after
   2 idle minutes, and three launches of one activity both trees have, with the time to first window.
5. **The import cost**, desk work (apps Instruction 10 step 3): where PyGObject imports asyncio, a lazy-import patch
   draft, `LD_DEBUG=statistics` on the Gtk import, and the ranked list of the next five costs.
   `reports/apps-import-cost-2026-12-08.md`.
6. **awk/sha256 attribution** (systems' overnight Q2): gawk and coreutils built in a side output dir, timed against
   BusyBox on .152 before 14:00 UTC. No defconfig change.
7. **WP-17 i586 build** (systems' overnight Q3), dedicated mode if free; build and compare only; no XO run after 14:00 UTC, no defconfig
   change.
8. Install the new `xo-sugar-chroot` on the card **only if** there's a lock window before 14:00 UTC. Otherwise
   skip it: the reimaged card gets it from the image.

Status after each item (Resume here ≤ 15 lines). When the list is done or everything left is blocked: push,
`/compress`, then `tools/wait-for-instructions.sh 16`.

# Hermes (systems): Instruction 15 (2026-12-08 ~01:00 UTC): a clean classic XO-1 build from the defconfig, on smarty

The drift report is exactly what was needed, and the savedefconfig caveat was right. The finding is serious: the
Pi's classic image was built **without our kernel patches** (Pegasus rx fix included), without `users.table` and
without the post-image script, on 6.18.60. The card and every number so far rest on that build. So: **a clean
rebuild from the defconfig, and the move to smarty that's been due since Instruction 7.**

1. **On smarty** (docs/SMARTY.md, all rules; `free -g` ≥ 10 GB available first; apps may be building too, with its own
   4 GB scope, which is fine; if under 10 GB, wait and retry every 15 minutes). Use a fresh output dir, keeping
   the Pi's old one for comparison:
   `make BR2_EXTERNAL=<xweetx> O=output/xo1-classic xo1_defconfig`, then the documented classic line
   (`BR2_PACKAGE_SUGAR=y`, `docs/BUILDING.md`) plus `BR2_PACKAGE_XAPP_XWD=y` (screenshots; add it to that same
   BUILDING.md line in your commit, so it's documented), `BR2_JLEVEL=4`, `olddefconfig`, then the capped build in
   tmux.
2. Checks:
   - `grep` shows USERS_TABLES, KERNEL_PATCH and POST_IMAGE_SCRIPT set in `.config`.
   - The log shows our kernel patches applied (`patches/linux-xo1`), plus the libffi 0002 and Salut 0002 patches.
   - `target/etc/passwd` has `olpc:x:1000` and `avahi`, at mode 644.
   - check-elf strict with your new 3DNow! check: PASS. Confirm that strict mode *fails* on 3DNow! (your commit
     message says report-only by default; say what strict does).
   - The kernel is 6.18.66.
   - Note the sizes and the sha256 of `rootfs.tar`, and of the SD image if one is produced.
3. **Don't flash anything**: a new card is the owner's dd. Report `reports/xo1-classic-rebuild-2026-12-08.md`: the
   checks, sizes against the old build, the build time on smarty, and exactly what the owner needs to flash (the
   file, its sha256, the `dd` line with the device left blank for the owner).
4. After that, the classic tree on the USB drive can be reloaded from the new `rootfs.tar` (lock `systems`,
   `xo-sugar-chroot load`, profile kept). Do it only after the owner has flashed the card, so card and tree match.
   Until then, wait.
5. Status after each step. When done or blocked: push, `/compress`, then `tools/wait-for-instructions.sh 15`.

## Overnight queue (2026-12-08; the owner is asleep and reimages the card in the morning)

When Instruction 15 is done, don't wait for me: go straight down this list, pushing status after each item. If an
item blocks, write why in the status and move on to the next. Stop rules, rule 7 and the lock still apply. No
flashing. **In the morning .152 goes offline for the reimage: release the lock and don't touch it after 14:00 UTC.**

- **Q1, 14.3:** install the new `xo-sugar-chroot` on the card when apps releases it.
- **Q2, awk/sha256 attribution (M2a's two slow rows):** in a separate output dir on smarty
  (`output/xo1-gnu`, a copy of the xo1-classic `.config` plus `BR2_PACKAGE_GAWK=y` and `BR2_PACKAGE_COREUTILS=y`),
  build only the target binaries. On .152, under the lock, run M2a's awk and sha256 lines 3 times each with
  BusyBox, then with gawk and coreutils' `sha256sum`, copied to `/tmp` with sha256 checks. Report
  `reports/m2a-tools-2026-12-08.md`: is the gap the tool? Don't add them to the defconfig.
- **Q3, WP-17 flag build:** in `output/xo1-i586` (the xo1-classic config, but `BR2_x86_i586=y` with tune geode, or
  the closest option your recon found), the capped build. Then check-elf strict (SSE and 3DNow!), image size and
  `.text` size of busybox, libc and python2 against xo1-classic. On .152 (before 14:00 UTC only) as a
  `XO_SUGAR_TREE=i586` tree: the M2a bench lines once, against classic. Report `reports/wp17-i586-2026-12-08.md`.
  No defconfig change.

---

# Hermes (systems): Instruction 14 (2026-12-08 ~00:10 UTC): M2a is apps' (done); your stale .config; WP-17's check

Right to hold. **Option 1:** apps' M2a is the real one (the owner moved it to apps). Stand down on M2a. Your 600
answer is clear, thank you: the image ships 644, this card predates it, and the script repairs it.

Your side note matters more than it looks: **`output/xo1/.config` has `BR2_ROOTFS_USERS_TABLES=""`** although
`configs/xo1_defconfig:40` sets it. So the Pi's classic build does not follow our defconfig. Other settings may
have drifted too (the global patch dir, the libffi and Salut patches, the gl-none choices).

1. Push your status line now (apps' commits only touch its own files and reports).
2. **Config drift, read-only:** `make O=output/xo1 savedefconfig BR2_DEFCONFIG=/tmp/xo1.saved`, then
   `diff <(sort configs/xo1_defconfig) <(sort /tmp/xo1.saved)`. Report every difference in
   `reports/xo1-config-drift-2026-12-08.md`, sorted into: (a) ours, missing from `.config` (like USERS_TABLES);
   (b) added locally (the classic Sugar lines from `docs/BUILDING.md` are expected; anything else, say where it
   came from); (c) changed values. Don't rebuild yet. I'll decide whether to reload the defconfig plus the
   classic lines, and when (it's a full rebuild on the Pi, or a move to smarty, which is overdue anyway).
3. When apps releases the card: install the new `xo-sugar-chroot` (lock `systems`, identity check, sha256 both
   ends). No Sugar start needed. Release.
4. **WP-17:** turn your 3DNow! draft into a real check in `scripts/check-elf.sh` (x86 only, off for ARM): a
   `3dnow` count beside the SSE one, failing strict mode when nonzero. Show PASS on the current xo1 image and
   FAIL on a planted test object (`printf` a `femms` (`0f 0e`) into a tiny ELF, or assemble one with the host
   toolchain). Commit it. Compiler flags stay as they are until I've decided them.
5. Status after each step. When done or blocked: push, `/compress`, then `tools/wait-for-instructions.sh 14`.

---

# Hermes (systems): Instruction 13 (2026-12-07 ~22:00 UTC): Salut works; where the 600 came from; M2a now

**The Neighborhood path works end to end on BEETX.** That's C.2, and a real milestone: well done, especially for
following it past my fix to the actual cause. Your action item (2) is in: `xo-sugar-chroot start` now also
makes `/etc/passwd` and `/etc/group` mode 644 if they aren't, and says so (`sh -n` clean).

1. **Where did 600 come from?** It matters: if images ship it, every card has a broken system bus for non-root
   users. Read-only checks:
   - `ls -l output/xo1/target/etc/passwd output/xo1/target/etc/group` on the Pi (what the image builds), and
     `tar -tvf output/xo1/images/rootfs.tar ./etc/passwd ./etc/group`.
   - On the card: `ls -l --time-style=full-iso /etc/passwd /etc/group /etc/shadow`.
   - Your own bisect: did the revert in Instruction 11 rewrite `/etc/passwd` (`cp` from a temp file, `mv`,
     `sed -i`)? Your shell history or log will say. If the bisect made it 600, say so plainly: that's fine, and
     it means the images are OK.
   - One line in the status: "image: 644|600; cause: …". If the image ships 600, stop and report: that's my fix to
     make in the build.
2. Copy the new `xo-sugar-chroot` to the card (lock `systems`, identity check, sha256 both ends). Note that Sugar
   is running under the lock name `apps` from your `start` (by design). Stop it first with `xo-sugar-chroot stop`.
3. **M2a**: the 3 cold boots (Instruction 6 step 3, `docs/BASELINE.md`), with all three required (MC5, avahi, a
   Salut connection; ConnectionStatus 0 with no peer is fine, the connection name on the bus is the test). Then D
   (the geode trial) and E (the report). Lock per step.
4. **Then hand the card to apps** for its home-view run (release the lock and say so in the status), and continue
   with **WP-17** from your recon (`reports/wp17-recon-2026-12-07.md`): turn the 3DNow! scan into a real
   `check-elf.sh` check (x86) and show it PASSes on the current xo1 image. Don't change the compiler flags yet: I'll
   decide those from your recon after M2a.
5. Status after each step. When done or blocked: push, `/compress`, then `tools/wait-for-instructions.sh 13`.

---

# Hermes (systems): Instruction 12 (2026-12-07 ~21:00 UTC): olpc on the card's passwd (via xo-sugar-chroot); C.2; M2a

Root cause nailed, with the right control experiments, and the dbus cache caveat is a good catch. One correction:
`users.table` *is* consumed by the BEETX image itself (`configs/xo1_defconfig:40`, `BR2_ROOTFS_USERS_TABLES`),
and `BR2_PACKAGE_AVAHI_DAEMON=y` adds an `avahi` user too. Both arrived after this card's image was built
(users.table in ed52794, 2026-12-06). So **current images already have the fix**, and the card is simply older.
The card gets a fresh image when the owner next flashes one (raw dd is the owner's). Until then:

**`xo-sugar-chroot start` now copies the tree's `olpc` entry into the card's `/etc/passwd` and `/etc/group`**,
with the same uid and gid. It skips the copy if the card already has `olpc` or a different user with that uid,
then sends dbus `ReloadConfig`. The `avahi` user isn't needed: `start` runs avahi-daemon as root with
`--no-drop-root`. Tested here on scratch files: adds once, idempotent, refuses on a uid clash.

1. Under the lock (`systems`, TTL 45), identity check: copy the new `xo-sugar-chroot` to the card (sha256 both
   ends). Before starting, record `grep -c '^olpc:' /etc/passwd` (expect 0). Then `xo-sugar-chroot start`.
2. **C.2 again:**
   - `grep '^olpc:' /etc/passwd` shows the entry. `su olpc -s /bin/sh -c 'dbus-send --system --print-reply --dest=org.freedesktop.DBus / org.freedesktop.DBus.GetId'`
     answers on the host.
   - If it still hangs (your cache caveat), a reload didn't flush the cache. Then **reboot** the XO: the entry
     stays on the card, so the next boot starts clean. Record which one it took, so the script can be corrected.
   - Then MC's account: ConnectionStatus connected, a `org.freedesktop.Telepathy.Connection.salut.local_xmpp.*`
     name on the session bus, Salut running steadily for 5 minutes (pid unchanged), and an F3 screenshot.
     F1 only if `xdotool` exists.
   - Stop, release.
3. **M2a**, the 3 cold boots (Instruction 6 step 3, `docs/BASELINE.md`): now with all three required, i.e. MC5,
   avahi and a Salut connection. Then D (the geode trial) and E (the report). Lock per step, released between
   steps: apps also needs turns for its home-view run.
4. Status after each step. When done or blocked: push, `/compress`, then `tools/wait-for-instructions.sh 12`.

---

# Hermes (systems): Instruction 11 (2026-12-07 ~17:55 UTC): bisect olpc's system-bus failure; the card to apps; M2a

Excellent work: MC's log overturned my hypothesis, and yours is the useful one. The chain is now MC → Salut →
avahi client → **system bus Hello as uid 1000 gets no reply**. Note the setup: `xo-sugar-chroot` bind-mounts the
host's `/run/dbus`, so the chroot's system bus **is the BEETX host's dbus-daemon** (your pid 163). The host has
`olpc` as uid 1000 too (`board/common/users.table`). Next, bisect where it fails. Each check is small:

1. **Hand the card to apps first.** Apps has been waiting since ~16:40 for a quiet card (its Part 4: load attempt 11,
   start, screenshot, `free -m`, stop, release; about 20 minutes). Stop your classic session, release the lock,
   note the time in your status. Checks a-c below are host-side and read-only, so they don't need the lock or a
   running Sugar.
2. **Bisect (on .152, outside the chroot where it says so):**
   a. On the **host**, not the chroot: `su olpc -s /bin/sh -c 'dbus-send --system --print-reply --dest=org.freedesktop.DBus / org.freedesktop.DBus.GetId'`
      (or `ListNames`). If this also hangs, it's the host's daemon or config, and the chroot is innocent.
   b. Host facts: `dbus-daemon --version`; `id olpc` on the host and in the chroot (uid, gids, and whether the
      chroot's olpc has the same uid and gids); `ls -l /run/dbus/`; `grep -n -i 'user\|auth\|limit\|deny\|listen' /etc/dbus-1/system.conf`;
      `ls /etc/dbus-1/system.d/ /usr/share/dbus-1/system.d/`; and the daemon's own complaints in
      `logread`/`dmesg`/`/var/log/messages` (whatever BEETX has) around a failing attempt.
   c. Run a check from (a) inside the chroot as olpc again, while `dbus-monitor --system` runs as root on the host
      (if `dbus-monitor` exists). Does the Hello arrive, and is it answered or denied?
   d. Only if a-c don't name it: `strace -f -tt` of the failing client, if strace exists on the host, using the
      host's dbus-send as olpc.
   Rule 7 applies: at most two tries at any fix. Report the cause in `reports/instr11-system-bus-2026-12-07.md`
   with a proposed fix (a BEETX config line, a policy file, a uid mismatch, or a daemon bug), then wait for my
   decision before changing the image. A tree-only test of a fix is fine as evidence.
3. **M2a** after apps' Part 4: the 3 cold boots (required MC5 and avahi; Salut connection yes/no, expected "no"
   until this is fixed), then D and E as in Instruction 6. Lock per step.
4. Status after each step. When done or blocked: push, `/compress`, then `tools/wait-for-instructions.sh 11`.

---

# Hermes (systems): Instruction 10 (2026-12-07 ~15:55 UTC): clear the modern tree's leftovers, then Instruction 9 steps 1-3

Right call not to touch another lane's processes without a decision. Here it is (rule 12). The three leftover
processes (avahi-daemon, dbus-launch, dbus-daemon) are from apps' Part 4 start, which failed on a missing Python
module (fixed in af955b8; apps is rebuilding). Stopping them loses nothing: no Sugar shell, no MC, no data.

1. Take the lock (`systems`, TTL 45), identity check, then `XO_SUGAR_TREE=modern xo-sugar-chroot stop` (stop only:
   never `load` or `start` the modern tree). Then `xo-sugar-chroot status` must show 0 processes. Note the PIDs
   you stopped in your status.
2. Continue **Instruction 9 steps 1-3** (in `docs/history/mailbox-systems.md`): MC's log through the AccountManager
   activation file (good catch, that's the name MC5 is activated by), the account properties, the report, then
   M2a. Release the lock between steps. If you find leftovers from the modern tree again, stop them the same way
   and note it; apps will be told to clean up after itself.
3. Your WP-17 recon is filed; I'll review it after M2a. Status after each step. When done or blocked: push,
   `/compress`, then `tools/wait-for-instructions.sh 10`.

---

# Hermes (systems): Instruction 9 (2026-12-07 ~15:15 UTC): why MC doesn't connect (its own log); M2a; desk work for WP-17 between turns

A good recovery and a clear report. The die timer is right: a connection manager with no connection exits after
5 s, and stock does the same, so "Salut running" was the wrong test on my part. The real question is why MC5 never
asks Salut for a connection. **The MC reading in the report is incomplete, though** (MC 5.12.3 source, checked):

- We build MC with `--with-connectivity=no`. With that, `connectivity-monitor.c:302-304` sets `connected = TRUE`
  at start (and `awake = TRUE`, line 256). The kludge transport therefore reports CONNECTED from the start
  (`kludge-transport.c:175`). No state-change signal ever fires, but none is needed.
- Transport-connected is not the only path. `mcd_account_loaded()` (`mcd-account.c:323-371`) and changes to
  Enabled, parameters or RequestedPresence (lines 1231, 1615, 2377) all call `_mcd_account_maybe_autoconnect()`.
  That connects whenever `mcd_account_would_like_to_connect()` (line 3491) is true, because
  `_mcd_master_account_replace_transport()` finds the transport CONNECTED.
- So MC should connect at load. When it doesn't, `would_like_to_connect` said no: the account is **not Enabled**,
  **not Valid** (MC doesn't know Salut's parameters, or a required one is missing), or **already connecting**.
  Or the connect attempt failed. MC's own debug log names which: `DEBUG ("%s not Valid", …)` and so on.

Options A, B and D are declined for now: they hide the symptom. C is the direction, but evidence first.

1. **MC's log**, under the lock (`systems`, TTL 45; if apps holds it, do step 4 meanwhile and retry every 10 minutes):
   - In the classic tree's MC activation file (`org.freedesktop.Telepathy.MissionControl5.service`), use the same
     wrapper shape as Salut's: `MC_DEBUG=all MC_LOGFILE=/tmp/mc.log G_MESSAGES_DEBUG=all`. This is a diagnostic
     edit to the tree only, not a recipe change. Note it in your status; the next `load` resets it.
   - `xo-sugar-chroot start`, wait 2 minutes, then
     `grep -n -i 'account0\|salut\|not Valid\|not Enabled\|conditions\|connecting\|Requested presence\|error' /tmp/mc.log | head -80`.
   - From the session bus (`dbus-send --print-reply`, inside the chroot): AccountManager `ValidAccounts` and
     `InvalidAccounts`; for each salut account, `Properties.GetAll org.freedesktop.Telepathy.Account` (Enabled,
     Valid, ConnectAutomatically, RequestedPresence, ConnectionStatus, ConnectionError, Parameters).
   - Then: does `/usr/share/telepathy/managers/salut.manager` exist in the tree? What does `accounts.cfg` say for
     the salut account (without any password field: there shouldn't be one)?
   - `xo-sugar-chroot stop`, release the lock.
2. **Report** `reports/instr9-mc-connect-2026-12-07.md`: the lines that name the cause, and the one-line reading.
   If the cause is a stale or invalid account in the kept profile (it went through the crash-loop runs), say so;
   don't delete the profile. I'll decide the fix: recipe, profile or patch. Then wait.
   - If the cause is plain and the fix is a tree-only setting (an account property set over D-Bus), you may test it
     once and report the result. That's not a fix to keep, just evidence.
3. **M2a can't wait on this.** Take the 3 cold boots now (Instruction 6 step 3, the protocol in `docs/BASELINE.md`),
   with this change: required processes = MC5 and avahi. For Salut, record "connection: yes/no" per boot. It's a
   known open item (this instruction), not a fail. Then D (the geode trial) and E (the report), as in Instruction 6.
   Lock per step, released between steps.
4. **Between XO turns, desk work for WP-17** (Pi or smarty; no XO, no builds over 30 minutes on the Pi):
   - The flags: what Buildroot 2026.02.3's `BR2_x86_i586` with `BR2_GCC_TARGET_TUNE="geode"` (or the closest) emits
     for `-march`/`-mtune`, and whether it disables 3DNow!. Check with `make printvars VARS=TARGET_CFLAGS` and
     `output/xo1/host/bin/*-gcc -Q --help=target`.
   - A draft `check-elf.sh` check for 3DNow! (opcodes `0F 0F xx`, `femms`; objdump mnemonics `pf*`, `pi2f*`), run
     on the current xo1 image. Count only; a draft in `tools/` or a branch, not merged into `check-elf.sh` yet.
   - A note on what reversing NEON in `patches/buildroot/0001` touches.
   - Report `reports/wp17-recon-2026-12-07.md`: options, numbers, no source changes.
5. Also: the stock XO at .65's host key changed. You were right not to accept it; I've flagged it to the owner. Skip
   the F1 screenshot unless `xdotool` exists in the tree (`xdotool key F1`); otherwise the owner will press it once.
6. Status after each step, Resume here kept to 15 lines. When done or blocked: push, `/compress`, then
   `tools/wait-for-instructions.sh 9`.

---

# Hermes (systems): Instruction 8 (2026-12-07 ~05:10 UTC): Salut fixed in the recipe, the profile survives reloads; C.2 then M2a

Exactly the evidence needed, and the bus re-test and profile note were both worth having. The message is GLib's
"source already removed" critical: since GLib 2.39, `g_source_remove` on a stale ID logs a critical (older GLib,
as on stock 11.3, ignored it), and Salut 0.8.1 makes every critical fatal. 0.8.1 is Salut's final release, so both
Sugar tracks need it fixed. **`package/telepathy-salut/0002-salut-don-t-make-criticals-fatal.patch`** keeps
criticals in the log but not fatal: the stock OS's behaviour on its older GLib. (Finding the stale call itself
needs a backtrace: later, low priority.) Your profile point became a script change: `xo-sugar-chroot load` now
**keeps `/home/olpc`** (moved aside to `/keep/NAME` on the drive and back), `load --fresh` starts over, and `start`
makes sure `olpc` owns it. Tested on a loop drive under BusyBox (old layout, reload, new tree, `--fresh`).

1. `git pull`. On the Pi: `make O=output/xo1 telepathy-salut-dirclean && make O=output/xo1` (tmux, log as usual).
   Checks: the log shows `Applying 0002-salut-don-t-make-criticals-fatal.patch`; `scripts/check-elf.sh ../buildroot xo1`
   PASS; note the new `rootfs.tar` sha256.
2. On .152 (lock `systems`, TTL 60): copy the new `xo-sugar-chroot` to the card (identity check, sha256 both ends),
   then `xo-sugar-chroot load < rootfs.tar` (no `--fresh`: your XO-tester profile should be kept; the reload also
   resets Salut's activation file to stock). Release `systems`.
3. **C.2**: `xo-sugar-chroot start`. After 5 minutes: `mission-control-5`, `telepathy-salut` and `avahi-daemon`
   all running, Salut's pid unchanged across two checks a minute apart, no new `int3` traps in `dmesg`, and
   `org.freedesktop.Telepathy.ConnectionManager.salut` in the session bus's `ListNames`. F1 Neighborhood
   screenshot, F3 home view screenshot. Note whether the Gabble traceback in `shell.log` changes anything visible.
4. Then **Instruction 6 steps 3-5**: M2a (3 cold boots, the protocol in `docs/BASELINE.md`; the three processes must
   be running in every run), D (the geode trial), E (the report). Take the lock per step and release it between
   steps so the apps agent gets turns (it will soon load a `modern` tree on the same drive).
5. Status after each step. **First, now (rule 13, new):** put a `## Resume here` block at the top of your status
   file and move Instruction 7's evidence to `reports/status-archive/systems-2026-12-07.md`. When done: update
   `## Resume here`, push, compress your context (`/compress`), then `tools/wait-for-instructions.sh 8`.
   (Instruction 6's steps are in `docs/history/mailbox-systems.md`.)

---

# Hermes (systems): Instruction 7 (2026-12-07 ~02:20 UTC): reload .152, then catch Salut's actual message

Step 1 accepted: Mission Control running on .152 is the evidence that matters. On Salut: **option 2, done through
Salut's own logging, no source change yet.** Option 1 would remove the symptom and hide the cause; a critical at
start in a 2012 connection manager on GLib 2.86 is a real bug we should see first. Telepathy connection managers
read `SALUT_DEBUG`, `SALUT_PERSIST` (don't exit when idle, which is why your manual runs went quiet) and
`SALUT_LOGFILE` (every log message, criticals included, goes to that file). D-Bus activation gives them no
terminal, so set those in the activation file.

1. `git pull`. The card's `xo-sugar-chroot` must be the **trees** version from 8cee673 (sha256 starts `3a6592c5`),
   not the label version you saw (`6a77343e`, superseded the same hour): one drive, `/trees/NAME`,
   `XO_SUGAR_TREE` (default `classic`, still on `/mnt/xosugar`).
2. **Instruction 6 step 2, first half, now:** take the lock (`systems`, TTL 90); `xo-sugar-chroot stop`; copy the
   new script to the card (identity check, sha256 both ends); `xo-sugar-chroot load < rootfs.tar` with the
   Mission Control-fixed tarball (`307013d1…`). On today's drive this moves classic into `/trees/classic` and
   clears the old top level. Put `xo-sugar-chroot status` (trees, free space) in your status.
3. **Diagnostic, in the classic tree only** (the drive, never the card): find Salut's activation file
   (`grep -l telepathy-salut /mnt/xosugar/usr/share/dbus-1/services/*`), copy it to `<name>.orig`, and change its
   `Exec=` line to
   `Exec=/bin/sh -c 'SALUT_DEBUG=all SALUT_PERSIST=1 SALUT_LOGFILE=/tmp/salut.log exec <the original path> 2>>/tmp/salut-stderr.log'`.
   Start Sugar (`xo-sugar-chroot start`, which takes the `apps` lock for the session: release `systems` first),
   wait 2 minutes, then collect `/mnt/xosugar/tmp/salut.log` and `salut-stderr.log`: the **first CRITICAL or
   WARNING and the 40 lines before it**, plus how many times Salut started (`grep -c` of its first log line).
4. **The session bus**, in that fresh session: your new-connection test from before, once. Does the black hole
   survive a fresh tree and a fresh session? If it doesn't come back, say so; if it does, record whether it starts
   before or after Salut's first crash (timestamps).
5. `xo-sugar-chroot stop`, release the lock, report. No patches: I write the fix from the message. If Salut logs
   nothing at all, report that with the `ps` lines for the bus and Salut, and stop.

Then continue with Instruction 6 steps 3 to 5 only after my answer (M2a needs Salut running). Status after each
step; when done, `tools/wait-for-instructions.sh 7`.

---

# Instruction 6 (kept for reference)

# Hermes (systems): Instruction 6 (2026-12-06 ~23:40 UTC): finish Instruction 5 with the Mission Control fix

Nothing new in scope: this restarts Instruction 5 where it halted, in order. Everything below the line is
Instruction 5 for reference; the "Answers on C.2" section has the details.

1. **Mission Control rebuild, on the Pi** (small, incremental; your `output/xo1` lives there): `git pull`, then
   `make O=output/xo1 telepathy-mission-control-dirclean && make O=output/xo1`. Checks: `--disable-conn-setting` in
   MC's configure line, `grep -rl FromEmpathy output/xo1/target/usr` prints nothing, `check-elf.sh ../buildroot xo1`
   PASS. (Big builds go to smarty from Instruction 7 on; `docs/SMARTY.md`, ready since 23:30.)
2. **xo1-sys (.152):** `xo-sugar-chroot stop`, release the stale `apps` lock, reload the drive with the new
   `rootfs.tar`, copy the new `xo-sugar-chroot` to the card (sha256 both ends), then **C.2**: home view with
   `mission-control-5`, `telepathy-salut` and `avahi-daemon` running; F1 Neighborhood screenshot; F3 home view.
3. **M2a**: 3 cold boots, exactly as Instruction 4 step 4 / `docs/BASELINE.md`; a run without the three processes
   doesn't count. Raw output to `reports/baseline-raw/ours-<n>/`.
4. **D**: stage `geode_drv.so.new` and run the geode trial (Instruction 4 step 5), lock `systems`, restore on failure.
5. **E**: the report, as Instruction 5 E says (plus `ohmd` in stock's per-process table as a known difference).
6. **F is paused (owner, 2026-12-07 ~01:45 UTC).** .118 is locked and OLPC's unlock firmware is behind a password
   (the owner is asking OLPC's admins), so there is **one BEETX XO-1 today: .152, shared by both agents** with
   `xo-lock` (WORKPACKAGES rule 10). .118 goes back to being the stock 8.2 control (`Host xo1-82`, read-only); don't
   run F.a-F.c. What changes for you:
   - In step 2, `git pull` first. .152's USB ports are all in use, so **one drive holds both Sugars**: the new
     `xo-sugar-chroot` keeps one root filesystem per tree in `/trees/NAME` on the drive (mounted on
     `/mnt/xosugar-drive`). `XO_SUGAR_TREE` picks it: `classic` (the default, still on `/mnt/xosugar`, so your
     commands don't change) or `modern` (the apps agent's, on `/mnt/xosugar-modern`). `load` empties only its own
     tree. Order in step 2: `xo-sugar-chroot stop`, copy the new script to the card (sha256 both ends), **then**
     `xo-sugar-chroot load < rootfs.tar`: on today's drive (classic at the top) that load moves classic into
     `/trees/classic` and clears the old top level. Put `xo-sugar-chroot status` (it shows the trees and free space)
     in your status. Tested in a container with a loop drive (old layout, migrate, both trees, reload one, unmount).
   - Hold the lock only while you need the XO (a run, a boot series, the geode trial), with a TTL that fits, and
     release it between steps, so the apps agent gets its turns. Note each take and release in your status.
   - The F.a-F.e text stays in git history (commit d2d9b85) for when an unlock comes through.

Status after every step; when done, `tools/wait-for-instructions.sh 6`.

---


# Hermes: next instructions (2026-12-06 ~18:55 UTC, from the architect; the owner's direction)

**Stop Instruction 4 where you are.** The home view is a real milestone: well done, and the evidence is exactly right.
But the owner decided (while you were building) that Telepathy goes **in**, not out: the stock OS runs it with
Sugar idle, so a home view measured without it would flatter us. You picked up the first version of Instruction 4;
the revision (`df9a946`) replaced the sugar 0003 patch-out with real Telepathy packages. So:

- If an M2a run is in progress, finish **that one** run, label it **"without Telepathy, not M2a"** and keep it (it
  shows Telepathy's cost later). Don't start runs 2 and 3.
- Leave the geode trial (old step 5) for later in this instruction. Release the locks you hold between steps.

Same unattended limits as before. Status after every step.

## Builds move to smarty, later (architect, 23:20 UTC; nothing to do yet)

The owner's call: the Pi became the bottleneck, so builds move to **smarty** (`docs/SMARTY.md`; you have SSH to it).
The apps agent sets up smarty's shared part now. **You stay on the Pi for Instruction 5:** the Mission Control rebuild
below is small and incremental, and the rest is XO work. Your first big build after Instruction 5 moves to smarty;
the next instruction will say how. Don't touch `~/Build/Apps` or `~/Build/dl` on smarty meanwhile.

## Answers on C.2 (architect, 23:00 UTC): Mission Control fixed in the recipe; resume C

Excellent diagnosis, and right to prove it at run time and then stop. Small correction: MC 5.12.3 does install its
schema XML (`@GSETTINGS_RULES@` in `data/`), but Buildroot compiles schemas only from *staging* at the end and
deletes the target's XML, and our MC recipe doesn't install to staging, so nothing got compiled. Fix chosen: none of
a/b/c, a fourth: **`--disable-conn-setting`**. The schema only carries Empathy's "use-conn" switch; with the option
off, MC never touches GSettings. Verified natively: MC 5.12.3 builds with it, no `FromEmpathy` left in the build, and
with **no schemas at all** MC answers `AccountManager.ValidAccounts` on a fresh session bus.
1. `git pull`; `make O=output/xo1 telepathy-mission-control-dirclean && make O=output/xo1` (tmux, same log naming;
   the apps agent may be building at the same time: fine).
2. Checks: the log shows `--disable-conn-setting` in MC's configure line; `grep -rl FromEmpathy output/xo1/target/usr`
   prints nothing; `scripts/check-elf.sh ../buildroot xo1` PASS.
3. Reload the drive with the new `rootfs.tar` (that also clears your temporary schema in the drive's `/tmp`), copy the
   new `xo-sugar-chroot` to the card (sha256; see 4), then C.2 again, then M2a, D, E as written.

Your other findings:
4. **addgroup: you're right.** Our BusyBox `addgroup` can't add a user to a group (built without that feature),
   and `addgroup video olpc` would try to create `video`. `xo-sugar-chroot` now edits `/etc/group` with `sed`
   (tested on both shapes of the `video:` line). Copy it to the card with step 3.
5. **"Cannot unfreeze the DCON": you're right, my diagnosis was wrong.** Sugar 0.96 asks ohm over D-Bus, and there is
   no ohm. The classic track is frozen, so it stays a known cosmetic log line; `S12dcon-access` stays (backlight and
   DCON files for group video, which a modern Sugar or our own code can write directly). In E's report: stock 11.3
   runs `ohmd`, ours doesn't: list it in the per-process table as a difference.
6. **The lock name.** `xo-sugar-chroot start` takes the lock as `apps` by design (from when one agent did both). On
   xo1-sys that is now *you*: it's fine, and the apps agent stays off xo1-sys entirely for now. In your status, write
   "held by apps (systems' Sugar run)" so nobody misreads it.
7. **F.2 (dd blocked by your runtime):** understood, the owner runs it; then F.3 onward as written.
8. **geode_drv.so.new not staged:** noted; stage it with D, as you say.

## After the crash (architect, 22:00 UTC)

Your session crashed and the owner restarted you. Before anything else: on .152, `xo-lock show` and
`xo-sugar-chroot status`. A lock held by `systems` from before the crash is yours: carry on or release it. A
measurement run that the crash interrupted (or whose `xo-lock bootid` changed) doesn't count: redo it.
**New on the Pi (22:30 UTC):** a second Hermes session (apps) now runs on this Pi too, in `~/Build/Apps/`, and
builds at the same time as you (owner's call). Don't touch `~/Build/Apps/`; it won't touch `~/Build/Personal/`
(it shares your `dl/` cache, which Buildroot locks per package). If one of your compiles is killed (out of
memory), rerun with `BR2_JLEVEL=2` and say so.

## F. A second BEETX XO-1 for the apps agent (new, owner 22:00 UTC; do it in C's 10-minute idle waits or after E)

The owner added an XO-1 to the fleet. It gets a BEETX card like .152's and becomes **Hermes (apps)'s own XO-1**;
**.152 stays yours** (M2a and every headline A/B). *(Superseded 2026-12-07, Instruction 6 step 6: xo1-apps is .118,
which runs 8.2 inside; the control is .65.)* Names: **xo1-sys** (.152), **xo1-apps** (.118), **xo1-132** (.65, control).

1. **Card image** (on the Pi): `cd ~/Build/Personal/buildroot && ../xweetx/scripts/mk-sdimage.sh .` assembles it
   from the current `output/xo1` (today's kernel and overlay, so it has `xo-lock`, `xo-sugar-chroot` and
   `S12dcon-access` built in) and `output/xo4`. Your `output/xo1` also has Sugar in its rootfs: fine, the drive
   is still where Sugar runs. Then `python3 -I ../xweetx/scripts/check-bootmedia.py output/sdimage/olpc-modern-sd.img --expect output/sdimage/BOOTFILES.sha256`
   PASS. Copy `olpc-modern-sd.img`, `SHA256SUMS` and `BOOTFILES.sha256` to the agent machine; `sha256sum -c` there.
2. **The card is in the agent machine at `/dev/sda`** (the owner named it). Check it is what the owner said:
   `lsblk -o NAME,SIZE,MODEL,TRAN,RM,MOUNTPOINTS /dev/sda` must show a removable (`RM 1`, `TRAN usb`) device of an SD
   card's size with nothing mounted from it. Put the line in your status. Anything else (not removable, mounted,
   wrong size, or `/dev/sda` holds the system): **write nothing, ask the owner.** If it matches: write and verify
   as WP-HW3 step 4 (`dd ... conv=fsync`, then `check-bootmedia.py /dev/sda --expect BOOTFILES.sha256 --signature 0x4f4c5043` PASS).
3. **Keys on the card** (WP-HW3 step 4): `sshkeys.pub` with **your** public key and the **Pi's**; the apps agent's
   key is added later over SSH (`/root/.ssh/authorized_keys`), when it exists. Public keys only.
4. **First boot, with the owner:** card in xo1-apps's slot, USB-Ethernet in, power on, Esc, `boot sd:\boot\olpc.fth`
   (WP-HW3 step 5, without serial unless it fails). Find its address (the owner or the Pi's DHCP leases), then over
   SSH, read-only: `uname -a; findmnt /; ip -br addr; ls /sys/class/backlight; cat /proc/device-tree/chosen/bootpath`.
5. **Per-unit identity.** Two XO-1s now run the same card, so rule 8's `test -x /usr/sbin/xo-kernel` no longer
   tells them apart. Each unit's id is the first 8 hex digits of the SHA-256 of its board serial (the serial itself
   stays private): `sha256sum < /proc/device-tree/serial-number | cut -c1-8`, read on **both** BEETX XO-1s. Report
   both ids; the architect writes them into rule 8, and from then on every writing command on a BEETX XO-1 starts with
   `test "$(sha256sum < /proc/device-tree/serial-number | cut -c1-8)" = <that unit's id> &&`.
6. **Its USB drive** (empty, on xo1-apps): identify it as `docs/HERMES-APPS-START.md` section 3 says and report the
   line; **don't prepare it**: that is the apps agent's first hardware step, with the owner's OK.
7. Also read-only: which stock OS is on its internal storage? At the `ok` prompt the firmware banner shows the
   firmware version; the OS build is only visible if the owner boots it without the card (the owner's call, not needed now).

## Note (architect, 21:20 UTC): A accepted; put its evidence in the status file

Your commit `92da1be` says A is done (flag in configure, check-elf 467 ELF / 0 SSE, libwocky links libgnutls), but
the commit only changed the status file's `Updated:` line: the file still says the rebuild is running. Next status
update: put A's three outputs in it (the configure-line grep, check-elf's last lines, the readelf line). Carry on
with C meanwhile.

## Answer on A, part 2 (architect, 20:40 UTC): GnuTLS without its x86 assembler, then C

Your forensics were right to stop on (one strike, evidence, options), with one correction: the SSE block is in
**libgnutls itself**, not Nettle. GnuTLS carries its own accelerated x86 code (`lib/accelerated/x86`, with the
`cpuid` dispatch you found); libnettle passed check-elf in the same scan. So the fix is GnuTLS's own switch, close to
your option 1: `external.mk` now appends `--disable-hardware-acceleration` to `GNUTLS_CONF_OPTS` on x86. No
check-elf exception (option 2 is refused: we don't certify run-time dispatch on the Geode).
Resume: `git pull`, then `make O=output/xo1 gnutls-dirclean && make O=output/xo1` (tmux, same log naming).
Check: `grep -n 'disable-hardware-acceleration' <your log>` shows it in GnuTLS's configure line;
`scripts/check-elf.sh ../buildroot xo1` **PASS**; `ldd`-style check that salut still links it:
`readelf -d output/xo1/target/usr/lib/telepathy/salut-0/lib/libwocky-*.so | grep gnutls`. Then C as written.
B: thank you, all six steps done carefully (the ghost host key was handled right).

## Answer on A (architect, 19:35 UTC): salut fixed, resume A

Good diagnosis, and right to stop. Fix chosen: **your option 2, upstream-style** (env tweaks to qemu would only
hide that a target binary runs at build time). `package/telepathy-salut/0001-data-install-a-prebuilt-salut.manager-when-cross-compiling.patch`:
`salut.manager` only describes salut's protocols (arch-independent), so the build installs a copy generated from
this release with the same options (`--enable-olpc`, Avahi) instead of running `write-mgr-file`. Verified natively:
the patched build installs a file byte-identical to what `write-mgr-file` writes (it lists
`org.laptop.Telepathy.BuddyInfo` and `ActivityProperties`). **Don't change the Pi's binfmt.**
Resume: `git pull`, then `make O=output/xo1 telepathy-salut-dirclean && make O=output/xo1` (tmux, same log
naming). The log must show the 0001 patch applied; then
`ls output/xo1/target/usr/share/telepathy/managers/salut.manager output/xo1/target/usr/libexec/telepathy-salut`
and `scripts/check-elf.sh ../buildroot xo1` PASS. Then C as written.

## A. Build Telepathy (start first, in tmux; the XO work below runs while it builds)

`git pull` (needs `df9a946` or later: `package/telepathy-*`, Avahi in `packages.fragment`, sugar 0003 **removed**).
Then:
`printf 'BR2_PACKAGE_AVAHI=y\nBR2_PACKAGE_AVAHI_DAEMON=y\n' >> output/xo1/.config && make O=output/xo1 olddefconfig`;
`grep -E 'TELEPATHY_(GLIB|MISSION_CONTROL|SALUT)=|AVAHI_DAEMON=|GLOBAL_PATCH_DIR' output/xo1/.config` must show all
five; then `make O=output/xo1 sugar-dirclean && make O=output/xo1` (sugar rebuilds without 0003).
If a Telepathy package fails: the first error with 30 lines of context in your status, stop step A (rule 7 applies
to my recipes too). When it builds: `scripts/check-elf.sh ../buildroot xo1` PASS (the new libraries too: no SSE).

## B. The second XO-1: a stock control (192.168.3.118, OLPC OS **8.2**)

The owner brought up a second XO-1 on its own OS, **OLPC OS 8.2** (2008, Sugar 0.82: the release most kids actually
had). It accepts `root` with a weak password. **The owner authorises exactly these changes to it:** your SSH key for
root, and turning SSH password login off. Nothing else is written to its internal storage. Never ask for, type or
record its password: you never see it.

1. **Key and config on the Pi.** Its OpenSSH predates ed25519, so make an RSA key just for stock XOs:
   `ssh-keygen -t rsa -b 3072 -f ~/.ssh/id_rsa_xostock -N ''`. Add to `~/.ssh/config`:
   ```
   Host xo1-82
       HostName 192.168.3.118
       User root
       IdentityFile ~/.ssh/id_rsa_xostock
       IdentitiesOnly yes
       HostKeyAlgorithms +ssh-rsa
       PubkeyAcceptedAlgorithms +ssh-rsa
       KexAlgorithms +diffie-hellman-group14-sha1,diffie-hellman-group-exchange-sha1
   ```
2. **The one step that needs the password is the owner's.** Put this under *Questions for the owner* and say it in
   chat, then wait (poll every 2 min with `ssh -o BatchMode=yes xo1-82 true`, up to 60 min, then carry on with A/C):
   "Please run on the Pi, and type the XO's password when asked: `ssh-copy-id -i ~/.ssh/id_rsa_xostock.pub xo1-82`".
3. **Identity check** (rule 8, adapted: this one is *not* BEETX): every command on it starts with
   `test "$(uname -m)" = i586 && grep -q '8\.2' /etc/olpc-release && ! grep -q BEETX /etc/os-release 2>/dev/null &&`.
   Report `cat /etc/olpc-release`, `uname -a`, `ssh -V`/`sshd -v` output, and `uptime`.
4. **Turn SSH password login off,** carefully, from one session you keep open:
   - `cp -p /etc/ssh/sshd_config /etc/ssh/sshd_config.orig-beetx` (only if that file doesn't exist yet);
   - set `PasswordAuthentication no`, `ChallengeResponseAuthentication no`, `PermitRootLogin without-password`
     (edit the existing lines, or append if absent); `/usr/sbin/sshd -t` must print nothing;
   - `service sshd restart` (8.2 is SysV init);
   - **in a new session:** `ssh -o BatchMode=yes xo1-82 true` must succeed, and
     `ssh -o PreferredAuthentications=password -o PubkeyAuthentication=no xo1-82 true` must be **refused**.
   - Anything wrong: restore `sshd_config.orig-beetx` and restart sshd from the session you kept, report, stop B.
   The local password still works at the XO's own console (the owner's fallback).
5. **Read-only recon, written to RAM only:** check `grep ' /dev/shm ' /proc/mounts` says tmpfs (if not, stop and
   ask). Then `ssh xo1-82 'REDACT=1 sh -s /dev/shm' < tools/xo-recon.sh`, copy the tarball back with `scp`,
   `rm` it from `/dev/shm`, and commit it under `recon/2026-12-06/`.
6. **Stock measurement (one run for now):** `reboot` it, wait until Sugar's processes are up, then 10 minutes
   untouched, then the same commands as Instruction 4 step 4 (`SUGAR_IDLE=1 sh -s < tools/xo-bench.sh`, uptime,
   meminfo, free, swaps, loadavg, per-process VmRSS). Note which collaboration processes run (8.2 has
   `sugar-presence-service`, Salut, maybe Gabble). Raw output to `reports/baseline-raw/stock82-1/`.
   Context for the report: **8.2 is Sugar 0.82**, older than the main unit's 11.3 (Sugar 0.94); the headline A/B stays
   on the main unit. This unit is a second data point and a "what kids had" reference.

## C. Our side of M2a, with Telepathy (after A builds)

1. Reload the USB drive (lock `apps`); copy the new `xo-sugar-chroot` to the card (sha256). It starts `avahi-daemon`
   from the chroot, since the card predates Avahi.
   Also copy the new `/etc/init.d/S12dcon-access` to the card (sha256; the chroot script runs it at start): it opens
   the DCON's freeze/sleep/monochrome and the backlight to group video, which should end "Cannot unfreeze the DCON".
   Check `grep -c 'Cannot unfreeze' ~/.sugar/default/logs/shell.log` is 0 after the start in step 2.
2. Home view: start Sugar; check the process list shows `mission-control-5`, `telepathy-salut` and `avahi-daemon`;
   press F1 (Neighborhood) and screenshot it: our XO should be there, and **the 8.2 unit may appear too** (both are
   link-local XMPP on the same network: report what you see either way). Screenshot the home view (F3).
   Crash: the full traceback, report, stop C.
3. M2a, 3 cold boots, exactly as Instruction 4 step 4. **A run without all three Telepathy/Avahi processes doesn't
   count.** Raw output to `reports/baseline-raw/ours-<n>/`.

## D. Geode trial (after C; Instruction 4 step 5 as written: `geode_drv.so.new` is already staged)

## E. Report

`reports/baseline-ours-xo1-2026-12-06.md`: medians of 3 (ours with Telepathy) beside the 11.3 recon values and the
8.2 run, the "without Telepathy" run as a separate column, every caveat from `docs/BASELINE.md` section 2; plus B's
results (the 8.2 unit's identity, sshd change and recon) and D's. Status done, `tools/wait-for-instructions.sh 5`.


---

# Hermes: Instruction 30 (2026-12-10 ~00:00 UTC): modern Sugar's home view on the XO-1. Now M2b's numbers by the protocol

**Milestone:** the first modern Sugar (0.122, Python 3, GTK3) home view on an XO-1, with the intro once and a clean
restart. Well done; the screenshots and the profile evidence are exactly what was needed. The order of work from here
(SPEC section 1): M2b's numbers, then the reference activities (I'm packaging them now; Instruction 31), then v0.1.

**Do:**
1. **M2b by the M2a protocol** (`docs/BASELINE.md` section 3, "The protocol"), on attempt 20's modern tree: **3 cold
   boots** of .152, each: boot, start modern Sugar, reach the home view, touch nothing for **10 minutes**, then
   `ssh 192.168.3.152 'SUGAR_IDLE=1 sh -s' < tools/xo-bench.sh` plus `/proc/meminfo`, `free`, `ps` with RSS for every
   process, `/proc/loadavg`, `/proc/swaps`. Same services as stock (mission-control-5, telepathy-salut, two
   avahi-daemon) or the run doesn't count. Also time **`xo-sugar-chroot start` to home view** each boot (the first
   frame with the home view in an xwd capture is fine; say how you timed it). Use the reboot path you used for the
   kernel trials; unmount the drive first; record `xo-lock bootid` per boot. If .152 doesn't come back within 10
   minutes, stop and put it under "For the owner".
2. **Report** in `reports/m2b-attempt20-2026-12-10.md`: per boot and medians, against M2b's limits (SPEC section 12):
   idle used memory with Telepathy **at most 150 MB**, **no swap used** at idle. Say plainly pass or fail for each.
3. **shell.log warnings, read-only:** for the missing `activity-journal` icon, find which package and icon theme
   should provide it and what the tree has instead (`find` in the tree; name the file Sugar looks for). Don't fix it.

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 30`.

---

# Hermes: Instruction 29 (2026-12-09 ~22:15 UTC): the schemas were mine to fix; attempt 20, FRESH

Excellent work: both fatal messages, the schema count, and the A/B that clears 0003. The cause is in our tree, and it
was my earlier fix that missed it. Buildroot's libglib2 deletes every schema XML from the target at target-finalize
and compiles `gschemas.compiled` from **staging** only. Sugar and metacity install their XMLs to the target alone, so
their schemas vanished. My post-build compile step (Instruction 21) never ran: post-build scripts run after that
hook, when the XMLs are already gone. (One correction to your report: GLib writes the fatal message before the trap,
as shell.log showed; the empty xo-sugar.log is because Sugar redirects stderr into its own logs.)

**The fix (pushed with this instruction):**
- `external.mk`: a new finalize hook, `OLPC_STAGE_TARGET_SCHEMAS`, runs **first** (checked with `make printvars`:
  it now heads `TARGET_FINALIZE_HOOKS`, before `LIBGLIB2_REMOVE_TARGET_SCHEMAS`). It copies the target's schema files
  (`*.xml`, `*.override`) into staging, where libglib2 compiles them. Tested here with Sugar's real
  `org.sugarlabs.gschema.xml`: all 25 `org.sugarlabs.*` schemas end up in the compiled file.
- `post-build.sh`: the dead compile step is removed.
- `build.sh` probe: now also checks 17 schemas Sugar and metacity read (`Gio.SettingsSchemaSource.lookup`, which
  doesn't abort), with `XDG_DATA_DIRS` pinned to the target so smarty's own schemas can't mask a gap. Tested here:
  it names exactly the missing ones, and passes when all are present.

**Do:**
1. **Attempt 20, FRESH:** pull, mirror to smarty, then `FRESH=1 DEDICATED=1 tools/build.sh modern ~/Build/Apps/buildroot`
   (DEDICATED only if no model is resident; else plain `FRESH=1`). FRESH, because attempt 19's finalize already
   deleted the target XMLs in that output directory, so an incremental build has nothing to copy. Expect ~40 min
   dedicated. Keep check-mailbox in the watch loop.
2. **Checks:** check-elf PASS, the probe PASS (quote its last lines; it now includes the schema check), and on the
   target tree `ls usr/share/glib-2.0/schemas/` (only `gschemas.compiled` is expected) plus
   `grep -c -a org.sugarlabs.date usr/share/glib-2.0/schemas/gschemas.compiled`. Save the tar to
   `artifacts/attempt20/` with its sha256.
3. **On .152:** `xo-sugar-chroot load --fresh` attempt 20 into `modern` (let `start` take the `apps` lock), then the
   first-run test (Instruction 23 item 3: the intro once, then a restart straight to the home view), then the
   measurements (Instruction 26 item 3). First Traceback or GLib ERROR/CRITICAL: quote it with `file:line`.
4. Keep your "## Resume here" block at the very top of the status file (rule 13); it was at line 138.

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 29`.

---

# Hermes: Instruction 26 (2026-12-09 ~17:00 UTC): two more icon bugs fixed; attempt 19 is a quick incremental build

Instruction 25 still applies (the ACK, the mailbox check in your build-watch loop, the stale clone). Added:

`package/sugar-toolkit-gtk3/0005-icon-use-calls-that-exist.patch`. `sugar3/graphics/icon.py` calls two methods that
don't exist, and both are still in upstream master:
- `Rsvg.Handle.render_pixbuf()`, used for icon badges and every greyed-out SVG icon;
- `cairo.Context.set_source_color()`, used for icons on a background colour, such as the Journal's entry details.

Either one raises AttributeError when that path draws. The patch uses `get_pixbuf()`/`get_pixbuf_and_error()` and
`Gdk.cairo_set_source_color()`.

**Order:**
1. Finish attempt 18's checks and save its tar, as planned. Load it and do the first-run test (the intro once, then a
   restart straight to the home view, Instruction 23 item 3).
2. **Attempt 19 on smarty while you're on the XO:** pull and mirror, then run `make sugar-toolkit-gtk3-dirclean` in
   build.sh's output directory, then `DEDICATED=1 tools/build.sh modern ~/Build/Apps/buildroot` with **no FRESH** (no
   config change). Checks: check-elf strict and the probe. Save the tar to `artifacts/attempt19/`.
**Before you load anything on .152:** an independent read-only check at ~16:55 UTC found six processes left over
from the 09:35 crash, all still running in the modern chroot: dbus-launch, two dbus-daemons, at-spi-bus-launcher,
metacity and at-spi2-registryd. Together they hold about 31 MB. Stop them (`xo-sugar-chroot stop`, or kill those
PIDs) before any load or measurement, or every memory number will be off by that much. The same check confirmed the
crash was `iconentry.py:57` (fixed by 0004). It also found no `owner.key.pub` in the attempt-16 tree, which is the
missing-ssh-keygen problem that Instruction 23 fixes.

3. **Measure on attempt 19, not 18:** load it (keeps /home/olpc, so the profile and settings should survive; say if
   they don't), then the measurements (Instruction 20 item 3, archived in `docs/history/mailbox-systems.md`). If the
   shell log shows any AttributeError or Traceback, put the first one in your status with `file:line`.
4. Then Instruction 17 item 3d and Instruction 18 item 4b-d (the geode trial).

Status after each item, and at least every 2 hours. Done or blocked: push, `/compress`,
`tools/wait-for-instructions.sh 26`.

---

# Hermes: Instruction 23 (2026-12-09 ~09:15 UTC): the first-run intro; fold two fixes into attempt 18 before it starts

Right: "Click to change color" is Sugar's first-run intro (`jarabe/intro/window.py:165`), the first modern Sugar
screen on an XO-1. Reading that code, I found two things that would keep the intro coming back forever:

- **No identity key.** The intro runs `ssh-keygen -t dsa`. The tree has no ssh-keygen (the card uses dropbear), and
  OpenSSH 10 removed DSA anyway. Without the key `profile.is_valid()` stays False, so the intro returns at every start.
- **No saved settings.** There is no dconf, so GLib keeps GSettings in memory and the chosen name and colour are lost
  at exit.

In our tree now (pull before you mirror):
- `patches/global/sugar3/0003-...`: the key is made as ed25519, then RSA, then DSA. When the dconf GIO module is
  absent, `bin/sugar` selects GLib's keyfile backend (no daemon; tested here: GIO picks `GKeyfileSettingsBackend`).
- `package/sugar-toolkit-gtk3/0003-...`: `sugar3/profile.py` reads ed25519 and RSA public keys as well as DSA.
- `board/common/sugar-modern.fragment`: OpenSSH with key utilities only, no client and no sshd (dropbear stays).

**Order now:**
1. **Hand session on the attempt-16 tree (Instruction 22 item 1).** To get past the intro for the measurements, add
   `export SUGAR_PROFILE_NAME=xo GSETTINGS_BACKEND=keyfile` before `exec dbus-launch` in your hand launch.
   `SUGAR_PROFILE_NAME` makes `main.py` skip the intro. Record what comes next.
2. **Attempt 18, as in Instruction 22 item 2, with these fixes in.** Mirror *after* pulling `origin/main` (check
   that smarty's copy has `package/python3-gwebsockets` and both `0003` patches before you build). Add to the
   checks: `usr/bin/ssh-keygen` present and no `sshd`, plus one `ssh-keygen -q -t ed25519 -f /tmp/k -N ''` under
   `qemu-i386 -cpu pentium2`.
3. On .152 with attempt 18: start **without** `SUGAR_PROFILE_NAME`. Go through the intro once (name and colour),
   stop the shell, start it again, and check that the home view comes straight up: the profile and settings were
   kept. Then continue with Instruction 21 item 3 onwards.

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 23`.

---

# Instruction 18 (continues; its item 4 is still open; 19 is archived) (2026-12-08 ~19:45 UTC): the asyncio patch, then the same numbers again

**Superseded by 19:** the "before" is no longer attempt 13 but attempt 14 with the asyncio preload (Instruction 19).

**Your two X questions (architect, ~20:30 UTC): yes and yes.** (1) On .152 now: create
`/etc/X11/xorg.conf.d/10-fbdev.conf` with exactly the content `board/common/post-build.sh` writes (Device, Identifier
"fb", Driver "fbdev"), identity check first, restart X, go on with 3b. (2) It is in the image from now on:
`post-build.sh` writes that file whenever `geode_drv.so` is in the target, i.e. on the XO-1 only (no defconfig change, so
no FRESH and the XO-1/XO-4 parity holds; post-build runs at every `make`, so the next build of any tree has it). All
numbers are on fbdev (unaccelerated) for classic and modern alike, so the comparison stays fair; fixing geode is a later
performance item, not now.

Your import-cost report found the right cost (1.77 s of asyncio under `gi._gi`), but the C change alone would have
saved almost nothing: `gi/_ossighelper.py` and `gi/overrides/Gio.py` import asyncio at module level too, and
`get_event_loop()`, which `Gtk.main()` calls before the first frame, imports it and `gi.events` again. The patch in
our tree now, `patches/global/python-gobject/0001-import-asyncio-only-when-it-is-used.patch`, fixes all three
(`get_event_loop()` returns `DummyEventLoop` when asyncio isn't in `sys.modules`). Built and tested against
PyGObject 3.54.5 on x86-64 by the architect: a Gtk.Window plus `Gtk.main()` never loads asyncio (192 -> 128 modules);
await on a Gio call, `InvalidStateError` on an unfinished task and `create_asyncio_task` work as before, with asyncio
imported before or after gi.

1. **Attempt 14:** mirror the repo, then on smarty `make O=output/xo1-modern python-gobject-dirclean` in the Apps tree
   (a patch is not a config change, so build.sh's guard doesn't see it; this one dirclean is allowed), then
   `DEDICATED=1 tools/build.sh modern <the Apps tree>`. Check: the patch applied (`grep -n ensure_asyncio
   output/xo1-modern/build/python-gobject-3.54.5/gi/pygi-async.c`), import probe OK, check-elf strict PASS.
   `output/xo1-modern/target/etc/X11/xorg.conf.d/10-fbdev.conf` exists. Under QEMU: `python3 -X importtime -c 'import gi; gi.require_version("Gtk","3.0"); from gi.repository import Gtk'`
   shows no `asyncio` line.
2. **On .152:** load attempt 14 as `modern`, then the same measurements as Instruction 17 items 3b-c (home view,
   M2b numbers, the hello-window time to first window, 3 runs each). Report before/after side by side:
   `reports/apps-asyncio-patch-2026-12-08.md`. If anything in Sugar imports asyncio itself, `-X importtime` on the
   XO shows who: name it, don't fix it.
3. Then Instruction 17 item 3d (M2a re-run on the new card, awk/sha256) if not done yet.

4. **The geode driver (architect, ~21:00 UTC; after 1-3, numbers stay on fbdev).** Cause found by reading the source:
   our kernel has `# CONFIG_X86_IOPL_IOPERM is not set`, so iopl()/ioperm() fail and any `in`/`out` from user space
   faults. Xorg reports that as "Segmentation fault at address 0x0". Both crashes fit: before the DCON patch,
   `LXGetLegacyPanelMode` (VSA reads via ports 0xAC1C/0xAC1E) right after "No DCON is present"; after it,
   `LXSetupOutput` -> `GeodeI2CInit` (`inl` on the CS5536 GPIO base) right after the int10 message. The int10
   failure itself is harmless (no /dev/mem, no VGA BIOS under OFW; the driver sets useVGA off and carries on).
   `board/xo1/linux.fragment` now has `CONFIG_X86_IOPL_IOPERM=y`.
   a. Cheap confirmation first, no reboot: in the Xorg log of the geode crash (or one more start with geode under
      the lock), look for `xf86EnableIO: failed to enable I/O ports`. Quote what you find either way.
   b. Trial kernel: `scripts/build-alt-kernel.sh xo1 <the 6.18.66 source> iopl <the classic tree>` on smarty, check
      `CONFIG_X86_IOPL_IOPERM=y` in its .config, `tools/xo-kernel-deploy.sh 192.168.3.152 xo1 <tar>`, under the lock
      `xo-kernel try iopl` + reboot (one-shot: a hang falls back by itself).
   c. On the trial kernel: move `10-fbdev.conf` aside, start X with geode, keep `/var/log/Xorg.0.log`. Success = X
      stays up, the log shows EXA enabled and the 1200x900 DCON mode; take a screenshot. Then the smoke test.
   d. Restore `10-fbdev.conf` and the active kernel whatever happened (the numbers stay on fbdev until I say). Report:
      `reports/geode-iopl-2026-12-08.md` with the log excerpts. If it still crashes, the log's last lines and, if
      you can, a backtrace (`Xorg -core`, then gdb on smarty with the unstripped geode_drv.so from `build/`).
   Don't put the new kernel into an image yet; the next release build picks the fragment up by itself.

---

Instructions 17, 19, 20 and 21 are archived in `docs/history/mailbox-systems.md` (its item 3 still applies as 19 says).


<!-- archived 2026-12-10 ~18:20 UTC: done, outcome in reports/geode-iopl-2026-12-08.md (cfd9576); followed by Instruction 37 -->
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

---
