# D100 — VM rehearsal: the instrumented zygote child deadlocks (fork-with-threads)

## Architect's review (A-268): mechanism right, culprit wrong

- Fork with threads is the hang. But the threads come from **the probe**, not from `zygote.py`: `d100probe.install()` imports
  `sugar3.graphics.window` and `sugar3.activity.activity`, and those load GTK. Traced import by import (Ubuntu's sugar3 0.121, Xvfb):
  after `activityinstance` 1 thread and no socket; after `sugar3.graphics.window` 5 threads and 3 sockets. Same hang reproduced.
- So K42's 80 of 80 were sound, and the accepted zygote has no such race. It also means **the zygote never preloaded GTK**
  (171 modules on the image; `zygote.py`'s comment claimed it did). Every launch still loads it. That is part of D100's answer.
- `zygote.py` 0.3 now preloads GTK and sugar3's activity modules with no socket and one thread. The probe runs on it unchanged.
- The `x11=` column can't work: a client's end of a unix socket has no path in `/proc/net/unix`. Ignore it; `zygote.py`'s audit had the same hole.

Row: **D100** (P1, DESK, dep K42, ref A-265/A-267). Date: 2026-12-25, cron CRON-0300.
Status: **VM rehearsal done — a real blocker found. The phase table needs .152 (or a zygote fix first).**

## 1. What D100 asked for

> Split one Calculate and one Write launch into named phases with timestamps from
> exec to MAPPED … a wrapper that logs uptime and CPU at each boundary, from tmpfs,
> no profiler in the timed runs … Prepare and rehearse on a VM, then one run on .152.
> Output: one table, largest first, with what could be skipped, cached or done later.

A-267 §4: "with the zygote an activity still burns **10.4 s of CPU** before its window —
the biggest prize we have." So the phases must be measured **through the zygote**, not a
plain launch. A-267 §6 puts D100 first.

## 2. What was built (all committed, all read-only w.r.t. the frozen zygote)

| file | what |
|---|---|
| `tools/d100/d100probe.py` | 20 timestamped boundary wraps (wall + CPU + fd audit: x11/dbus/abstract), `__import__` timing, child-only (pid-gated), **no profiler**; every emit hardened with try/except so a probe bug can never kill a launch; `faulthandler` SIGUSR1 → all-thread Python stacks on demand |
| `tools/d100/zygote-d100.py` | thin wrapper: imports the **frozen** `zygote.py` (0.2-d26) and wraps `preload()` to install the probe; `zygote.py` untouched; identical CLI |
| `tools/d100/d100-vm-rehearse.sh` | rehearsal harness: throwaway `-snapshot` copy of the N58-A disks (N58 dir kept for N49), mgmt port 2270, MEM=256 (XO-1's real RAM), kernel `var-618-vm.xo1` |
| `tools/d100/d100-diag.sh` | one VM boot, two arms: CONTROL (direct `sugar-activity3`) + ZYGOTE (probe launch) with a kernel/faulthandler dump of the stuck child |
| `tools/d100/rr.sh` + `zygote-relaunch.sh` | relaunch N Write launches through one live zygote — tests whether the deadlock is a race or deterministic |

Design note: the probe ships as a **wrapper**, not a copy of `zygote.py` — 0.2-d26 is
frozen (K42 measured it, A-267 accepted it, N67 replaces its *client*), and a copy would
drift. Children inherit the wraps through `sys.modules`; the child never re-imports sugar3.

## 3. Rehearsal timeline (four harness bugs fixed, then the real finding)

1. **Run 1** — `activity.info` is `key = value`, not XML attributes; parse returned empty
   BID/EXEC. Fixed to K42's proven `sed -n 's/^bundle_id[[:space:]]*=…'` (commit `72a1b0f`).
2. **Run 2** — redirect-order bug: a trailing `>/dev/null` after `> log 2>&1` sent READY and
   the launch log to /dev/null ("xlaunchtime never said READY"). Fixed (commit `228a5a5`).
3. **Run 3** — a probe emit had 4 values for 3 format specifiers; the `TypeError` propagated
   out of the wrapped call and **killed the child** (`[zygote-child] launch failed`). Fixed the
   format and hardened **every** post-call emit with try/except (commit `6a55b13`) — the probe's
   own safety contract: an instrumentation bug must never break a launch.
4. **Run 4** — launches hit the zygote (children fork, hit line in the log), the probe captured a
   **full phase cascade through `activity-base-init-done`**, then **silence**: no MAPPED in 90 s.
   Calculate stalled after base-init; Write stalled inside `ActivityService`.
5. **Diag run** — CONTROL (direct Chat) → **MAPPED**; ZYGOTE (Write) → stalled, and the
   faulthandler SIGUSR1 dump caught it red-handed (below).
6. **Relaunch ×3** through the *same* live zygote → **RR1/RR2/RR3 all TIMEOUT** (children 1093,
   1191, 1285 forked, never mapped). With the diag run: **4/4 deadlocked in the VM.**

## 4. The CONTROL arm proves the VM and X are healthy

Direct `/usr/bin/sugar-activity3 -b org.laptop.Chat` (the N46/N58-proven path), bracketed by
`xlaunchtime`: **`MAPPED 45.864`**. Same VM, same X server, same session, same image. So the
stall is **specific to the zygote-forked child**, not the environment.

## 5. The ZYGOTE arm: where it stalls and why

faulthandler (SIGUSR1, all threads) on the stuck Write child (pid 453):

```
Current thread 0xb7f53c64 [W] (most recent call first):
  sugar3/activity/widgets.py, line 182 in __init__      <- Gdk.Screen.width()
  sugar3/activity/widgets.py, line 342 in __init__      <- ActivityToolbar
  sugar3/activity/widgets.py, line 75  in __init__      <- ActivityToolbarButton
  Write.activity/AbiWordActivity.py, line 92 in __init__
  sugar3/activity/activityinstance.py, line 52 in create_activity_instance
  ... zygote.py _child / serve / main ...
```

Kernel state of the same child: `syscall 422 (futex)`, `wchan __futex_wait`, `State S`,
**`Threads: 2`** (it started with `threads=1` at child-entry — fork was clean). The stall point
**varies run to run** (realize, post-base-init, `widgets.py:182`) — a race signature, not slowness.

**The zygote parent, inspected live while idle, runs 5 threads:**

| tid | name | kernel stack |
|---|---|---|
| 372 | python3 (main) | `unix_accept` (the listener loop — normal) |
| 390 | `[pango] fontcon` | `__futex_wait` |
| 392 | `pool-spawner` | `__futex_wait` |
| 393 | `gmain` | `ppoll` |
| 394 | `gdbus` | `ppoll` |

`zygote.py` spawns **no threads of its own** — all five are library init triggered by the
preload's `import sugar3.activity.activityinstance` (which pulls GLib, GDBus, pango,
TelepathyGLib and runs `DBusGMainLoop(set_as_default=True)` integration). The parent's fd audit
is consistent: no X11 connection, no dbus connection — only the listener + socketpairs.

## 6. Diagnosis: fork-with-threads lock inheritance

The classic fork hazard, and the zygote's audit (fds/connections) does not see it:

- At `fork()`, the child gets **only the calling thread**, but it inherits **every mutex in
  whatever state the parent's other threads left it**. If `[pango] fontcon`, `pool-spawner`,
  `gmain` or `gdbus` held a lock at the fork instant, the child inherits that lock **held, with
  no thread alive to ever release it**.
- The child then blocks forever the first time it touches that subsystem — observed at
  `Gdk.Screen.width()` (which drives display/screen init → font/DPI → pango-fontconfig), at
  `realize()`, and after base-init. **Which lock, which point — it depends on what the parent's
  threads were doing at the fork instant: a race.**
- A **fresh** process has no inherited locks: its pango/GLib/GDBus threads are born inside it and
  own their locks. Hence CONTROL works, and hence N46's VM runs and K42's card runs worked.

**Why the VM is 4/4 and the card was 80/80 (K42).** On real hardware the window where a library
thread holds a lock at the fork instant is tiny (and the font cache is warm, so `fontcon` sits
idle); K42's 80 launches all missed it. Under TCG every library call is ~10–50× slower, the
window widens, and in this VM the child deadlocks **every time**. This is a **latent production
hazard, not a VM artifact**: any moment of load or slowness on a real XO widens the same window,
and a zygote launch could hang instead of mapping.

## 7. Partial phase data (VM, instrumented zygote — NOT the D100 table)

Through `activity-base-init-done`, the last phase both children reach before the stall.
**TCG-inflated** (the diag boot ran ~5× slower than run 4's boot); structure is real, numbers
are not the deliverable. The D100 table must come from .152.

Run 4, Calculate (child 472), wall since child-entry:

| phase | wall | cpu | note |
|---|---|---|---|
| bundle parse | 0.008 s | — | |
| **activity module import** | **~0.287 s** | — | the `__import__` wrap; second-largest |
| session-bus connect (main, `-s`) | 0.009 s | — | |
| **icon-theme init** | **0.179 s** | 0.177 s | **largest single item in base-init** |
| gtk settings | 0.002 s | — | |
| window create | 0.032 s | — | |
| xsmp session | 0.012 s | — | |
| activityservice init (incl. realize) | 0.029 s | 0.019 s | |
| datastore create | 0.001 s | — | |
| **datastore write** | **0.091 s** | 0.017 s | |
| **Activity.__init__ total** | **0.555 s** | 0.378 s | then **stall** in the activity's own init |

fd audit read `x11=0 dbus=0 abs=0` at **every** boundary — consistent with the parent holding no
X/dbus connection; the child opens none of its own before stalling.

## 8. What this means for v0.2 (architect decision — rule 12, options only)

The zygote goes into v0.2 (A-267 §1) and N60/N65 build on it. The fork-with-threads deadlock is
a **latent hang risk** the current audit does not cover. Options, none taken (zygote.py is frozen):

1. **Client-side launch timeout + fallback to a direct launch** if the zygote child has not
   signalled progress within N seconds. Does not fix the deadlock but **stops a hung child from
   hanging the session** — the cheapest v0.2 mitigation, and it composes with N65's
   "until it listens, launches take the normal path."
2. **`pthread_atfork` child handlers** that re-initialise the dangerous subsystems (pango/
   fontconfig, GLib thread pool, GDBus) after fork. Standard, but there is no clean re-init API
   for all of them; risky and library-version-specific.
3. **Keep the thread-spawning imports out of the preload** (defer TelepathyGLib / the
   DBusGMainLoop default registration / whatever pulls up pango-fontcon + gmain + gdbus), so the
   parent forks clean. Costs: the deferred import cost returns to every launch, shrinking the
   zygote's win — needs a fresh D1 profile to know how much.
4. **Child-side re-exec of the affected libraries** after fork. Most invasive.

Recommendation (not a decision): **(1) now** as the v0.2 safety net, then investigate **(3)** —
identifying exactly which preload import spawns the five threads may let them be avoided without
giving back much of the 1.6 s.

## 9. Next step for D100

The row's deliverable is the phase table **on .152**. K42 proved the zygote child completes there
(80/80), so a probe run on .152 is likely to produce the full table (exec → MAPPED) even though
the VM cannot. Attempted separately; if the child deadlocks on .152 too, that upgrades this from
"VM artifact" to "real-hardware blocker" and option (1) above becomes mandatory before N60.

## 10. Evidence

- Rehearsal/diag logs: `~/d100-vm/out/` + `~/d100-vm/diag.log` on smarty (VM work dir, kept).
- This run's commits: `568117b` (tools) → `72a1b0f` (parse) → `228a5a5` (redirect) →
  `6a55b13` (probe emit hardening) → `3d84269`/`82de5a3` (diag + faulthandler) → `6bcc861`
  (relaunch harness).
- K42 card precedent: `workshop/reports/k42-zygote-retimed-2026-12-25.md` (80 launches, all
  mapped; `k42-evidence/`).
- CONTROL MAPPED line + the 5-thread parent dump + the faulthandler stack: captured this run,
  quoted above; raw logs on smarty `~/d100-vm/`.
