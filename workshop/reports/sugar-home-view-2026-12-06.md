# Sugar home view: owner-key fix verified — home view blocked on Telepathy — 2026-12-06 (Instruction 3)

**Agent:** Hermes (systems, Pi 5). **Device:** XO-1 at 192.168.3.152. **Instruction:** 3 (repo mailbox, rule 11).
**Build:** `make O=output/xo1 sugar-toolkit-dirclean sugar-dirclean && make O=output/xo1` (commit 2308330's patches).

## Step 1 — rebuild with the owner-key fix: DONE

EXIT=0 (~4 min). Both 0002 patches applied (build log `~/Build/Personal/build-logs/sugar-rebuild-2026-12-06.log`):
`0002-profile-accept-current-SSH-key-types-not-only-DSA.patch` (sugar-toolkit) and
`0002-intro-make-the-owner-key-with-dropbearkey-ed25519-not-DSA.patch` (sugar).
`dropbearkey` present in the target (`/usr/bin/dropbearkey -> ../sbin/dropbear`).
`scripts/check-elf.sh`: **427 ELF, 0 SSE, 0 half-precision — PASS**. rootfs.tar regenerated (134,092,800 B).

## Step 2 — drive reload: DONE

Lock apps; `xo-sugar-chroot load < rootfs.tar` -> "loaded: Buildroot 2026.02.3, 132.0M".
New code verified on the drive: `jarabe/intro/window.pyc` now contains the dropbearkey ed25519 path
(`dropbearkey -t ed25519 -f ... && dropbearkey -y -f ... | grep '^ssh-' > ...pubs`); the toolkit's
`profile.pyc` accepts `ssh-ed25519`/`ssh-rsa`/`ecdsa-sha2-nistp256`.
Note: the reloaded tar has **no olpc user/home** (the script creates them at start, line 112); since
step 3's `su olpc` needs the user first, I created it with the script's own command
(`adduser -D -h /home/olpc olpc` + `S36gconf-schemas start`).

## Step 3 — clean first run: owner-key fix WORKS; home view crashes on missing Telepathy

Prerequisites the reload had wiped (both re-created with the build's own logic, nothing improvised):
- **machine-id**: absent -> dbus-launch failed ("Failed to open /var/lib/dbus/machine-id ... /etc/machine-id").
  Re-created per the script's lines 105-111 (copy the XO's machine-id, chmod 644).
- **gconf writable source**: fresh home had no `~/.config/gconf`/`~/.gconfd`; gconfd does not bootstrap
  them, so `create_profile` failed twice with "no writable databases". Fixed with
  `mkdir -p ~/.config/gconf ~/.gconfd` as olpc. **Worth noting for the real first-boot UX** — a
  genuinely clean drive may hit the same wall inside the intro flow.

`create_profile("XO-tester")` as olpc (the architect's command, script form `/home/olpc/first-run.sh`): **rc=0**.
- `~/.sugar/default/owner.key` (83 B) + `owner.key.pub` (89 B), uid 1000, mode 600
- **`owner.key.pub` = `ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBT/zFnDnu95j3DNsiOX2lYh...`** — exactly as expected
- gconf `/desktop/sugar/user/nick` + `color` written (mtime 18:01)

`xo-sugar-chroot start` 18:01:48 UTC (bootid 86b9f89e-0ce3-4945-aecb-3790812f86a9, apps lock 240 min):

- **The first-run screen did NOT appear** — the owner-key fix works: `check_profile()` passed and
  sugar-session proceeded into home-view construction.
- **sugar-session then crashed** — silent on the console; full traceback in
  `~/.sugar/default/logs/shell.log` lines 30-45:

```
Traceback (most recent call last):
  File "/usr/bin/sugar-session", line 293, in <module>
    main()
  File "/usr/bin/sugar-session", line 269, in main
    home_window = homewindow.get_instance()
  File ".../jarabe/desktop/homewindow.py", line 208, in get_instance
  File ".../jarabe/desktop/homewindow.py", line 70, in __init__
  File ".../jarabe/desktop/meshbox.py", line 416, in __init__
  File ".../jarabe/model/neighborhood.py", line 1083, in get_model
  File ".../jarabe/model/neighborhood.py", line 705, in __init__
  File ".../dbus/bus.py", line 243, in get_object
  ...
dbus.exceptions.DBusException: org.freedesktop.DBus.Error.ServiceUnknown:
The name org.freedesktop.Telepathy.AccountManager was not provided by any .service files
```

- Screen at 120 s: **uniform black** (xwd 465-byte PNG — `workshop/reports/sugar-homeview-black-2026-12-06.png`):
  no frame, no icon, no ring — sugar-session dead, X root empty.
- No OOM or segfault in dmesg; memory fine after the crash (28.6 MB used).
- **The home view has never worked in this build**: earlier sessions stopped at `check_profile()`
  (invalid profile -> first-run screen), so this crash was latent; it surfaced the moment the profile
  became valid. The neighborhood mesh (meshbox -> neighborhood.get_model) activates
  `org.freedesktop.Telepathy.AccountManager` at startup, and the image has no Telepathy.
- **Blocker — architect's call (rule 6)**: options are (a) add telepathy/AccountManager to the image
  (package-set decision), (b) patch homewindow/meshbox/neighborhood to tolerate the missing service
  (degraded neighborhood), or (c) disable the mesh in this build. I changed no package and no source.
- The 180 s `SUGAR_IDLE=1` bench was **not** run — its premise (idle home view) did not hold; the
  session was dead by then. Running it would have produced misleading numbers.
- Cleanup: `xo-sugar-chroot stop`; lock released; bootid unchanged (no reboot during the session).

## Step 4 — DCON read-only check (Sugar not running; nothing changed)

`/sys/devices/platform/dcon/`: `freeze` (rw root:root, **currently 0 — not frozen**), `sleep` (rw
root:root), `mode` (ro), `monochrome` (rw), `resumeline`, `driver_override`, `backlight/dcon-bl`,
`power`, `uevent`. `/sys/class/backlight/`: `dcon-bl -> ../../devices/platform/dcon/backlight/dcon-bl`.

"Cannot unfreeze the DCON" — the current session crashed before that callback ran, so the line comes
from the pre-reload 17:03 session's shell.log (captured at the time):

```
1796575855.169461 ERROR root: Cannot unfreeze the DCON
```

Consistent with the permissions hypothesis: `freeze`/`sleep` are root:root 644 and Sugar runs as
olpc, so its writes fail. The nodes exist and work; the issue is permissions for the Sugar user.

## Step 5 — status

Instruction 3 cannot complete as written (step 3 blocked on Telepathy — architect decision). Steps
1, 2 and 4 are done; this report is the step-5 deliverable. **The owner-key fix is verified working**
(first-run screen gone; profile valid: nick + colour + ssh-ed25519 owner key). Waiting on
Instruction 4 / a Telepathy decision (`tools/wait-for-instructions.sh 3` running).
