# K38 — the release file on a freshly written card: COMPLETE

**Date:** 2026-12-24 ~02:35–03:10 PST · **Run:** cron-0230 · **Card:** .152 (xo1-sys), freshly written
by the owner from `output/release-v0.1-n57/xweetx-v0.1-xo1-sd.img.xz` (A-237).

Two phases: the first-boot facts were read **before anything wrote** (§3). The interactive legs then ran
after A-239 ("K38 still runs") — the owner's own check had passed and been reported to the architect, while
their SSH session from luthic was still open; everything disruptive was sequenced around that and the session
state is recorded at each step (§5). The image was never touched; only runtime state, the sanctioned agent
key, and temporary harness files (all removed, §5.5).

## 1. Host-key re-pin (A-237 §2) — done

- Old ED25519 `SHA256:Bv43JEQpH88KnhBBNRNIfdOsqejKIXS8kGVsbzLgfQs` backed up BEFORE removal to
  `~/.ssh/known_hosts.152-pre-k38-backup-20261224.txt` (Pi side; matches the key recorded in
  workshop/reports/bench-xos.md 2026-12-20).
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
- A-237: "If the owner does their own check on .152, wait until they say they're done." → the FIRST PHASE
  stopped at read-only facts: zero card writes, no audio, no launches. Then A-238 + A-239 landed (~02:50
  PST): the owner's check PASSED and was reported to the architect, and "K38 still runs" → the second phase
  (§5) ran under that standing, with the owner's still-open session recorded at every step.

## 5. Interactive legs — DONE (after A-239 "K38 still runs"; ~02:55–03:10 PST)

### 5.1 Lock + agent key (the K38-sanctioned writes)
- `xo-lock take systems "cron-0230 K38 release-card record" --ttl 60` — acquired; released at the end (§5.5).
- Agent ed25519 public key appended to **/boot/sshkeys.pub** (new file on the fresh card; 1 line,
  sha256 `d41e0cc9…` verified identical local↔card) and installed to /root/.ssh/authorized_keys exactly the
  way S49sshkeys does (`tr -d '\r'`, 600) so key auth works immediately: **BatchMode SSH end-to-end OK**.
  (S49sshkeys re-reads /boot/sshkeys.pub at every boot, so the key survives reboots; if the file were ever
  removed, S49sshkeys deletes authorized_keys — the documented behavior.)

### 5.2 K37 loopback — ONE run, audible, unit-level caveat
Method byte-identical to K37: same stimulus text regenerated with the card's own espeak-ng →
**`k38-test.wav` is BYTE-IDENTICAL to K37's `k37-test.wav`** (sha `ff63e576…`, 5.60 s; note K37's report
says "7.7 s" — the preserved K37 WAV is actually 5.60 s, a documentation slip there, not here). Capture set
as stock first (Switch on,on; Volume 15,15; Mic Select 0; Mic Boost off). Playback values restored to the
S40xo-mixer boot intent at runtime (K37 s-set precedent) because Master Mono was found at 25 instead of 17
(§3 deviation) — all five csets verified by cget before the run. arecord 6 s stereo S16_LE 16 kHz, aplay
1 s in; both rcs 0; WAV sha `fb481d29…` identical card↔Pi.

| | tail RMS (t≥2 s) ch0/ch1 | verdict |
|---|---|---|
| K37 stock band on **.118** | 1428–1431 (n57 leg: 1426/1425) | reference |
| **K38 on .152 (this run)** | **930.4 / 932.9** | AUDIBLE — 20× the 45.5 no-playback floor, above the 329 master-off ceiling |

- The stimulus is provably identical, capture settings identical, playback values identical → the ~35 %
  lower level is **unit-to-unit hardware variation** (mic/speaker coupling between the two XO-1s), not a
  file defect. rms_all (6636) sits mid-K37-range (6568–6750), so the capture chain behaves the same.
