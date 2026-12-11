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
- DCON anomaly (Instruction 38 report, "For the owner"): .152's panel shows a bogus
  1200x900 fallback UI since ~16:45 UTC 2026-12-11; power cycle pending owner.
  Does not block M2 (xwd/XTEST work through X), but on-screen icon coordinates must
  be re-derived for the actual mode in effect — the runner takes coords as arguments,
  never hardcodes.
- Stock Sugar in the chroot rehearsal: [FILL: outcome — started OK / two attempts +
  why not] — determines whether M2a/M2b home-view verification can be screenshot-
  matched or must be owner-by-eye.