# K38 — the release file on a freshly written card: first-boot facts (PARTIAL — read-only legs only)

**Date:** 2026-12-24 ~02:35–02:50 PST · **Run:** cron-0230 · **Card:** .152 (xo1-sys), freshly written
by the owner from `output/release-v0.1-n57/xweetx-v0.1-xo1-sd.img.xz` (A-237). This run made **no writes to
the card**: the owner was actively connected during the probe window, and A-237 says wait until they say
they're done. The interactive legs (key install, K37 loopback, K12 nine-activity) are deferred and listed
at the end.

## 1. Host-key re-pin (A-237 §2) — done

- Old ED25519 `SHA256:Bv43JEQpH88KnhBBNRNIfdOsqejKIXS8kGVsbzLgfQs` backed up BEFORE removal to
  `~/.ssh/known_hosts.152-pre-k38-backup-20261224.txt` (Pi side; matches the key recorded in
  reports/bench-xos.md 2026-12-20).
- Fresh-card keys now pinned in `~/.ssh/known_hosts`: ED25519 `SHA256:yzIal81GoTf6BtpMUADz+UbLDLLIVX7GdZZ83wJjeZY`,
  ECDSA `SHA256:qlSJ3lqOTgzvvK3Pkk1z7KP8qVig7A+ds6O8RKyc2wk` (server: dropbear_2026.91 = our image).
- Key change between the old card and this write is itself evidence of the fresh write (host keys regenerate
  per card write; precedent: the A-153 write, bench-xos.md).
- Card timeline observed: first boot 10:34:49 UTC; owner-initiated shutdown 10:37:25; cold boot 10:38:11 UTC
  (current boot_id `14324e50-3806-4452-a8df-2c80fc51a966`). .152 was briefly unreachable 02:37–02:38 PST
  (that power cycle); the bench network itself was healthy throughout (.118 + smarty reachable).

## 2. Identity gate — PASS (all four, A-237 / K38 row)

| Check | Expected | Actual | Verdict |
|---|---|---|---|
| arch | i586 | i586 | PASS |
| kernel | 6.18.70 | 6.18.70-olpcmodern (Buildroot 2026.02.3-dirty, #1 Wed Dec 23 04:01:21 PST 2026) | PASS |
| os-release | BEETX | NAME="BEETX", VERSION=2026.02.3-dirty, ID=buildroot | PASS |
| S40xo-mixer | present | /etc/init.d/S40xo-mixer, -rwxr-xr-x, 1105 B (n57 signature) | PASS |

## 3. First-boot facts — read before anything wrote (nothing wrote)

- **Mixer after boot: PCM Playback Switch on,on / PCM Playback Volume 28,28 — exact match to the expected
  stock values** (what S40xo-mixer sets). Master Mono switch on, External Amp not re-checked this probe.
- **DEVIATION flagged, not acted on:** Master Mono Playback Volume reads **25**, where S40xo-mixer verifiably
  sets **17** (the same image measured 17 on .118's clean boot, N57 card leg; the script contents are on the
  card and match the tree copy). The owner was live on this machine during the window (§4), so a live
  adjustment during their own check is the likely cause. Re-verify once the owner is off the machine; if it
  still reads ≠17 with no owner session, investigate — but the freeze holds: no image change, ever.
- **Xorg: Depth 16, RGB weight 565** (/tmp/Xorg.0.0.log — the image's Xorg log location; not /var/log) —
  A-231's 16-bit ships as specified.
- **/home: /dev/mmcblk0p3, 26.3 G (resized — the card grew), 186 KB used = factory state.** No hand-test
  artifacts yet (no Journal entries, empty bash histories).
- **Clock: chrony SYNCED** — stratum 3 via ntp.shastacoe.net, RMS offset 0.010 s, system clock 2 µs fast of
  NTP. One transient "no selectable sources" warning during early boot, then locked. D92's "set over the
  network" claim is now live-verified on the release image.
- Sugar session up (`dbus-launch --exit-with-session sugar`); UPower and org.beetx.XoPower bus-activate
  normally on both boots.
- Observations (no action): recurring avahi "record not fitting in legacy unicast packet, dropping" warnings;
  kernel MSR warning families (RDMSR 0x8b at microcode_loader_disabled; msr 0x48002001 write from Xorg)
  present identically on both boots, no functional effect observed.

## 4. Owner-active evidence → STOOD BY per A-237

- dropbear log: `Password auth succeeded for 'root' from 192.168.3.133` at 10:40:21 UTC — **luthic is the
  owner's laptop**; the session was still `ESTABLISHED` at probe end (~10:43 UTC).
- The first boot ended with a **user-initiated clean shutdown through the N50 path**: 10:37:25
  `xo-power: PowerOff requested; execing the busybox applet` → rcK → dropbear/avahi/chronyd/NetworkManager
  exit cleanly → klogd/syslogd exit → real power-off → cold boot 10:38:11. **The N50 xo-power Shutdown path
  is demonstrated on hardware, owner-triggered** (HANDTEST 8a family) — worth citing when the owner reports.
- No espeak/arecord/aplay processes and factory-state /home at probe time: the owner had not started the
  activity-level part of their check when this run finished probing.
- A-237: "If the owner does their own check on .152, wait until they say they're done." → this run stopped at
  read-only facts. Zero card writes; no audio played; no activities launched; nothing left running.

## 5. Remaining K38 legs (next run, gated on the owner saying they're done)

- [ ] Take `xo-lock` (ships with the release image — /usr/sbin/xo-lock verified present on the card)
- [ ] Append agent's public key to /boot/sshkeys.pub (the K38-sanctioned write)
- [ ] Re-verify Master Mono against S40xo-mixer's 17 with no owner session (§3 deviation)
- [ ] K37 loopback once — tail RMS near 1400 expected (stock band 1428–1431)
- [ ] K12 nine-activity launch — tracebacks 0
- [ ] Clean up: no harness files left on the card except agent's key; release the lock
- [ ] Report completion + TASKS K38 → done + STATUS + push

## 6. Evidence

`reports/k38-evidence-2026-12-24/` (raw SSH captures, Pi side):
- `identity-firstboot-probe.txt` — identity gate + boot id + mixer
- `deeper-facts-probe.txt` — S40xo-mixer contents, Xorg log search, df, chrony, ps, home listing
- `firstboot-logs-probe.txt` — xo-log head/tail, reboot/power grep, Xorg search, bash histories
- `shutdown-sequence-probe.txt` — the N50 shutdown sequence, boot-2 boundary, Xorg depth, live sessions

Old host key backup: `~/.ssh/known_hosts.152-pre-k38-backup-20261224.txt` (Pi side, not in repo).