- A-238's added check also done: the exact corrected hand-test line `espeak-ng -w /tmp/h.wav "hello" &&
  aplay /tmp/h.wav` → **rc=***, WAV 31,640 B. The owner already confirmed audibility by ear on this very
  card (A-239); this is the instrumental corroboration.
- Owner-session state at run time recorded in the evidence (their luthic session still open; audio played —
  they had already run the same aplay line themselves during their check, so nothing surprising).

### 5.3 K12 nine-activity launch — 9/9 first-attempt HIT, tracebacks 0
Instrument: `tools/d67-k12-guest.sh` sha `e6af1010…` — byte-identical to the one K36 ran. First attempt
FAILed on staging (tools under /root/d67-tools are unreadable by the session user, which the script's
session_env step requires) — restaged to /tmp/d67-tools per the K31/K36 precedent and re-run; the failed
run's line is preserved in the pulled run.log. Results (label `k38-n57`, CSV sha in meta):

- **All nine HIT on attempt 1**: Calculate 15.21 s, Chat 14.22, Maze 14.41, Memorize 14.49, Paint 14.62,
  Read 14.71, Terminal 14.47, TurtleBlocks 18.73 (biggest bundle, pss 30.4 MB), Write 15.00.
- S1 smoke: **tracebacks=0**, identity i586, jarabe=1, sugar_procs=1.
- Imports 6.55–6.76 s rc=*** — matches K36's d16 band (6.51–6.65); LAYOUT .pyc=140 .so=0 .py=0
  (bytecode flavor, as shipped); S0 anchor: zram 4096/63/20480, mem_avail ~157 MB idle.
- Evidence pulled: `k12-k38-n57.csv`, `k12-run.log`, `k12-meta.txt`, `k12-console.log`,
  `k12-importtime-sugar3.log`, `k12-S0-anchor.txt`, `k12-S1-smoke.txt`.

### 5.4 No reboot (deliberate)
The owner's luthic session was still ESTABLISHED throughout (~35 min), so the card was NOT power-cycled:
a reboot would have cut a possibly-live session. Consequence, recorded: capture controls remain at the
stock test values (15,15/on) instead of boot defaults; **playback values are exactly the S40xo-mixer boot
intent (verified by cget)**, and no mixer state is persistent (the image has no alsactl/asound.state), so
the next boot resets everything anyway. The written card content was never touched.

### 5.5 Clean-up — verified (K38: no harness files left except the agent's key)
Removed and verified gone: /root/d67-tools, /root/d67-k12, /tmp/d67-tools, /tmp/.d67-session.env, all
/tmp/k38-* and /tmp/h.wav. /tmp now holds only system files (Xorg log, avahi-autoipd, dbus, fontconfig,
growhome.log — all pre-existing). Present and intended: /boot/sshkeys.pub + /root/.ssh/authorized_keys
(1 line each). xo-lock released ("was systems"). Post-clean health: same boot_id (no reboot), jarabe up.

## 6. Evidence

`workshop/reports/k38-evidence-2026-12-24/` (raw captures, Pi side):
- `identity-firstboot-probe.txt` — identity gate + boot id + mixer
- `deeper-facts-probe.txt` — S40xo-mixer contents, Xorg log search, df, chrony, ps, home listing
- `firstboot-logs-probe.txt` — xo-log head/tail, reboot/power grep, Xorg search, bash histories
- `shutdown-sequence-probe.txt` — the N50 shutdown sequence, boot-2 boundary, Xorg depth, live sessions
- `loopback-run.txt` — the full loopback transcript (pre-run mixer, cset verifies, rcs, shas)
- `k38-run1.wav`, `k38-test.wav` — recording + stimulus (stimulus byte-identical to K37's)
- `k12-k38-n57.csv`, `k12-run.log`, `k12-meta.txt`, `k12-console.log`, `k12-importtime-sugar3.log`,
  `k12-S0-anchor.txt`, `k12-S1-smoke.txt` — K12 run evidence

Old host key backup: `~/.ssh/known_hosts.152-pre-k38-backup-20261224.txt` (Pi side, not in repo).