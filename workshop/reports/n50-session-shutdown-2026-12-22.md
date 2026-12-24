# N50 — Sugar's Shutdown/Restart hang: static diagnosis + fix options (2026-12-22, cron-0830)

Row: N50 (P0, BUILD). Notes: A-198 (found by the owner on .93 under 7.4), A-199 (confirmed ours —
Restart hangs on 6.18 too; fix goes into N37's respin; hand test gains Shutdown + Restart lines),
A-200 (N50 until the owner returns ~10-11 AM PST for K28).

## 0. TL;DR

The hang is fully explained by the source + an in-guest inventory of our image — no guesswork left:

1. jarabe (Sugar 0.122) powers off ONLY through **logind** or **ConsoleKit** D-Bus. Our image runs
   busybox init: no systemd (`have_systemd()` false), no logind, no ConsoleKit on the bus. The
   `bus.get_object` call raises, a bare `except:` logs "Can not stop sugar", calls
   `cancel_shutdown()` and **returns before `Gtk.main_quit()`** — Sugar keeps running with every
   window closed. That is the owner's "quasi shutting down state", on BOTH kernels, because it is
   an image/userspace bug, not a kernel one.
2. The obvious jarabe-side fallback (exec `/sbin/poweroff`) does NOT work either: the image's
   `/bin/busybox` carries a setuid-root bit (buildroot upstream default for single-binary mode)
   but **busybox ignores it** — probed in-guest: setuid busybox as user `olpc` still runs euid 1000
   (touch /root/... → Permission denied). So `reboot()` would be EPERM.
3. Therefore the smallest fix needs a privileged actor on the image. Three options are laid out in
   §5; **Q-N50-1** asks the architect to pick. The jarabe-side patch (0012) has the same shape
   under every option: try logind → try ConsoleKit → try the chosen fallback → only then
   cancel + log.

**UPDATE same run (~09:30 PST): the hang is now also REPRODUCED in the VM through the real UI
path (§6)** — Shutdown click -> +120 ms `Can not stop sugar` at `session.py:118` (ConsoleKit
ServiceUnknown), machine stays on, screen barely changes; Restart identical (+15 ms); Logout does
not hang (Sugar exits, supervisor restarts it). Evidence: `workshop/reports/n50-evidence/n50-20261222/`.

## 1. Symptom and owner evidence

- Owner on .93 (second XO-1), 2026-12-22 ~08:30 PST, 7.4 from the USB stick: Sugar's Shutdown from
  the Home buddy menu left the XO "in a quasi shutting down state"; Terminal + root `reboot` worked.
- Owner ~08:40 PST, same stick rebooted into 6.18 (O-key): Sugar's Restart also did NOT reboot.
  → image bug (A-199); 7.4 cleared of it.
- Nobody had tested Sugar's own Shutdown on our image before, on any kernel (A-198).

## 2. The jarabe call chain (sugar 0.122, the exact tarball the image builds from)

Source read from smarty `~/n50-src/sugar-0.122/` (fresh extract of
`Build/Apps/buildroot/dl/sugar3/v0.122.tar.gz` — the same archive `package/sugar3/sugar3.mk` pins).

UI path (`src/jarabe/view/buddymenu.py:130-160`):

    __logout_activate_cb   -> _quit(get_session_manager().logout)
    __reboot_activate_cb   -> _quit(get_session_manager().reboot)
    __shutdown_activate_cb -> _quit(get_session_manager().shutdown)

    _quit(action): homewindow.busy(); action(); after 3 s -> TimeoutAlert
    ("An activity is not responding ... You may lose unsaved work"); on accept ->
    get_session_manager().shutdown_completed() forced.

Session path (`src/jarabe/model/session.py`):

    shutdown()/reboot()/logout() -> initiate_shutdown(mode):
        shutdown_signal.emit()            # frame/windows close
        self.session.initiate_shutdown()  # SugarExt: activities save & quit
    'shutdown-completed' -> __shutdown_completed_cb -> _try_shutdown()
        (retries while the shell model still has windows, MAX_SHUTDOWN_TRIES=10, 1 s apart)
        -> shutdown_completed():

            if mode != MODE_LOGOUT:
                if have_systemd():          # os.access("/run/systemd/seats")
                    try: logind  PowerOff(False) / Reboot(True)
                    except: logging.exception('Can not stop sugar')
                            self.session.cancel_shutdown(); return
                else:
                    try: ConsoleKit Stop() / Restart()
                    except: logging.exception('Can not stop sugar')
                            self.session.cancel_shutdown(); return
            SugarExt.xsmp_shutdown()
            Gtk.main_quit()                 # <-- NEVER REACHED when both services are absent

MODE_LOGOUT skips the service block entirely: xsmp_shutdown() + Gtk.main_quit() → Sugar exits
(see §7 for what our image then does).

Other callers (same failure surface): `view/keyhandler.py:165-167` (logout keybinding),
`controlpanel/gui.py:435-456`.

## 3. Image inventory (live guest recon, read-only)

Guest: n47b-vm-a (smarty 127.0.0.1:2250) — rehearsal-image lineage rootfs, 6.18 VM kernel.
Same facts expected on .152 and the owner's .93 stick (same image family).

| Fact | Evidence |
|---|---|
| PID 1 = busybox init (v1.37.0) | `/proc/1/cmdline` = `init`; inittab has no runlevels |
| No systemd → `have_systemd()` false | `/run/systemd/` does not exist |
| No logind, no ConsoleKit | `/usr/share/dbus-1/system-services/` holds ONLY wpa_supplicant, UPower, nm_dispatcher, nm_priv_helper; no ConsoleKit/logind binaries anywhere |
| D-Bus infrastructure IS up | system bus (`dbus-daemon --system`, pid 151) + session bus (dbus-launch, pids 236/237); **upowerd running as root** (pid 370); NetworkManager/wpa_supplicant activate on demand |
| Sugar runs as `olpc`, NOT root | `ps`: pid 232 `olpc python3 -m jarabe.main` (via S90xweetx-session → /usr/bin/xweetx-session → su) |
| busybox poweroff/reboot/halt applets compiled in | `busybox --list` contains halt, poweroff, reboot; `/sbin/{poweroff,reboot}` symlinks exist |
| `/bin/busybox` is setuid root | `-rwsr-xr-x root root` — from buildroot's `package/busybox/busybox.mk`: the `else` branch of `BR2_PACKAGE_BUSYBOX_INDIVIDUAL_BINARIES` (our config = single binary + symlinks) puts `/bin/busybox f 4755` in the device table. Upstream buildroot behaviour, reproducible in every rebuild; none of our patches touch busybox.mk |
| ...but the setuid bit is INEFFECTIVE | probe as `olpc`: `/bin/busybox id` → uid 1000; `/bin/busybox touch /root/n50-setuid-probe` → **Permission denied**. Root mount is plain `rw,relatime` (NOT nosuid), so the kernel would honour the bit — busybox userspace drops it. The shipped setuid grants nothing today |
| Session supervisor | S90xweetx-session → /usr/bin/xweetx-session (root): waits for X (D76 probe), runs `dbus-launch --exit-with-session sugar` as olpc; a session that ENDS NORMAL is followed by whichever session ~/.config/xweetx/session names; failover to desktop/E16; both fail → stops, logs |
| syslogd | running (pid 51, `-O /var/lib/xo-log/messages`) — so the `Can not stop sugar` exception text has somewhere to land (jarabe's logging goes to the session's stdout/log; exact sink to be captured in the §6 repro) |

## 4. Root cause (two layers)

1. **Primary:** jarabe 0.122's power path assumes a desktop Linux (logind or ConsoleKit). Our
   image intentionally runs busybox init with neither (the 0002 brightness patch is the same
   story: no polkit, so Sugar's desktop dependency had to be removed there too). When both are
   absent, `shutdown_completed()` cancels and returns WITHOUT quitting GTK or powering off —
   every window closed, machine still on, no visible error. The 3-second TimeoutAlert path makes
   it worse-looking: the user confirms "lose unsaved work", and STILL nothing happens.
2. **Secondary (blocks the naive fix):** the only privileged-looking mechanism in the image
   (setuid busybox) is cosmetic — busybox drops the elevation, so a jarabe-side
   `spawn("/sbin/poweroff")` fallback would fail EPERM at the `reboot()` syscall.

Logout is a third, different behaviour (not a hang): MODE_LOGOUT quits Sugar normally; our
xweetx-session supervisor then starts the named session AGAIN — Sugar silently restarts. Recorded
here; changing that is a design call (the supervisor's session-switch contract is deliberate).

## 5. Fix options (Q-N50-1 — architect picks; jarabe 0012 shape is common to all)

jarabe side (identical under every option), `patches/global/sugar3/0012-*.patch`:
`shutdown_completed()` tries logind, then ConsoleKit, then the fallback executor below; only if
ALL fail does it cancel + log (today's dead-end becomes a logged last resort instead of a silent
hang). Precedent: 0002 (brightness without pkexec) — same "strip the desktop dependency" family.

- **Option A — `xo-power` D-Bus system service (RECOMMENDED).** A tiny on-demand-activated system
  service running as root (`/usr/share/dbus-1/system-services/…service` + a ~10-line policy file
  allowing the session user + a ~15-line helper that execs the busybox poweroff/reboot applet —
  as real root the applets work). jarabe's fallback calls it over the system bus.
  Pros: the standard shape (this IS what logind would do); the image's service-activation
  infrastructure is proven up (upowerd/NM/wpa_supplicant); zero boot-time cost (dbus-activated);
  no setuid, no mount changes; extensible later (scheduled shutdown etc.).
  Cons: ~4 new small files in the image (service, policy, helper, jarabe patch).
- **Option B — two setuid-root C helpers** (`xo-poweroff`, `xo-reboot`; hardcoded action, no
  args; kernel setuid IS honoured for ordinary binaries here — busybox's failure was userspace).
  Pros: fewest moving parts at runtime, classic embedded pattern.
  Cons: setuid binaries in a v0.1 release (audit surface), new build wiring; less extensible.
- **Option C — root watcher in xweetx-session.** Sugar writes a request file (world-writable
  path); the root session supervisor polls it and execs the applet. Pros: no new packages or
  binaries; touches only repo scripts. Cons: polling hack; ANY local user can trigger a power
  event by creating a file (single-user classroom device — arguably fine, but it is a real
  widening); supervisor complexity.

Not options: ConsoleKit (removed from buildroot, deprecated upstream); logind (needs systemd —
contradicts the busybox-init design); making setuid busybox work again (would hand every user a
root shell — see §7 security note).

## 6. VM repro of the hang — DONE 2026-12-22 ~09:30 PST (guest n47b-vm-a, rehearsal lineage, 6.18 VM kernel)

All three actions driven through the REAL UI path: XTEST clicks on the owner BuddyIcon (centre of
the radial Home ring, 640,400 on 1280x800) -> BuddyMenu palette -> items located by AT-SPI
(Shutdown 688,478,64,17 / Restart 688,509,47,17 / Logout 688,540,44,17; gsettings show-* all
true). Full timeline + evidence: `workshop/reports/n50-evidence/n50-20261222/` (3 screenshots,
shelllog-delta.txt, probe-output.txt).

- **SHUTDOWN hangs.** Click -> **+120 ms**: `ERROR root: Can not stop sugar`, traceback landing
  EXACTLY on `jarabe/model/session.py:118` (the ConsoleKit branch): NameHasNoOwner ->
  ServiceUnknown ("org.freedesktop.ConsoleKit was not provided by any .service files"). A second
  identical failure at **+33 s** (the alert/retry path), then silence; jarabe survives indefinitely;
  the screen BARELY changes (RMSE 2.3 % vs pre-click) — Home ring + frame bar, no windows, no
  power-off screen = the owner's "quasi shutting down state". The palette re-opens after the
  failure (user not locked out — but the machine cannot be powered off through Sugar).
- **RESTART hangs identically** (+15 ms, same line, same tracebacks) — matches the owner's 6.18
  observation (A-199). No reboot; jarabe survives.
- **LOGOUT does not hang:** Sugar exits and xweetx-session restarts it (pid 232 -> 1715, back at
  Home). The session log recorded a **segfault on the old session's exit** — caveat: Logout ran
  after two cancelled shutdown attempts on the same session instance; a fresh-boot isolation test
  was not done (noted, not chased — the P0 is Shutdown/Restart).
- Pre-click D-Bus probe: the system bus carries ONLY `org.freedesktop.UPower` among power-ish
  names (10 total); `get_object('org.freedesktop.ConsoleKit', ...)` raises ServiceUnknown — the
  exact exception jarabe hits.

## 7. Remaining work (after the Q-N50-1 ruling)

1. Stage the fix per the ruling: jarabe 0012 (+ image-side piece) on `n37-rehearsal`, applied
   with buildroot's exact `-F0 -g0 -p1` invocation (zero fuzz), series-order check.
2. VM proof: same guest shape -> Shutdown POWERS OFF (QEMU exits), Restart REBOOTS (boot count /
   fresh bootid), Logout behaves as designed (session restarts — record, don't "fix").
3. `docs/HANDTEST-v0.1.md`: add "Shutdown from the Home menu powers off" + "Restart reboots"
   lines (per A-199, after the fix lands).
4. N37 respin picks the patch up via BR2_GLOBAL_PATCH_DIR (0011/D74 precedent).

## 8. Observations for the architect (no action taken — rule 12)

- **The shipped setuid-root `/bin/busybox` grants nothing** (busybox drops it) yet looks alarming
  in any audit (`find / -perm -4000`). It is buildroot upstream's default for single-binary
  busybox. Either leave it (harmless today) or drop the device-table line in a future tree
  hygiene pass — either way it must NOT be "fixed" by making it effective (that would be a root
  shell for every user).
- Logout on our image = Sugar restarts (xweetx-session's session-switch contract). If the hand
  test wants Logout to mean something else (return to a chooser?), that is a design decision.
- D86 (syslogd FAIL) interaction: the silent-hang diagnosis was hard precisely because errors had
  nowhere obvious to go; syslogd IS running on this guest (writes /var/lib/xo-log/messages), so
  D86's failure is elsewhere (rotation/klogd/journal pipeline?) — worth noting when D86 runs.

## Evidence index

- jarabe sources: smarty `~/n50-src/sugar-0.122/src/jarabe/{model/session.py,view/buddymenu.py,view/keyhandler.py,controlpanel/gui.py}` (fresh extract of the pinned tarball).
- buildroot busybox.mk device table: smarty `~/Build/Apps/buildroot/package/busybox/busybox.mk` lines 130-154 (INDIVIDUAL_BINARIES if/else; our config takes the `else` → `/bin/busybox f 4755`).
- Guest recon: n47b-vm-a (smarty :2250), commands inline in §3; setuid probes output quoted there.
- This run's commits: 66072a7 (recovery), 1aae9fa (merge), 3c968d6 (status), aaffcef (this report + Q-N50-1), 6b8c1d5 (A-201 ack), 8e14307 (K28 staging) — then the repro commit below.

## 9. VM proof matrix on the N50-fixed artifact — 2026-12-22 ~14:30–16:00 PST (cron-1430 run)

Guest: fresh harness run from the NEW artifact — `D74_SRC=…/sdimage-v02chat-9a1e6cd2`,
`D74_KERNEL=…/var-618-base.xo1`, 384 MB, port 2261, work `~/n50-vm2` (smarty); seeded home
(n50-seed-guest.sh + one in-place reboot for the GSETTINGS_BACKEND pin). Identity verified
in-guest: `/usr/libexec/xo-power` = 32-bit i386 ELF (13,600 B, built 2026-12-22 19:52 UTC),
`org.beetx.XoPower.service` Exec=that path User=root, `beetx-xo-power.conf` = root own+send /
olpc send-only (A-202 shape), `ListActivatableNames` includes `org.beetx.XoPower`. An orphaned
proof guest from an interrupted earlier run (pid 3075320, port 2261, 14 shots, zero recorded
evidence) was stopped and its dir PRESERVED as `~/n50-vm2-pre-cron1440` (no deletes — cron-mode
rm is blocked). Other tenants untouched.

### Scorecard (A-202 §2 + the N50 row's Logout leg)

| Leg | Criterion | Result | Evidence (smarty `~/n50-vm2/`) |
|---|---|---|---|
| 4 — ACL | `nobody` cannot call the service | **PASS** — PowerOff and Reboot both `Error org.freedesktop.DBus.Error.AccessDenied … uid=65534 … destination="org.beetx.XoPower" (bus)`, rc=1 each; rejected at the bus, never reach the helper; guest alive after | `evidence/leg4-output.txt` |
| 2 — Restart | UI Restart comes back to Home | **PASS** — palette Restart (AT-SPI HIT 688,509 → clicked 711,517) → full init scripts + "Requesting system reboot" → SAME QEMU pid 3082968 survives → fresh bootid (c055fcb7… → 95529651…) → SSH back +10 s, jarabe up → Home vision-confirmed identical to baseline | `evidence/leg2-output.txt`, `shots/n50p-leg2-home-confirmed` |
| 1 — Shutdown | UI Shutdown powers the guest off (QEMU exits), scripts on console | **CHAIN PROVEN to the kernel; strict "QEMU exits" NOT achievable on this harness — [?] to the architect** — palette Shutdown (AT-SPI HIT 688,478 → clicked 720,486) → FULL init shutdown scripts (session launcher, dropbear, chronyd, NM, Xorg, network, dbus, modules, udevd, klogd, syslogd — all OK) → "The system is going down NOW!" → SIGTERM/SIGKILL → "Requesting system poweroff" → `[310.2s] reboot: Power off not available: System halted instead`; QEMU stays alive (halted). Cause: BOTH VM test kernels (var-618-base, var-618-vm) have `CONFIG_ACPI is not set` AND `CONFIG_APM is not set` (config-grep verified) → under QEMU `-M pc` the kernel has no power-off method → halts instead of cutting power. Harness limit, not an image defect — the shipped-image chain is identical; the real hardware cut is K28's tail leg with the owner. Options: (a) accept the console-chain proof here + K28 tail for the hardware handoff, or (b) approve rebuilding the VM TEST kernel with ACPI for a strict QEMU-exit proof (rule 12 — not done unilaterally) | `evidence/leg1-output.txt`, `evidence/console-leg1-full.log`, `shots/n50p-leg1-pre`, `n50p-leg1-post-halted` |
| 3 — unsaved activity | Both again with an activity open + unsaved, through the 3-second alert | **BLOCKED in the VM — documented below; options for the architect** | attempt log + `shots/n50p-leg3a-*`, `n50p-leg3b-*`, `n50p-leg3c-*` |
| Logout (N50 row) | "Logout behaves as designed (session restarts — record, don't fix)" (§7.2) | **PASS on a FRESH boot — closes §6's caveat** — palette Logout (AT-SPI HIT 688,540 → clicked 688,540) → black transition screen at +3 s (X alive, session down) → Home re-rendered by +25 s; jarabe pid 229 → 434 via the xweetx-session wrapper (pid 199); bootid unchanged; console silent (Sugar-level, not init-level); syslog shows the NEW jarabe activating Telepathy/DataStore at 23:54:37; **zero segfault lines** in /var/lib/xo-log/messages, /tmp, /var/log — §6's segfault was specific to that polluted session (two cancelled shutdown attempts first). Note [observation, not chased]: post-restart Home shows minor icon-halo differences vs the pre-logout baseline | `shots/n50p-lege-logout-t3/-t10/-t25`, `n50p-lege-home-settled` |

### Leg 3 attempt log (why it is blocked) and findings

Fixture built and verified twice: Write (AbiWordActivity) opened from the ring, text typed and
vision-confirmed on the page ("n50 leg3 unsaved work proof" / "n50 leg3b unsaved"), once with the
activity SIGSTOP-frozen (state T — the unresponsive-activity condition) and once responsive.
The blocker is reaching the power menu while the activity window covers the Home ring:

1. Owner-icon palette path (proven in legs 1–2) requires the ring: the Write window covers the
   owner icon (586,346,108×108); clicks at (640,400) are absorbed by the window.
2. A top-right "Hermes" palette variant (anchored ~1066–1216×57–248, items Shutdown/Restart/
   Logout/My Settings — same strings as `jarabe/view/buddymenu.pyc`) rendered once after a click
   at (1255,80) **while the activity was frozen**, but was then completely non-interactive: menu
   rows never activated on click (hover/cursor tracked, no activation), outside clicks did not
   close it, keyboard did nothing — ghost-like stale-render behavior consistent with the
   unresolved Dec-18 anomaly family (D46 finding 2 / D48 A-116 ③ / D43; "not chased — candidate
   follow-up row" per those reports). It did not reopen on a later responsive-boot retry.
3. Dragging the window's header strip (xtest drag 640,70→640,470) and metacity move-mode
   (Alt+F7 + arrows + Return) did not move the window (frame-managed activity geometry).
4. The D48 hover mechanism (palette opens on hovering the home/owner icon region) did not fire
   through the window (cursor parked at 640,400 for 4 s, no palette).
5. `<alt><shift>q` (the keyhandler-decoded logout binding) was a no-op in the post-reboot
   session (console + process state unchanged, no dialog). Text input itself is proven working
   (typed text rendered); `<alt><shift>f` changed the layout in the first boot session
   (attribution uncertain). Combo-key handling in this build looks inconsistent [note].
6. Frozen-activity episode: with Write SIGSTOP-ed, the Restart click produced no cycle progress
   for 4+ minutes (no console delta, no alert, no boot change); thawing the activity changed
   nothing; jarabe was healthy throughout (state S, `do_sys_poll`, CPU flat, 8 threads).
   Inconclusive whether a cycle was stuck on the unresponsive activity or the click never
   activated — indistinguishable from outside. The 3-second TimeoutAlert path (SHUTDOWN_TIMEOUT
   in `jarabe/model/session.pyc`) was therefore never exercised.

 dbus surface check: session bus carries `org.laptop.Shell` (activity-launch methods only —
 GetBundlePath/ActivateActivity/NotifyLaunch*, no power methods) and the Write activity's own
 service; no power/session trigger exists outside the shell UI. System-bus policy verified in
 leg 4.

**Options for the architect (rule 12 — no unilateral design changes):**
(a) bench leg during the K28 tail window — the owner at real hardware can open Write, type
    unsaved text, and use the buddy menu normally (and would also complete the true power-off
    leg the VM kernel cannot); (b) a test hook (e.g. a debug keybinding or CLI trigger for
    shutdown/restart) as a staged patch; (c) accept the code-level argument: legs 1–2 prove the
    full chain through the same cycle entry point, the 0012 patch is reviewed, and the alert
    mechanism exists in the shipped tree — with the VM limitation recorded as above.

### Matrix verdict

3 of 4 A-202 legs PROVEN on the fixed artifact (legs 2, 4 full; leg 1 to the kernel boundary with
a harness-limitation flag), plus the N50-row Logout leg PASS on a fresh boot. Leg 3 blocked in
the VM with a complete attempt log and three options above. **N50 row not flipped by me — the
flip (and the N37 go/no-go, which A-208 gates on a green matrix) is the architect's call.**

Evidence mass: smarty `~/n50-vm2/evidence/` (48 files: leg outputs, console logs incl.
`console-leg1-full.log` and `console-leg3a-pre-reboot.log`, all leg3/legd/lege shots); shots
mirror in `~/n50-vm2/shots/`; dead-run dir preserved at `~/n50-vm2-pre-cron1440`. Tool hashes
(both ends verified): xtest 8b476061…, find_node 0a665757…, dump-tree 7ac88335…, seed-guest
6d7b235b…, env-helper a374edcf….
## 10. Leg-3 completion attempt (cron-1630, 2026-12-22 ~17:00-18:00 PST) — A-209 acked, rule 7 stop

A-209 ruled leg 1 PASS ("Requesting system poweroff" + "System halted" IS the VM pass; no ACPI
rebuild of the test kernel — the hardware power-off leg rides the owner's hand test via
`olpc-xo1 pm_power_off`) and directed: mark leg 1 PASS, finish leg 3, then go straight to N37.
This section records the leg-3 completion attempt. Verdict: **leg 3 remains BLOCKED in the VM**
(rule 7 — two full attempts, nine trigger variants); options and recommendation unchanged (§9),
with one refinement below.

### New harness capability (all tool-only, no image/source changes)

- `act_node.py` (sha `3e4f7145…`): AT-SPI needle/point lookup with states + actions columns.
- `n50-xtest-combo.py` (sha `da6bd0e7…`): XTEST modifier+key combos — the missing piece; the
  earlier runs' `<alt><shift>q` / Alt+F7 attempts were silent no-ops (`n50-xtest.py key` takes a
  single keysym; `"alt+F7"` is not one). Two tool bugs found and fixed en route: dropped argv
  past `$1` in the guest wrapper (caused one false-positive "route win" — an empty-needle
  find_node matched every node), and `combo.lower()` breaking keysym case (`F5` != `f5`).
- jarabe binding table extracted from the guest's `keyhandler.pyc` (marshal dump — build dirs on
  smarty are cleaned): F1-F6 = zoom/search/frame view keys, alt+Tab/Escape, alt+Shift+f/m/o/q/d.
  **No power/shutdown/restart binding exists** — no key route to the cycle.
- AT-SPI actions census: the owner icon (panel 586,346,108x108) and every palette item + ancestor
  expose **no AtspiAction** (custom-drawn Sugar widgets) — `do_action()` bypass is unavailable;
  pixel clicks are the only trigger, so z-order is the whole game.

### What worked

- **`<Super>h` minimizes the activity window** (metacity's live binding, read from the guest's
  gsettings: minimize=`['<Super>h']`, unmaximize=`['<Super>Down','<Alt>F5']`). After Super+H the
  Home ring renders fully (shot `n50p-leg3c-1730e-fire-post`). The frozen Write proc stays alive
  (state T) — a valid "open with unsaved work" fixture for the save cycle.
- Alt+F5 (unmaximize) was sent correctly but inert → the activity window is fullscreen-state, not
  merely maximized.

### What did not (the wall)

With the activity minimized-but-open:
1. Owner-icon click (640,400) — the exact path that opens the palette from a clean Home (legs 1-2,
   probe1) — **does not open the buddy palette** in this state (no Shutdown node materializes in
   the AT-SPI tree; shots 1730f/g).
2. The frame bar appears in this state (it does not on a clean Home): search pill, Favorites/List
   view radios (1120-1226), and a rightmost custom-drawn panel (1226,0,54x60) with **no child
   widgets** — the hamburger position. Clicking its center (1253,30): **nothing renders** (shot
   `n50p-leg3c-1730h-fire-post`: hamburger present, closed). This is the same family as the Dec-18
   ghost "Hermes" palette (D46/D48): the frame-bar power entry is either non-functional or
   renders ghost-like under synthetic input.
3. Full route battery, all genuinely delivered (1730d): alt+F5, alt+F7+drag+Return, alt+F9, F6,
   F3, F4, Menu — no route exposed a clickable power item.

Attempt ledger (this section): 1730 (fixture pid-scan miss — sugar-activity3 mangles its process
title; comm≠python3), 1730b/c (wrapper arg-drop + combo case bug — tooling, disclosed), 1730d
(7-route battery, real), 1730e (Super+H discovery), 1730f/g (owner-icon click, minimized state),
1730h (hamburger click). Fixture cleaned up after the run (Write SIGKILLed; VM left at Home).

### Refined recommendation (still rule 12 — the architect rules)

The leg-3 delta over what is already proven is narrow: legs 1-2 exercised the **same** shutdown/
restart cycle entry point from a clean Home, and the Logout leg proved jarabe's session teardown
on this image. The unproven delta is exactly one behavior — the 3-second TimeoutAlert when the
save cycle meets an unresponsive activity (0012's modal path). Recommendation for v0.1: accept at
code level (option c) with this record attached, and confirm on hardware during the K28 tail
window (option a) — the owner's hand test (HANDTEST 8a/8b) already covers the same UI path on a
real XO where the palette is not z-order-blocked. Option (b) (test-hook patch) remains available
if the architect wants VM-side proof before shipping.
