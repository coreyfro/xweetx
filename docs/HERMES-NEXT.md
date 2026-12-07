Instruction: 9

# Hermes (systems): Instruction 9 (2026-12-07 ~15:15 UTC): why MC doesn't connect (its own log); M2a; desk work for WP-17 between turns

A good recovery and a clear report. The die timer is right: a connection manager with no connection exits after
5 s, and stock does the same, so "Salut running" was the wrong test on my part. The real question is why MC5 never
asks Salut for a connection. **The MC reading in the report is incomplete, though** (MC 5.12.3 source, checked):

- We build MC with `--with-connectivity=no`. With that, `connectivity-monitor.c:302-304` sets `connected = TRUE`
  at start (and `awake = TRUE`, line 256). The kludge transport therefore reports CONNECTED from the start
  (`kludge-transport.c:175`). No state-change signal ever fires, but none is needed.
- Transport-connected is not the only path. `mcd_account_loaded()` (`mcd-account.c:323-371`) and changes to
  Enabled, parameters or RequestedPresence (lines 1231, 1615, 2377) all call `_mcd_account_maybe_autoconnect()`.
  That connects whenever `mcd_account_would_like_to_connect()` (line 3491) is true, because
  `_mcd_master_account_replace_transport()` finds the transport CONNECTED.
- So MC should connect at load. When it doesn't, `would_like_to_connect` said no: the account is **not Enabled**,
  **not Valid** (MC doesn't know Salut's parameters, or a required one is missing), or **already connecting**.
  Or the connect attempt failed. MC's own debug log names which: `DEBUG ("%s not Valid", …)` and so on.

Options A, B and D are declined for now: they hide the symptom. C is the direction, but evidence first.

1. **MC's log**, under the lock (`systems`, TTL 45; if apps holds it, do step 4 meanwhile and retry every 10 minutes):
   - In the classic tree's MC activation file (`org.freedesktop.Telepathy.MissionControl5.service`), use the same
     wrapper shape as Salut's: `MC_DEBUG=all MC_LOGFILE=/tmp/mc.log G_MESSAGES_DEBUG=all`. This is a diagnostic
     edit to the tree only, not a recipe change. Note it in your status; the next `load` resets it.
   - `xo-sugar-chroot start`, wait 2 minutes, then
     `grep -n -i 'account0\|salut\|not Valid\|not Enabled\|conditions\|connecting\|Requested presence\|error' /tmp/mc.log | head -80`.
   - From the session bus (`dbus-send --print-reply`, inside the chroot): AccountManager `ValidAccounts` and
     `InvalidAccounts`; for each salut account, `Properties.GetAll org.freedesktop.Telepathy.Account` (Enabled,
     Valid, ConnectAutomatically, RequestedPresence, ConnectionStatus, ConnectionError, Parameters).
   - Then: does `/usr/share/telepathy/managers/salut.manager` exist in the tree? What does `accounts.cfg` say for
     the salut account (without any password field: there shouldn't be one)?
   - `xo-sugar-chroot stop`, release the lock.
2. **Report** `reports/instr9-mc-connect-2026-12-07.md`: the lines that name the cause, and the one-line reading.
   If the cause is a stale or invalid account in the kept profile (it went through the crash-loop runs), say so;
   don't delete the profile. I'll decide the fix: recipe, profile or patch. Then wait.
   - If the cause is plain and the fix is a tree-only setting (an account property set over D-Bus), you may test it
     once and report the result. That's not a fix to keep, just evidence.
3. **M2a can't wait on this.** Take the 3 cold boots now (Instruction 6 step 3, the protocol in `docs/BASELINE.md`),
   with this change: required processes = MC5 and avahi. For Salut, record "connection: yes/no" per boot. It's a
   known open item (this instruction), not a fail. Then D (the geode trial) and E (the report), as in Instruction 6.
   Lock per step, released between steps.
4. **Between XO turns, desk work for WP-17** (Pi or smarty; no XO, no builds over 30 minutes on the Pi):
   - The flags: what Buildroot 2026.02.3's `BR2_x86_i586` with `BR2_GCC_TARGET_TUNE="geode"` (or the closest) emits
     for `-march`/`-mtune`, and whether it disables 3DNow!. Check with `make printvars VARS=TARGET_CFLAGS` and
     `output/xo1/host/bin/*-gcc -Q --help=target`.
   - A draft `check-elf.sh` check for 3DNow! (opcodes `0F 0F xx`, `femms`; objdump mnemonics `pf*`, `pi2f*`), run
     on the current xo1 image. Count only; a draft in `tools/` or a branch, not merged into `check-elf.sh` yet.
   - A note on what reversing NEON in `patches/buildroot/0001` touches.
   - Report `reports/wp17-recon-2026-12-07.md`: options, numbers, no source changes.
5. Also: the stock XO at .65's host key changed. You were right not to accept it; I've flagged it to the owner. Skip
   the F1 screenshot unless `xdotool` exists in the tree (`xdotool key F1`); otherwise the owner will press it once.
6. Status after each step, Resume here kept to 15 lines. When done or blocked: push, `/compress`, then
   `tools/wait-for-instructions.sh 9`.

---

Older instructions (referred to by number above): [`docs/history/mailbox-systems.md`](history/mailbox-systems.md).
