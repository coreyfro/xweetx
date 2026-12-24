# D21 — WP-13 zygote prototype: mechanics PROVEN on the desk (2026-12-16)

Task: `workshop/TASKS.md` row D21 (P2 DESK, A-87): "a launcher that preloads Python +
sugar3 + GI up to before `Gtk.init_check()` and forks per activity (A-49's X-socket
hazard), falling back to a normal launch on any error; prove the mechanics in the
v02chat target tree under qemu-i386 against an Xvfb (Calculate opens from a fork);
no timings (they come from the card)."

**Status: DONE — verdict ALL-PASS (11/11 markers).** Code: `tools/wp13-zygote/`.
Evidence: `workshop/reports/d21-zygote-evidence-2026-12-16/` (run of 2026-12-17 05:14 UTC on
smarty, `evidence-20261216-211404`; harness scratch: smarty
`~/Build/Apps/scratch/d21-zygote/`). No card contact; no image/recipe/kernel/Sugar
source changes (rule 12 untouched); no timings recorded (per D21 — they come from
the card, K8).

## 1. What was built

| File | Role |
|---|---|
| `tools/wp13-zygote/zygote.py` | The resident zygote: preloads the shared import cost, audits itself connection-free, then serves fork-requests on a unix socket. Each request forks a child that calls `sugar3.activity.activityinstance.main()` with a crafted argv — the exact entry point a normal launch execs (`sugar-activity3` is a two-line wrapper around it) — so the child runs the real code path minus the imports. |
| `tools/wp13-zygote/zygote-launch.py` | Launcher side: asks the zygote; on ANY error (socket missing/refused, timeout, bad reply, reported fork failure) falls back to a normal launch — the desk equivalent of `activityfactory._create_activity()`'s Popen (same cwd, close_fds, /dev/null stdin, log file). |
| `tools/wp13-zygote/d21-proof.sh` + `d21-inner.sh` | The proof harness (outer: Xvfb + dbus-run-session + cleanup; inner: the four proof steps). Runs entirely on smarty against `output/xo1-v02chat/target`. |
| `tools/wp13-zygote/d21-datastore-stub.py` | Desk-only fixture: minimal `org.laptop.sugar.DataStore` (create/update/delete/get_properties) + zero-account `org.freedesktop.Telepathy.AccountManager` (ValidAccounts=[]). See §5 — on an XO both services exist; the stub exists only because the desk bus has no shell. NOT part of any image. |

Preload content: the stdlib slice of the launch path plus one import —
`sugar3.activity.activityinstance` — whose module level pulls in `activity.py`:
gi.repository.{GLib,GObject,Gdk,Gtk,TelepathyGLib}, cairo, the dbus bindings,
SugarExt and the whole sugar3 BODY (util, power, profile, presence,
activityservice, graphics.*, datastore, bundle.*, env). That is the GI ~51% +
STDLIB ~32-34% + BODY ~15% of the D1 card profile (`workshop/reports/d1-import-cost-by-cause-2026-12-16.md`),
preloaded once and shared by every fork via CoW. 171 modules after preload.

## 2. The A-49 X-socket hazard — how the design obeys it, and the proof

A-49's rule: **fork before `Gtk.init_check()`, or preload up to it and no further.**
Forking after an X (or session-bus) connection is established shares that socket
between parent and child — two writers on one X connection corrupt the protocol.

Design: the zygote's preload imports but never connects — typelib parsing and
module import open no display; `DBusGMainLoop(set_as_default=True)` (run by
`activityinstance` at module level) only registers main-loop integration;
`SessionBus()` is lazy per process. All display/bus connections happen fresh inside
each forked child (GTK init happens at the first widget — `Window.__init__` inside
`Activity.__init__`). The zygote then **audits its own fds against /proc/net/unix**
and fails closed (exit 2) if any X11-unix connection leaked into the preload; bus
connections are a loud warning (a held bus connection would be inherited by every
child — same hazard class).

Measured (evidence `zygote-audit.txt` / `proof.log`):

```
[zygote] PRELOAD-COMPLETE modules=171
[zygote] AUDIT: socket_fds=0 named_sockets=0
[zygote] AUDIT: no X11 connections, no dbus connections
```

Zero socket fds of any kind after the full preload — the hazard is not merely
handled, the preload provably holds nothing to share.

## 3. Proof run — environment and results

Environment: smarty, v02chat target tree (`output/xo1-v02chat/target`, Python
3.14, activities installed), `qemu-i386 -cpu pentium2 -L <target>`, Xvfb :97,
fresh `dbus-run-session` bus, Calculate from `/usr/share/sugar/activities/Calculate.activity`
launched exactly as the shell would (`-b org.laptop.Calculate -a <hex id>
calculate.Calculate -s`, per `get_command()`).

