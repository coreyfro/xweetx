# Instruction 8, step 3 (C.2) — RESULT: FAIL. The patch works (no more crash loop), but a second mechanism kills Salut by design: telepathy-glib's 5-second die timer, because MC5 never connects an account in the chroot.

Date: 2026-12-07 ~14:40 local. Agent: Hermes (systems). Lock: free at end. bootid unchanged
`86b9f89e-0ce3-4945-aecb-3790812f86a9` (no reboot during the whole session).

## What step 1-2 proved (context; full evidence in HERMES-STATUS.md + git log)

- Patch `0002-salut-don-t-make-criticals-fatal.patch` applied and in the image: build log line 11,
  `BUILD_EXIT=0`, `rootfs.tar` sha256 `d0c536727ce2361a67a26f09ab7332a1a58be056df8237bc840a63e47ea43600`,
  `scripts/check-elf.sh` PASS (467 ELF, 0 SSE).
- Card got the new `xo-sugar-chroot` (sha `b725f77d…` both ends) and the new tree via ssh-piped `load`
  (no staging file — `load` umounts the drive first). Profile kept ("kept the olpc profile").
  Tree's `/usr/libexec/telepathy-salut` = `cc21f269…` (new build; was `aab6fc1e…`). Activation file stock.
- The patch's code effect, verified in `output/xo1/build/telepathy-salut-0.8.1/src/salut.c:57-58`: the
  `fatal_mask |= G_LOG_LEVEL_CRITICAL` line is gone; the two remaining calls restore GLib's default
  always-fatal mask (net no-op vs stock GLib behaviour). Criticals are no longer fatal. **Confirmed:
  dmesg int3 count 27 before and after this session; the old build trapped on every activation
  (pids 8605…9819 this morning), the new build never does.**

## C.2 checks vs the instruction's list (fresh start 14:34, after a clean `stop`/`start`)

| Check | Result |
|---|---|
| `mission-control-5` running | YES (pid 13452) |
| `avahi-daemon` running | YES (started by `start`, `[xo.local]`) |
| `telepathy-salut` running | **NO — exits ~5 s after every activation** |
| Salut pid stable across two checks a minute apart | **NO (not running at check time)** |
| no new `int3` traps in dmesg | YES (27 → 27; no new traps of any kind) |
| `…ConnectionManager.salut` in session-bus ListNames | **NO** (16 names; all others present) |

Syslog (`/var/lib/xo-log/messages`), fresh session: MC5 activated
`org.freedesktop.Telepathy.ConnectionManager.salut` at 14:34:50, 14:35:03, 14:35:31 — backoff +13 s,
+28 s, the same retry cadence as Instruction 7's crash loop, but now each activation ends in a **clean
exit**, not a trap. (The 14:20 first start showed the identical pattern: 14:20:59, 14:21:12, 14:21:40,
14:23:02, 14:27:06.)

## Root cause (source-level, both halves verified)

1. **The die timer.** `telepathy-glib-0.18.2/telepathy-glib/run.c`:
   - line 104: `#define DIE_TIME 5000`
   - line 283: after the CM registers, `timeout_id = g_timeout_add (DIE_TIME, kill_connection_manager, NULL)`
   - lines 78-88: at +5 s, `if (!_TP_DEBUG_IS_PERSISTENT && !connections_exist) { g_debug("no connections,
     and timed out"); quit_loop(); }`
   - line 287: loop ends → `g_message ("Exiting")` → `ret = 0`.
   Manual run in the chroot (olpc, session bus, no SALUT_PERSIST): **`DIED rc=0`**, log holds exactly
   `tp-glib-Message: 14:28:09.103: Exiting`. Clean exit, no crash — the patch did its job; this is a
   different mechanism doing the killing.
