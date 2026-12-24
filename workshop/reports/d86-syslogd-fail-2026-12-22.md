# D86 — "Starting syslogd: FAIL" in the rehearsal image: cause, impact, smallest fix (2026-12-22, cron-0830)

Row: D86 (P2, DESK, 45 min, A-193): find why the rehearsal image prints `Starting syslogd: FAIL`,
propose the smallest fix as a patch; nobody tests on a card; note what we lose today.

## TL;DR

**The FAIL is cosmetic. Logging works completely.** Two init scripts do the same job: upstream
buildroot 2026.02.3 installs `S01syslogd` + `S02klogd` (busybox.mk, no external syslog package
selected + CONFIG_SYSLOGD/KLOGD=y), and our `board/common/post-build.sh` additionally writes
`S11syslog` (v02 flavour, added 2026-12-13 when "nothing started them"). S01/S02 run first and
succeed; S11 then retries the same two daemons, busybox `start-stop-daemon -S` answers
"<prog> is already running" with **RC=1**, and S11 prints FAIL for each. Nothing is lost today —
the D86 row's premise ("Salut/MC logs, kernel messages after boot" lost) is **falsified** for
kernel + system services; the only true gap is that SALUT_DEBUG/MC_DEBUG output goes to stderr
(session capture), never through syslog, so it would not appear in `/var/lib/xo-log/messages`
even with a perfect syslog setup.

## Cause chain (all verified in the live guest n47b-vm-a + build tree, read-only)

1. Boot log (guest console.log, this boot):
   ```
   Starting syslogd: OK      <- S01syslogd (upstream) — succeeds FIRST
   Starting klogd: OK        <- S02klogd (upstream)
   ...
   Starting syslogd: FAIL    <- S11syslog (ours, post-build.sh v02) — retry #1
   Starting klogd: FAIL      <- S11syslog — retry #2
   ```
2. Both S01syslogd and S11syslog source `/etc/default/syslogd` → same args
   (`SYSLOGD_ARGS="-O /var/lib/xo-log/messages -s 256 -b 4"` — persistent, rotated, on-card;
   the overlay comment dates it to the 2026-12-06 ~03:07 crash: /var/log is a symlink to /tmp).
3. The running daemons match S01's invocation exactly:
   `51 root /sbin/syslogd -n -O /var/lib/xo-log/messages -s 256 -b 4`, `55 root /sbin/klogd -n`;
   pidfiles `/var/run/{syslogd,klogd}.pid` present since boot.
4. Mechanism of the FAIL, reproduced manually on the guest (VM test, allowed):
   ```
   # start-stop-daemon -S -b -m -p /var/run/syslogd.pid -x /sbin/syslogd -- <args>
   /sbin/syslogd is already running
   SSD_RC=1                     <- busybox start-stop-daemon returns 1 when already running
   sh /etc/init.d/S11syslog start
   Starting syslogd: FAIL
   Starting klogd: FAIL         (script still exits 0 — the case statement drops the status)
   ```
5. Provenance:
   - Upstream: `package/busybox/busybox.mk` lines 326-339 (`BUSYBOX_INSTALL_LOGGING_SCRIPT`,
     installed `-m 0755 -D` when `BR2_PACKAGE_SYSKLOGD/RSYSLOG/SYSLOG_NG` are all unset and the
     busybox applets are =y). Buildroot version in tree: 2026.02.3 (busybox.mk last touched by
     "Makefile: Update for 2026.02.3"). This post-dates our 2026-12-13 post-build.sh comment
     "nothing started them" — the version bump brought S01/S02 in.
   - Ours: `board/common/post-build.sh` lines 75-95+ (v02-only heredoc writing S11syslog;
     comment cites A-29 delta 2 / Instruction 43 B1; on-card verification was Instruction 43 C7).

## What actually works today (evidence from the live guest)

- `/var/lib/xo-log/messages` — 145,900 B and GROWING (live dropbear auth entries seconds old);
  `messages.0` 262,272 B = the `-s 256` rotation cap honoured.
- **554 kernel lines** in messages (`kern.info kernel:` — klogd path works end-to-end), including
  `python3[232]: segfault at 80000008` at 17:19:49 — the kernel-side record of the N50 Logout
  test's session exit (cross-evidence for `workshop/reports/n50-session-shutdown-2026-12-22.md` §6).
- Services logging: NetworkManager[170-172], dbus-daemon[149/151], dropbear (auth events).
- So: kernel messages after boot — KEPT. NM/wpa/dbus/dropbear logs — KEPT. Salut/MC debug —
  NOT in syslog by channel design (SALUT_DEBUG/MC_DEBUG → stderr → session capture), unchanged
  by any syslog fix.

## Smallest fix (PROPOSAL ONLY — image change = rule 12; not applied, not built, not card-tested)

One guard in `board/common/post-build.sh`: write S11syslog only when upstream's S01syslogd is
absent. Self-healing across future buildroot bumps (if upstream ever drops S01/S02 again, ours
comes back; while upstream ships them, no duplicate):

```diff
@@ board/common/post-build.sh (v02 block, ~line 84)
 if [ "$V02FOUND" = 1 ]; then
+    # buildroot >= the 2026.02 line installs S01syslogd/S02klogd itself (busybox.mk
+    # BUSYBOX_INSTALL_LOGGING_SCRIPT) when no external syslog package is selected. Writing
+    # S11syslog on top of those made boot print cosmetic "Starting syslogd: FAIL" lines
+    # (busybox start-stop-daemon -S returns 1 for an already-running daemon; D86, 2026-12-22).
+    # Keep S11syslog only as the fallback for trees without the upstream scripts.
+    if [ ! -f "$T/etc/init.d/S01syslogd" ]; then
     cat > "$T/etc/init.d/S11syslog" <<'SEOF'
     ... (unchanged) ...
 SEOF
+    fi
 fi
```

Alternatives considered and rejected:
- Delete S11syslog outright — brittle: a future buildroot change re-opens the no-logging hole
  silently; the guard above cannot.
- Make S11syslog tolerate "already running" (parse the message / pre-check pidfile) — more
  moving parts in a script that exists only for the fallback case; the guard removes the
  duplication at its source instead.
- Remove S01/S02 via a buildroot patch — heavier, fights upstream, same net effect.

Verification plan (when the architect rules): the guard is build-time, so proof = next image
build's boot log shows `Starting syslogd: OK` / `Starting klogd: OK` once each and no FAIL lines,
plus `/var/lib/xo-log/messages` growing — naturally folded into the N37 respin (A-201), no
dedicated build needed.

## Side observations (no action)

- S01syslogd has no `status` subcommand (prints usage) — busybox init only calls start/stop;
  cosmetic.
- The same double-start pattern would hit any flavour where both script families land; today the
  overlap is v02-only because S11syslog is v02-scoped.
- Boot log also shows `olpc_dcon: version magic '6.18.70-olpcmodern'` + modprobe failure on this
  VM guest — a VM-kernel/module mismatch of the rehearsal lineage, unrelated to syslog (noted for
  whoever owns the VM image; NOT a card issue — the card's 6.18.68 tree matches).