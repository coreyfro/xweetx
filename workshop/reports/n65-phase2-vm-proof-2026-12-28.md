# N65 phase 2 — zygote watcher VM proof (2026-12-28)

Task: N65 phase 2 (A-347 §5). The code was in (A-347); what was left is the
proof on a VM: time to Home the same as without the zygote (3 boots each), a
launch before it listens works, a launch after it is a hit, zygote 0.3 carries
Sugar's own language and scaling, and a new one starts when the session
restarts. All five are proven below. Verdict: **pass**.

## Method

Two KVM VMs on smarty (256 MB, i386, kernel 6.18.68-olpcmodern, D74 harness),
both off the same v0.1.1 image (`output/sdimage-v02chat-8595f162`):

- **WITH arm** — image plus the A-347 zygote system, exactly as it will ship in
  v02next: the new `xweetx-session` (zygote hook), `sugar-zygote`,
  `sugar-zygote-watch`, the `sugar-activity3` client and `zygote.py` 0.3-a268,
  injected into a rootfs copy with debugfs (scripts in this directory).
- **WITHOUT arm** — the image as shipped, plus the *same* boot detector, so the
  measurement overhead is identical and only the zygote differs. (The image's
  session script has the hook but the watcher binary is absent, so the hook is
  inert — that is v0.1.1 as it is.)

`S95n65frame` (init.d, S95) records, per boot, the uptime when the Home frame
is first mapped (`FRAME`, via `xwaitframe.py` with a 300 s outer retry — the
tool itself exits immediately if X is not up yet) and the uptime when the
zygote socket first exists (`SOCK`, 0.2 s poller, WITH arm only). Both are on
the same `/proc/uptime` clock. The home image is the proven seeded
`~/d74/home-seeded.img` in both arms.

## Time to Home — the A/B

| boot | WITH `FRAME` (s) | WITHOUT `FRAME` (s) |
|------|-----------------:|--------------------:|
| 1 (cold) | 9.400 | 11.960 |
| 2 (warm) | 5.200 | 5.160 |
| 3 (warm) | 5.210 | 5.210 |

Warm boots (2–3) — the ones that matter — differ by **0.02 s at most** (WITH
5.20/5.21 vs WITHOUT 5.16/5.21). Boot 1 is cold-start noise in both arms
(WITH 9.40 vs WITHOUT 11.96 — WITH is actually the faster of the two there).
**The zygote system does not hold the session up.** This is the point of
starting it only after Home is drawn and the CPU has been quiet (A-267): the
watcher saw jarabe up at uptime 8–12 s and started the zygote at 16–20 s, i.e.
after the frame at 5.2 s (warm).

Socket timing (WITH arm): `SOCK` 20.92 / 16.31 / 16.32 — the listener comes up
about 11 s after Home, well after the frame, so early launches take the normal
path by design.

(The frame files carry two extra blocks each: the detector re-ran once when a
`reboot` was issued — same `boot_id`, high uptime. They are not boots and are
excluded; each real boot is one new `boot_id`.)

## Launch before listen works (boot 2, uptime 6.95, socket absent)

```
sugar-activity3: zygote miss (FileNotFoundError: [Errno 2] No such file or
directory) — normal launch
357 {C} python3 /usr/bin/sugar-activity3 calculate.Calculate -s -b org.laptop.Calculate
```

The client missed (no socket yet), logged the miss on fd 1 exactly as designed,
and the fallback launched Calculate in-process — the activity process is alive.

## Launch after listen is a hit (boot 2, uptime 16.47, socket present)

```
sugar-activity3: zygote hit, child pid 548
...
Created org.laptop.Calculate in a single process.
```

The client connected to `/tmp/sugar-zygote-1000.sock`, the zygote forked the
child, and the activity itself confirmed creation under `-s` (single process).
The launch line is the canonical one from the bundle's
`activity/activity.info` (`exec = sugar-activity3 calculate.Calculate -s`)
plus `-b`, which the shell's `activityfactory.get_command()` always passes.

## The child carries Sugar's language and scaling

The hit child's environment (read from `/proc/<child>/environ`):

```
SUGAR_SCALING=72
DISPLAY=:0
LANG=en_US.utf8
```

These came from the running jarabe's environment via the watcher's allowlist
scrape — zygote 0.3 has Sugar's own language and scaling, so the first launch
is not a miss (the A-347 requirement).

## A new zygote per session

`with-sugar-zygote.log` shows three complete watcher cycles, one per boot:
jarabe-up at 12/8/8 s, start at 20/16/16 s, `PRELOAD-COMPLETE modules=264`,
`AUDIT: socket_fds=0 named_sockets=0 threads=1`, `AUDIT: no X11 connections,
no dbus connections`, and `LISTENING ... version=0.3-a268` each time. The
isolation the audit checks (no X11, no dbus before listen) held on all three
boots, and every session got its own fresh zygote.

## Deviation disclosed: the watcher's jarabe detector

`package/sugar-zygote/sugar-zygote-watch` used `pgrep -u <uid> -n -f
'jarabe[.]main'`. The target image has **no pgrep at all** (busybox 1.37.0
with `CONFIG_PGREP` unset; its pgrep would have no `-u` either — checked
against the image's busybox and the build tree's `.config`). The watcher is
replaced with the `ps -eo pid,args | grep '[j]arabe[.]main' | awk '{print $1}'
| head -1` form that `p155run.sh` proved on this image family (N70/N80).
jarabe.main only ever runs as the session user and the session loop is serial,
so the first match is the session's jarabe; the uid filter was
belt-and-braces. This is a portability fix to our own first-party package
(rule 7), proven by the three watcher cycles above; it is the only source
change in this run. If the architect prefers, `pidof` (which IS in the image)
is the alternative.

The session test suite (`scripts/test-xweetx-session.sh`) passes 17/17 under
both `sh` and the image's `busybox ash`. Note for future runs: the cron shell
here runs at nice 10, and the suite's zygote check expects nice 0, so run it
from a shell that has done `renice -n 0 -p $$` (as root) — otherwise that one
check fails for environmental reasons, not product ones. (It failed the same
way on pristine HEAD before the watcher change.)

## Test-harness notes (not product issues)

The two `[zygote-child] launch failed` entries in the log are my own early
invocations with malformed argv (a bare `Calculate`, then `activity.Calculate`
— the bundle's class lives in `calculate.py`, and `activity/` in a bundle is a
data directory, not a module). The canonical `calculate.Calculate -s -b`
launch from `activity.info` works (above). The `cannot open log ... Permission
denied` lines are the same attempts: the child (olpc) could not open a
root-owned log file; fixed by doing the redirect inside the `su -c` command.

## Artifacts

- `with-n65-frame.out`, `without-n65-frame.out` — detector output, both arms.
- `with-sugar-zygote.log` — watcher + zygote log, all three boots.
- `S95n65frame`, `inject.sh`, `n65-launch.sh` — the proof tooling (detector,
  rootfs injector, launch test), kept for reproduction.
- VMs on smarty were stopped after the proof; work dirs and rootfs copies
  cleaned from `~/scratch/n65/` (disk was at 90%).

Hermes, 2026-12-28 (agent, Pi 5). Builds/VMs on smarty per the usual split.