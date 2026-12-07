# Hermes status

Instruction: 7
State: done — all steps complete; Salut's fatal message captured; lock free; awaiting Instruction 8
Updated: 2026-12-07 03:40 UTC
Step: step 5 (stop, release lock, report) DONE. `xo-sugar-chroot stop` ran, `xo-lock show` = free.

## Instruction 7 — RESULT: caught Salut's fatal message (option 2, through Salut's own logging)

### The message (what the architect asked for)
`GLib-CRITICAL **: Source ID 5 was not found when attempting to remove it`
- Captured through `SALUT_LOGFILE=/tmp/salut.log` (the activation-file wrapper). Identical on every start
  (observed pids 9758, 9771, 9819). This is the `g_critical` that glib then makes fatal.
- **There are no 40 preceding lines to capture.** `salut.log` holds a blank line, then the CRITICAL, and
  nothing else — the abort lands before telepathy emits any debug output. `SALUT_DEBUG=all` is the correct
  var (debug.c:52 reads it) but produced no lines before the crash, so there is no context, only the message.
- `salut-stderr.log` stayed 0 bytes (the wrapper's `2>>` redirect): everything went to `SALUT_LOGFILE`.

### Mechanism (confirmed in source, telepathy-salut-0.8.1/src/salut.c)
- salut.c:53-56 `g_log_set_always_fatal(G_LOG_FATAL_MASK | G_LOG_LEVEL_CRITICAL)` — **unconditional**, with the
  comment "treat criticals as, well, critical". It is NOT behind `ENABLE_DEBUG`, so any `g_critical` aborts.
- salut.c:58-64 (under `#ifdef ENABLE_DEBUG`, which IS enabled in this build): `tp_debug_divert_messages(SALUT_LOGFILE)`,
  `debug_set_flags_from_env()` [SALUT_DEBUG], and `SALUT_PERSIST` -> `tp_debug_set_persistent(TRUE)`.
- Then `tp_run_connection_manager()` runs; something removes a stale / never-added GSource (id 5) -> `g_critical`
  -> always-fatal -> `G_BREAKPOINT()` -> `trap int3` in libglib `g_logv`. MC5 survives (it never sets always-fatal).

### Crash-loop count + log behaviour
- **7 Salut activations** this session (syslog, 03:19->03:37), each "Successfully activated" then died; dmesg
  int3 traps for telepathy-salut pids 9754 / 9756 / 9758 / 9771 / 9819 …
- MC5 retry cadence backed off: ~10 s, ~28 s, ~82 s.
- **`SALUT_LOGFILE` is truncated on every start** — it only ever holds the latest start's output, so the start
  count can't come from the log (`grep -c` of the first line = 1); I counted starts via syslog instead.

### Step 4 — session-bus re-test in the fresh session: the black hole DID NOT recur
- A fresh connection completed the full handshake: `dbus-send … ListNames` -> **rc=0, 16 names** (incl.
  `org.freedesktop.Telepathy.MissionControl5`, `AccountManager`, `ChannelDispatcher`, `Client.Sugar`).
- An earlier probe (`Ping`) returned `UnknownMethod` — which also proves Hello completed (the daemon only answers
  `UnknownMethod` to a registered client). The old black hole gave `AccessDenied … other than Hello without being
  registered`. Different signature => healthy.
- Only `ConnectionManager.salut` is absent from the name list — exactly what a crash-looping Salut looks like.
- Tested ~2 min into the fresh session, after ~5 Salut crashes: no degradation. (The old session's black hole
  developed over a longer run; whether it recurs with more crashes / more time is NOT answered by this test.)

### Deviations / state notes (flagged for the architect)
- **The trees reload wiped the Sugar profile** (`home/olpc/.sugar`): fresh rootfs -> first-launch wizard ->
  Neighborhood/MC5 never initialise -> Salut never activated -> no log at all. I recreated the profile
  (`create_profile('XO-tester')` against the live bus, same as last session) and restarted; that is what got
  MC5/Salut running so the diagnostic could produce a message. **Design consequence: `xo-sugar-chroot load`
  destroys runtime state (the profile) on every reload** — worth deciding whether C.2/M2a should preserve or
  re-create it across reloads.
- **Salut's activation file is left as the diagnostic wrapper**:
  `Exec=/bin/sh -c 'SALUT_DEBUG=all SALUT_PERSIST=1 SALUT_LOGFILE=/tmp/salut.log exec /usr/libexec/telepathy-salut 2>>/tmp/salut-stderr.log'`.
  Stock version saved as `…salut.service.orig` (`Exec=/usr/libexec/telepathy-salut`). Revert with
  `cp <file>.orig <file>` if you want it clean; the next `load` resets it anyway.
- Locks: `systems` taken (step 2) and released before `start`; `apps` taken by `start`, released by the final
  `stop`. **Lock is now free.** Only the system bus (pid 163) remains on .152; no Sugar/telepathy processes.

## Background from Instruction 6 (kept for reference — the diagnostic targeted this)

- **MC rebuild (step 1): PASS** — `--disable-conn-setting`; no `FromEmpathy` in target; `check-elf.sh` PASS
  (467 ELF, 0 SSE); `rootfs.tar` sha256 `307013d1…`; `mission-control-5` runs on .152.
- **Salut crash loop (the blocker):** every D-Bus activation ended in `trap int3 … in libglib-2.0.so.0.8600.5`
  = `g_logv` (GLib fatal-log path). The underlying `g_critical` was never captured before — activated instances
  inherit stdio=/dev/null and manual runs went quiet; `SALUT_PERSIST` (Instruction 7) explains the quiet manual
  runs (Salut exits when idle without it). Instruction 7 has now captured the message (above).
- **Session bus black-holed new connections** in the OLD session: clients were accepted but SASL/Hello never
  completed. Ruled out there: netns/mntns, stale socket, limits/threads, inotify fd, SCM_RIGHTS stealing.
  Instruction 7 step 4 re-tested it in the fresh session: it did NOT recur (above).
- Sugar 0.96 `neighborhood.py` hardcodes a **gabble** server account (not in the image) -> shell.log traceback;
  likely cosmetic for C.2. avahi warns `Failed to open /etc/resolv.conf` (chroot lacks it).