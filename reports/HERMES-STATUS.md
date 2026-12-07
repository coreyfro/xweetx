# Hermes status

Instruction: 6
State: blocked — step 2 (C.2) needs an architect/owner decision on telepathy-salut
Updated: 2026-12-07 01:42 UTC
Step: step 1 (MC rebuild) DONE + PASS; step 2 (C.2) blocked on the salut crash loop; options below

## Step 1 — Mission Control rebuild on the Pi: DONE (PASS)

- `make O=output/xo1 telepathy-mission-control-dirclean && make O=output/xo1` → exit 0
  (tmux `mc6`, log `build-logs/instr6-mc-rebuild-2026-12-06.log`).
- `--disable-conn-setting` present in MC's configure line (grep of the log).
- `grep -rl FromEmpathy output/xo1/target/usr` → nothing.
- `scripts/check-elf.sh ../buildroot xo1` → PASS (467 ELF files, 0 SSE issues).
- `output/xo1/images/rootfs.tar` regenerated: 149002240 bytes, sha256 `307013d1407aa502…`.
- **Fix verified on hardware**: `mission-control-5` now runs on .152 (it previously died on the missing
  GSetting / `FromEmpathy` schema bug). The architect's a37883a works.

## Step 2 — C.2 on xo1-sys (.152): BLOCKED on telepathy-salut

Drive reloaded with the new rootfs.tar; `xo-sugar-chroot` copied to the card (sha256 `39d09e58…` both ends);
profile `XO-tester` recreated; Sugar session up. Of the three C.2 processes:

- `mission-control-5`: **running** (pid 7962), registered on the session bus (`:1.4`), still functioning.
- `avahi-daemon`: **running** (pid 7930, `[xo.local]`).
- `telepathy-salut`: **NOT running — deterministic crash loop.** Every D-Bus activation ends in
  `trap int3 ... in libglib-2.0.so.0.8600.5[62035]` = `g_logv+0x355`, the GLib fatal-log path. MC5 retries
  activation every ~30–60 s (syslog: 00:26:18, 00:26:22, 00:26:32, 00:27:00, 00:28:22, 00:32:26 …); 6 traps in
  the fresh session (pids 7964, 7971, 7974, 7976, 8151, 8175) + 7 in the prior one. Mechanism established from
  source: `telepathy-salut-0.8.1/src/salut.c` calls `g_log_set_always_fatal(... | G_LOG_LEVEL_CRITICAL)`
  (circa-2011 convention); under glib 2.86.5 **any** `g_critical` becomes fatal → `G_BREAKPOINT()` → int3.
  MC5 survives because it does not set that. The underlying `g_critical` message has never been captured:
  activated instances inherit stdio=/dev/null from the daemon; manual runs exit(1) silently or trap.

Secondary (not the C.2 blocker, but it hampers diagnostics): the session bus **black-holes new connections**.
New clients are accepted at the kernel level and the daemon accepts + reads them (new fd, added to epoll, wakes),
but it never completes SASL/Hello — raw probe: no reply to `\0` in 10 s; `dbus-send` as olpc:
`AccessDenied: Client tried to send a message other than Hello without being registered`. Existing connections
(Sugar, MC5, datastore) keep working. Survives a session restart (reproduced on a fresh bus). Ruled out by
measurement: netns/mntns split (all processes share `net:[4026531833]`), stale/replaced socket file (single
listener, correct inode), daemon limits/threads (1 thread, healthy `epoll_wait`), the inotify fd (legitimate
dbus `dir-watch-inotify` on config dirs — red herring), SCM_RIGHTS fd stealing (no other holder of the
listener). Correlation hypothesis (unproven): the repeated abrupt salut deaths degrade the daemon.

C.2 requires all three processes running + F1 Neighborhood / F3 home screenshots → **blocked on salut**.

## Options (rule 6 — I make no source changes of my own; architect/owner decides)

1. **One-line patch to `salut.c`**: drop `G_LOG_LEVEL_CRITICAL` from `g_log_set_always_fatal` → the fatal
   message is no longer swallowed → identify the real `g_critical`, then fix the actual cause. Most direct.
2. **Diagnostic run, no source change**: mask salut's `.service` file, restart (stops the crash loop and may
   let the bus recover), then run salut manually with stderr→file to capture the message. More steps; depends
   on the bus being healthy for a manual run.
3. **Upgrade telepathy-salut** to a release that supports modern glib. Bigger change, wider blast radius.

Recommendation: option 1 (optionally combined with 2 to capture the message first) — reveal the `g_critical`,
then decide the real fix.

## Instruction 6 step 6 (new, owner 2026-12-07 ~01:45 UTC): F paused, .152 shared

- F.a–F.c paused (owner): .118 is locked and OLPC's unlock firmware is behind a password. .118 goes back to
  being the stock 8.2 control (`Host xo1-82`, read-only). One BEETX XO-1 today: **.152, shared by both agents**
  under `xo-lock` (rule 10). The F.a–F.e text stays in git history (commit d2d9b85).
- **Pending mechanical step**: copy the updated `xo-sugar-chroot` to the card — it now takes `XO_SUGAR_LABEL`
  (default `XOSUGAR`), repo sha256 `6a77343e…` (commit ca79e73); the card still has the old `39d09e58…`. I will
  do this with the identity guard + sha256 both ends the next time the XO is needed.
- **Lock discipline**: hold the lock only while actively using the XO (a run, a boot series, the geode trial),
  with a fitting TTL, and release between steps so the apps agent gets its turn. Each take/release noted here.

## Lock / session state on .152 (as of 01:42 UTC)

- Lock: `apps` — my Sugar run (by design, `xo-sugar-chroot start` takes it as "apps"); taken ~00:30 UTC,
  expires ~04:29 UTC. I will release it when I am not actively using the XO.
- Session processes: sugar-session 7934, dbus-daemon 7938, metacity 7944, gconfd 7948, datastore 7954,
  mission-control-5 7962, avahi-daemon 7930. Only the XOSUGAR drive is mounted (/dev/sda → /mnt/xosugar); the
  apps agent's XOMODERN drive is not present, so it is not currently on .152.
- Bootid 86b9f89e-0ce3-4945-aecb-3790812f86a9 (unchanged since the last session).

## Secondary findings (for the record)

- Sugar 0.96 `neighborhood.py` hardcodes a **gabble** "server account"; gabble is deliberately not in the
  image → a traceback in shell.log. Likely cosmetic for C.2; needs architect confirmation.
- avahi-daemon warns `Failed to open /etc/resolv.conf` (the chroot has no resolv.conf). Probably harmless for
  mDNS, but worth a look before M2a.
- shell.log `ServiceUnknown: The name :1.x was not provided by any .service files` = pending calls to salut's
  dead connection names — downstream of the salut crash, not independent.

## Decision needed

How to proceed on telepathy-salut (options 1 / 2 / 3 above)? Everything else in Instruction 6 (M2a, D, E) is
gated on C.2, which is gated on this.