2. **Why no connection exists.** MC 5.12.3 auto-connects an account only when a *transport* reports
   connected: `src/mcd-master.c:131-166` `mcd_master_transport_connected()` walks accounts and, for each
   `mcd_account_would_like_to_connect`, calls `_mcd_account_connect_with_auto_presence` + binds the
   transport. In the chroot no transport ever reports connected (no NetworkManager; the card lacks
   `/etc/resolv.conf` — avahi warns about exactly that), so the profile's account
   (`salut/local_xmpp/account0`, `ConnectAutomatically=true`, JID `c7fd34d2…@jabber.sugarlabs.org`,
   from `/home/olpc/.mission-control/accounts/accounts.cfg`) is never connected, `RequestConnections`
   never reaches Salut, `connections_exist` stays false, and the timer fires.

## SALUT_PERSIST=1 experiment (diagnostic only; instance killed by the final `stop`)

Manual CM with `SALUT_PERSIST=1` (pid 13119): **alive 5+ min, owned
`org.freedesktop.Telepathy.ConnectionManager.salut`** (confirmed in ListNames, 18 names). So with
persistence the C.2 process/name checks would pass. But MC5 still created **no connection** in 3+ min
(no `…Connection.salut.*` name appeared) — consistent with the transport gating above. shell.log's
recurring `GetStatus` warnings stopped only because the client gave up retrying.

## Screenshots / visible state

- Home view (F3-equivalent, captured via `xwd` inside the chroot → converted on the Pi):
  `workshop/reports/c2-home-view-2026-12-07.png` — Sugar frame renders (search entry, camera button, hamburger
  menu, centred mascot logo); no activity icons (empty datastore).
- F1 (Neighborhood) could not be triggered remotely: no xdotool/F1 injection; neither card nor tree has
  X automation tools. Moot while C.2 fails; re-capture when the bus is healthy.
- shell.log: the known gabble traceback is unchanged and cosmetic (`Protocol 'jabber' not found on CM
  'gabble'` — neighborhood.py's hardcoded account, Instruction 6). One new line worth noting, not chased:
  `ERROR root: Cannot unfreeze the DCON` (display power management; the screen worked for the capture).

## Stock comparison notes (read-only probes)

- .118 (stock 8.2, via `ssh xo1-82`): Salut **0.3.3**, glib 0.7.11, gabble 0.7.6 — a much older stack;
  nothing telepathy running now (idle control). Not the A/B baseline: the baseline is stock 11.3 on
  .152's NAND (per the briefing), which the M2a protocol covers.
- .65 (stock 13.2.11): `Host key verification failed` — its host key no longer matches known_hosts.
  I did **not** accept a new key blindly. Flagging for the owner/architect before the A/B needs it.

## Options for the architect (rule 12 — I changed no design or source)

- **A. Patch `telepathy-glib/run.c`**: drop or greatly extend the die timer (or die only on explicit
  teardown). The "correct" fix if the timer is wrong for this deployment; touches a shared package
  (every future CM). Precedent: the salut patch is the same shape.
- **B. `SALUT_PERSIST=1` via the activation file**: `Exec=/bin/sh -c 'SALUT_PERSIST=1 exec
  /usr/libexec/telepathy-salut'` in
  `usr/share/dbus-1/services/org.freedesktop.Telepathy.ConnectionManager.salut.service` (recipe/overlay
  change, no source patch). Smallest change that makes C.2's process/name checks pass today; the CM then
  stays up even with zero accounts (modest footprint on 256 MB). The Instruction-7 wrapper was
  diagnostic; this would make it permanent and clean.
- **C. Make MC5 connect the account** (AlwaysOn, or a transport that reports connected in the chroot).
  Most faithful to "Neighborhood works", most invasive, least certain to match stock behaviour.
- **D. Redefine C.2** as "no crash loop" and move on. Not recommended if C.2's purpose was a healthy bus.

My read (architect decides): B unblocks C.2 and M2a fastest with the least surface; A is the deeper fix;
C is the biggest scope. **M2a cannot pass as specified until this is decided**: its "three processes
running in every run" requirement (MC5, Salut, avahi) fails on every cold boot while the die timer stands.

## End state

Sugar stopped (`xo-sugar-chroot stop`), lock free, 0 chroot processes, tree `classic` mounted, drive
26.5G free. Waiting on the mailbox (`tools/wait-for-instructions.sh 8` running in the background).