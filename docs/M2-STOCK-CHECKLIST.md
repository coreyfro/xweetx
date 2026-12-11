# M2 stock-comparison checklists — DRAFT v0.1 (pending rehearsal results)

Instruction 39, item 5. Status: DRAFT — sections marked [FILL] await the chroot
rehearsal (items 3-4) results. Do not hand this to the owner until finalized.

Ground rule baked into everything below: **nothing is written to a stock XO's
internal storage except the one-time SSH host-key write the owner decides to accept.**
Hermes-side discipline: tools piped over SSH (`ssh <dev> python - < tool.py`), all
results on stdout (screenshots piped too), /tmp only if tmpfs, no package installs,
no config edits on stock devices.

---

## M2b — our modern Sugar vs stock OLPC OS 13.2.11 on xo1-132 (.65)

Stock control device: 192.168.3.65 ("xo1-132", read-only stock 13.2.11).
Current state (probed 2026-12-11): port 22 OPEN, SSH auth DENIED for root/olpc —
the Pi's key is not installed yet. Host key accepted (ECDSA, first-contact TOFU)
and already in the Pi's known_hosts.

### Owner steps (physical/manual — your hands, your decision)
1. [ ] Decide: accept the one-time host-key write to .65's internal storage
      (enabling SSH on a stock XO writes /etc/ssh/ssh_host_* keys exactly once;
      this is the only internal-storage write M2b involves).
2. [ ] On .65: enable SSHd (stock 13.2.11 procedure) [FILL: exact stock steps from
      rehearsal — the chroot cannot validate this; it needs the real device].
3. [ ] Add the Pi's key: `ssh-copy-id -i ~/.ssh/id_*.pub <user>@192.168.3.65`
      (run by owner; tell Hermes when done).
4. [ ] Tell Hermes ".65 ready" (status file or chat); Hermes verifies read-only
      (`uname -a`, release file, `id`) and proceeds.

### What Hermes does after "ready" (all read-only)
- Pipe measurement tools over SSH with stock parameters [FILL: bundle ids
  Calculate-45.1 / Paint-69 per official metadata — confirm against the tree].
- Capture: [FILL: xwd-in-tree vs piped ctypes capture — decided in item 4].
- Measurements per BASELINE.md M2b: power-on→home, 10-min idle, meminfo/RSS/swap,
  Calculate + Paint 5a/5b (polling 1.0), bench if feasible.
- Duration estimate: [FILL from rehearsal timing].
- Restore: nothing to restore device-side (no persistent changes beyond the accepted
  host keys); Hermes unmounts/cleans its own pipes. [FILL: any stock-side cleanup
  found in rehearsal.]

### Put-back
- [ ] Owner disables SSH on .65 again if desired (device returns to untouched
      stock state apart from host keys already written).

---

## M2a — our build vs .152's own stock OLPC OS 11.3.0 build 883

Stock userland: the card's own internal NAND (OLPC OS 11.3.0 build 883, Sugar
0.94.1) — the same image family as the rehearsal tree `stock113` (official
os883.tree.tar.lzma, MD5 709302a0...). Card stays on BEETX/modern boot for all
other work; stock OS runs only when the owner pulls the card.

### Owner steps (physical — your hands)
1. [ ] Power off .152, pull the BEETX card (card = campaign storage/boot path).
2. [ ] Power on — the XO boots its internal stock 11.3.0-883 NAND.
      Verify by eye: stock Sugar home view appears [FILL: what the stock frame
      looks like — screenshot from rehearsal, item 3].
3. [ ] Decide: accept the one-time host-key write (same caveat as M2b).
4. [ ] Enable SSH on the stock OS [FILL: exact stock steps from rehearsal].
5. [ ] `ssh-copy-id` the Pi's key (owner runs; note the stock device's IP —
      [FILL: stock OS networking on .152 hardware — same DHCP/static setup as
      the campaign boot? confirm in rehearsal notes]).
6. [ ] Tell Hermes "stock 883 up at <ip>".

### What Hermes does after "ready"
- Identical read-only pipe discipline as M2b; parameters: Calculate-37 / Paint-37
  [confirm against tree, item 3].
- Measurements: full M2a set (see BASELINE.md): power-on→home, 10-min idle,
  meminfo/RSS/swap, Calculate + Paint 5a/5b, bench if feasible.
- [FILL: duration estimate from rehearsal.]

### Put-back
1. [ ] Owner shuts the stock OS down, reinserts the BEETX card, powers on —
      verify modern build comes up as normal (6.18.66-olpcmodern + fbdev resting
      state, or per whatever Instruction 36/38 left as resting).
2. [ ] Hermes re-verifies card state and reports.

---

## Known caveats carried into both runs

- **Optional owner step (~30 s, anytime, unrelated to M2):** .152's resting Sugar
  (old stack, python2.7) shows its FIRST-RUN WIZARD ("Click to change color" +
  stick figure + Back/Done) because its gconf profile has no nick/color — that is
  its NORMAL state until completed once. Completing it by eye makes the resting
  state show the icon frame on every boot. Measurements never need it (the chroot
  flow TERMs the resting sugar during runs). See the corrected anomaly analysis in
  reports/kernel-73-vs-618-geode-2026-12-11.md ("ANOMALY — CORRECTED").
- DCON anomaly note SUPERSEDED: there is no display anomaly — 1200x900 is the
  panel's native mode and "Cannot unfreeze the DCON" is expected/benign on
  kernels 6.13+ (upstream removed the OLPC DCON driver). The power-cycle request
  was withdrawn 2026-12-11 ~20:30 UTC. Icon coordinates for on-screen runs are
  the campaign standards (Calculate 605,270 / Paint 437,565 / Stop 1120,30 /
  1155,30) — verified correct for the native 1200x900 frame; the runner still
  takes coords as arguments, never hardcodes, and every on-screen run starts
  with a capture + frame-vs-wizard pre-check (architect note b59c55f).
- Stock Sugar in the chroot rehearsal: [FILL: outcome — started OK / wizard
  encountered / two attempts + why not] — determines whether M2a/M2b home-view
  verification can be screenshot-matched or must be owner-by-eye. NOTE: both
  stock trees ship a factory-empty home/ until the rehearsal merged the
  tarball's home/olpc (Activities + Library) into them — a stock sugar started
  on a truly pristine home will present its OWN first-run experience.