| Marker | Result | Evidence |
|---|---|---|
| STUB-START | PASS | `stub.log` (STUB-READY, both names) |
| ZYGOTE-START | PASS | `zygote.log` PRELOAD-COMPLETE + LISTENING |
| AUDIT | PASS | §2 above |
| ZYGOTE-LAUNCH-1 | PASS | `launch1.log`: "ZYGOTE: launched calculate.Calculate activity_id=e48b825512f4 (pid 3976155)" |
| WINDOW-1 | PASS | `win-1.named`: `0x200002 "Calculate Activity": ("sugar-activity3" "Sugar-activity3") 1024x600+0+0` |
| LINEAGE-1 | PASS | `ps1.txt`: child 3976155's PPID = 3976123 = the zygote; the child never execs (its cmdline is still `zygote.py` — the preloaded memory IS the process) |
| ZYGOTE-LAUNCH-2 | PASS | `launch2.log` (second fork of the SAME zygote, after launch-1's child had run a full lifecycle and been killed) |
| WINDOW-2 | PASS | `win-2.named`: "Calculate Activity" window again |
| PER-FORK-FRESH | PASS | launch 1's X + bus connections did not leak into launch 2: it opened its own window, created its own journal object (`stub.log`: create d21stub0001…0003, one per launch) |
| FALLBACK | PASS | zygote `kill -9` → `launch3.log`: "ZYGOTE-MISS: ConnectionRefusedError … falling back to a normal launch" → "FALLBACK: normal launch started pid=3976254" |
| WINDOW-3 | PASS | `win-3.named`: "Calculate Activity" window from the fallback launch |

`VERDICT: ALL-PASS` (`proof.log`). The whole four-step run completed in seconds of
wall clock on smarty — noted only as harness behaviour, NOT as a performance
result (D21: timings come from the card).

## 4. Contract details the prototype shook out (for K8)

1. **`-b` is mandatory with `-s`, even when `-a` is given.**
   `activityinstance.main()` fills `options.bundle_id` from the bundle only when NO
   `-a` was passed; with `-s` (Calculate's exec line carries it) it then crashes
   `None.replace` in `get_single_process_path`. The shell's `get_command()` always
   sends `-b`, so real launches never hit this — but any future caller of
   `main()` must. (Upstream robustness note for the architect — a one-line default
   in sugar3 sources would fix it; rule 12, not done here.)
2. **Activity ids must be D-Bus-path-safe** (hex, no `-`): they become object-path
   segments `/org/laptop/Activity/<id>`; the shell's `create_activity_id()` is
   sha1-hex. A hyphenated id dies at `ActivityService` registration.
3. **The child must chdir to the bundle dir** before `main()` (that is the shell's
   `Popen(cwd=...)`; `main()` resolves the bundle from `os.curdir`).
4. **Shell-service dependencies of `Activity.__init__`**: (a)
   `org.laptop.sugar.DataStore` — `create(a{sv}sb) → s` (metadata mixes str values
   with an int timestamp, so dbus-python marshals the dict as `a{sv}`); the jarabe
   shell owns it on an XO. (b) `org.freedesktop.Telepathy.AccountManager` —
   `Properties.Get(ValidAccounts)`; mission-control owns it on an XO (the image
   ships it: `BR2_PACKAGE_TELEPATHY_MISSION_CONTROL=y` + its `.service` file;
   the desk bus cannot D-Bus-activate target service files because the daemon
   reads host service dirs). With zero accounts `presenceservice.get_activity()`
   returns None and sharing setup is a no-op. **Both exist on the card** — K8 needs
   no stubs; the stub is a desk-bus fixture only.
5. **Per-fork freshness is structural**: child imports mutate only the child's
   `sys.modules` (the zygote's copy is untouched by fork-COW), so every launch
   starts from the same clean preloaded base — proven by launch 2 opening after
   launch 1's full lifecycle.
6. The fallback contract deliberately does NOT cover errors inside a forked child
   (an activity that fails after fork would fail identically on a normal launch;
   falling back there would double-launch). Child failures surface in the per-launch
   log exactly like a normal launch's log.

## 5. What this does NOT prove (by design)

No launch-time or memory numbers — D21 says timings come from the card, and the
desk environment (qemu emulation, no real shell, stubbed services) cannot size the
win anyway. The zygote's value proposition (skipping the GI+stdlib+BODY slices per
launch) is measured by K8 on the card once the lane reopens (K8 needs D21 ✓ + O14).
What IS proven here: the mechanics — preload boundary, hazard-free fork, per-launch
isolation, fallback — on the real target tree, with the real activity, opening a
real window.

## 6. Reproducing

On smarty: `bash ~/Build/Apps/scratch/d21-zygote/d21-proof.sh` (scripts also in the
repo under `tools/wp13-zygote/`; the scratch copies were sha256-verified identical
to the repo at run time). Needs: the v02chat build tree, Xvfb, dbus-run-session,
xwininfo. Nothing touches the card, the images, or the build tree's inputs (read-only
use of `output/xo1-v02chat/target`).
