# A-402 §1 — does the Sugar profile survive a restart on the virtual XO-4?

Run: 2026-12-30 00:36 PST (cron). Completes the §1 half of note A-402 (ec7c6f0); §2 (real
machine) was answered 23:50 in HERMES-STATUS.md. Machine: smarty, image `~/n90-vm-test/n93.img`.

## Answer

**The profile persists. The wizard does NOT come back on restart of the same image. The
recurring wizard was a test artifact, not our image. NOT P0.**

Caveat: the architect's exact one-round protocol (a file into /home/olpc → sync → **Shutdown
from the menu** → start the SAME image → marker survives) was NOT completed — the harness's
injected hook was rolled back before the guest script could run (see "Harness finding"). The
decisive observation below (profile present + no wizard on restart) still answers the question.

## Evidence

1. **The profile is on the home partition and it is there.** `n93.img` has a second ext4
   partition `xo-home` at offset 3204 MiB (root slice is 1668–3204 MiB). `debugfs` on it:

   ```
   /olpc/.sugar/default/   owner.key  data  datastore  logs  favorite_activities
   /olpc/.xweetx-session.log   (18314 bytes)
   ```

   Sugar's profile = `/olpc/.sugar/default/`. It is present. (Inside the VM, guest timestamps
   read 1-Jan-2001 — the VM RTC epoch — so mtimes are not wall-clock; persistence is shown by
   presence across boots, not by mtime.)

2. **The diag round reached Home with no wizard.** `diag-round.sh` (00:08, SAME `n93.img`)
   booted, passed the brightness gate, waited for the Home frame, shot before/after. Both
   `diag-before.png` and `diag-after.png` are 22755 bytes and show the Sugar **Home** view —
   frame toolbar (search box, frame button, hamburger) + radial activity icons + the central
   green XO logo (verified by eye). No wizard screen. The host's blind "wizard" clicks fired
   ~10 s after boot, before X starts, so they could not have dismissed a wizard that appears
   after X (~57 s). If a wizard had come up it would still be on screen; it is not.

3. **The session log is a normal Sugar start.** `/olpc/.xweetx-session.log` tail:
   `DataStore activated`, `mission-control`, `metacity` — no setup/wizard lines.

4. **Logical chain.** The wizard appears only when there is no profile. The diag round had no
   wizard → a profile was present at its boot → that profile had survived every prior boot
   (the 20:2x N90 round, N93 sessions A–D). A profile wiped or silently recreated each boot
   would either be absent (wizard returns) or restamp owner.key (§2 on the real machine showed
   owner.key is NOT restamped across 20 restarts). It persisted.

## Correction of the 23:30 claim

The 23:30 status said "the Sugar profile does not persist across boots, so the wizard shows
every boot." **That is wrong.** The 20:45 calc round's wizard was a fresh-copy/first-boot or a
dropped-wizard-gate artifact (n90round.sh dropped the gate), not a persistence failure. The
23:45 entry already softened this ("not a simple persistence failure"); this run closes it.

## Harness finding — why the decisive marker round was hollow

The diag round's guest script never ran: no `/root/n93-log.txt`, no `/home/olpc/n93-diag-marker`.

- **The injected inittab hook was rolled back.** The image's current `/etc/inittab` (inode 193,
  mtime Dec 29 20:23) ends at `::once:/bin/sh /root/n90checks.sh` — it has **no**
  `n93-run.sh` hook. The diag round's debugfs reported "Allocated inode: 193" for its inittab
  write and HOOKN=1 against the extracted copy, so the hook was written — then gone after the
  guest booted.
- **The injected script file was replaced.** `/root/n93-run.sh` (inode 14425, the diag round's
  write) now holds **262177 bytes of guest console syslog across four boot logs**, not the
  1475-byte `n93-diag.sh`.
- **Likely cause: raw injection into a dirty-journal ext4.** Both partitions report
  `needs journal recovery` (every QMP `quit` is a hard power-off, so the journal is never
  cleanly checkpointed). At the next mount, ext4 journal recovery replays journaled metadata
  transactions and can clobber raw (non-journaled) debugfs/dd writes to shared metadata blocks
  (inode-table / directory blocks). The `n90checks.sh` hook (injected ~20:20, after which the
  guest booted many times and checkpointed the journal) survived; the `n93-run.sh` hook
  (injected 23:37 / 00:08, immediately after a hard QMP quit) was rolled back at the next
  boot's recovery.
- **This also explains N93 sessions A–D being hollow.** Each session injected on a
  dirty-journal image (the previous session ended with QMP quit), so the hook was rolled back at
  each boot and no session produced a guest log. `n93-out/` was never created (n93-all.sh was
  killed after session D shot 47, before the final extraction).

## Anomaly — flagged, not blocking

The writer of the console syslog inside `/root/n93-run.sh` is unidentified. No
`/etc/syslog.conf`; no kexec/crash/rescue/panic scripts in the image; `xo-serial-console` is a
getty on ttyUSB0 (not a file writer); the harness never copies a serial log into the image. The
four boot logs cluster at guest time 00:11–00:13 (suggesting a boot loop, not the spread-out
sessions A–D). This does not affect the §1 answer; flagged for whoever reworks the N93 harness.

## Fix for the next round (architect's protocol)

1. **Shut down from the Sugar menu** (clean shutdown → clean journal) so the injection survives
   journal recovery. The diag round used QMP `quit` (hard off) — that deviation is what broke it.
2. Or: inject → boot once to checkpoint the journal → re-inject → boot again.
3. **Always verify the hook is in the image after writeback** (debugfs cat /etc/inittab | grep
   n93-run) before trusting a session, and re-verify after the guest boots.

## K57 night hammer

Healthy. tmux `k57b` pane shows cycles to 00:35 (every cycle open=yes, battery 100, load
0.2–0.6, activities rotating Chat/Maze/Memorize/Oficina/ReadActivity/Terminal/TurtleArt/
AbiWord/Calculate). Runs to 07:00. Note: `workshop/logs/k57-night.txt` / `k57-console.log` lag
the live pane (2059 bytes, mtime 23:42) — Python stdout block buffering through `tee`; the tmux
pane is the authoritative record until the buffer flushes.

## Artifacts

- smarty `~/n90-vm-test/`: n93.img, n93-diag.sh, diag-round.sh, diag-round.log, n93-all.sh,
  n93-all.log, n93-[a-d].sh, finger.
- smarty `~/xo4vm/run/`: diag-before.png, diag-after.png, diag-w1.png, diag-home.png.
- Local copies: `~/.hermes/cache/scratch/n93/` (diag-round.log, the three pngs, n93run.txt).