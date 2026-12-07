# Hermes status

Instruction: 7
State: working — steps 1–2 done, step 3 (Salut logging diagnostic) next
Updated: 2026-12-07 02:56 UTC
Step: step 2 (reload .152, migrate drive to /trees/classic) DONE; about to run the Salut diagnostic

## Instruction 7 — catch Salut's actual message (option 2: Salut's own logging, no source change)

### Step 1 — git pull + version check: DONE
- Pulled. Repo `xo-sugar-chroot` is the **trees** version, 8cee673, sha256 `3a6592c5…`.
- The card had the old pre-label script (`39d09e58…`) — replaced in step 2.
- The drive was the **legacy layout** (root filesystem at the top of `/mnt/xosugar`, no `/trees`).

### Step 2 — reload .152 + trees migration: DONE
- Stopped my Sugar session (released the `apps` lock), then took the `systems` lock (TTL 90) at 02:53 UTC.
  - *Order note:* Instruction 7 says take `systems` first, but `xo-lock take` fails while `apps` is held (by my
    own running session), so I stopped first and then took `systems`. Intent — hold the XO for systems work — kept.
- Copied the trees-version script to the card (identity guard); sha256 `3a6592c5…` **both ends**.
- `xo-sugar-chroot load < rootfs.tar` (Mission-Control-fixed, sha256 `307013d1…`, 143 MiB): detected the old
  layout, cleared the old top level, unpacked into `/trees/classic` →
  `loaded classic: BEETX (Buildroot 2026.02.3), 146.2M; drive: 26.6G free`.
- `xo-sugar-chroot status`: drive `/dev/sda` on `/mnt/xosugar-drive` (26.6G free); trees: `classic`;
  tree `classic` on `/mnt/xosugar` (mounted); 0 processes in the chroots; lock held by `systems` (88 min left).
- Lock record: `systems` taken 02:53 UTC (TTL 90). Will **release it before `xo-sugar-chroot start`** (start
  takes `apps` for the session).

### Step 3 — Salut diagnostic: NEXT
Plan: release `systems`; in the classic tree find Salut's activation file
(`/mnt/xosugar/usr/share/dbus-1/services/`), copy to `<name>.orig`, set
`Exec=/bin/sh -c 'SALUT_DEBUG=all SALUT_PERSIST=1 SALUT_LOGFILE=/tmp/salut.log exec <orig> 2>>/tmp/salut-stderr.log'`;
`xo-sugar-chroot start` (takes `apps`); wait 2 min; collect from `/mnt/xosugar/tmp/salut.log` + `salut-stderr.log`
the **first CRITICAL or WARNING with the 40 lines before it**, plus the start count (`grep -c` of the first log line).

## Background from Instruction 6 (kept for reference — the diagnostic targets this)

- **MC rebuild (step 1): PASS** — `--disable-conn-setting`; no `FromEmpathy` in target; `check-elf.sh` PASS
  (467 ELF, 0 SSE); `rootfs.tar` sha256 `307013d1…`; `mission-control-5` runs on .152.
- **Salut crash loop (the blocker):** every D-Bus activation ends in `trap int3 … in libglib-2.0.so.0.8600.5`
  = `g_logv+0x355` (GLib fatal-log path). Mechanism from source: `telepathy-salut-0.8.1/src/salut.c` sets
  `g_log_set_always_fatal(... | G_LOG_LEVEL_CRITICAL)` (circa-2011); under glib 2.86.5 **any** `g_critical`
  becomes fatal → `G_BREAKPOINT()` → int3. MC5 survives (doesn't set it). The underlying `g_critical` message
  was never captured: activated instances inherit stdio=/dev/null; manual runs went quiet — which
  `SALUT_PERSIST` (Instruction 7) explains: Salut exits when idle without it.
- **Session bus black-holes new connections** (secondary): new clients are accepted (kernel + daemon accept,
  fd added to epoll) but SASL/Hello never completes — raw probe: no reply to `\0` in 10 s; `dbus-send`:
  `AccessDenied: Client tried to send a message other than Hello without being registered`. Existing
  connections keep working; survives restart. Ruled out: netns/mntns, stale socket, limits/threads, inotify fd
  (legit `dir-watch-inotify`), SCM_RIGHTS stealing. Unproven correlation: the repeated abrupt salut deaths
  degrade the daemon. Instruction 7 step 4 re-tests this in the fresh session.
- Sugar 0.96 `neighborhood.py` hardcodes a **gabble** server account (not in the image) → shell.log traceback;
  likely cosmetic for C.2. avahi warns `Failed to open /etc/resolv.conf` (chroot lacks it).