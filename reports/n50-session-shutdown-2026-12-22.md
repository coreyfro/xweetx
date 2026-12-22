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
not hang (Sugar exits, supervisor restarts it). Evidence: `reports/n50-evidence/n50-20261222/`.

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
true). Full timeline + evidence: `reports/n50-evidence/n50-20261222/` (3 screenshots,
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