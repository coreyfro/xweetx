# M2-stock procedure — owner checklist

**M2-stock** = measuring OLPC OS 11.3.0 build 883 (.152's own stock OS, from NAND)
and OLPC OS 13.2.11 (.65, xo1-132) on the same rig as our build, so the numbers
are finally apples-to-apples. Nothing here writes to any stock XO's internal
storage except the one-time SSH host-key/key step you decide on (step marked
below). Hermes does everything else over SSH.

Rehearsal status (2026-12-11, chroot on .152 — report
`reports/m2-stock-rehearsal-2026-12-11.md`): both official images unpacked, MD5-
verified, and booted headless under `xo-sugar-chroot` with our tools; stock Sugar
reached the home view on BOTH trees; measurement runner `tools/m2_stock_run.sh`
dry-ran green against the live 13.2.11 chroot. The runs below are the real-hardware
versions of that rehearsal.

Measurement method (architect note A-1, verified live on the 13.2.11 chroot):
Hermes launches activities via `sugar-launch <bundle>` (D-Bus) and times
command→window (`_SUGAR_BUNDLE_ID`) → viewable — the same 5a/5b method on every
system including ours; icon-click numbers are kept as a second column. No icon
positions are hard-coded anywhere.

---

## M2b — .65 (stock OLPC OS 13.2.11, xo1-132)

1. [ ] Power .65 on, confirm it reaches its desktop (this is the OS we measure —
       no USB drive, no card, nothing plugged into it).
2. [x] Enable SSHd — **NOT NEEDED as a separate step**: probed 2026-12-11, port 22
       is OPEN on .65 (sshd running); SSH auth was DENIED for root/olpc because the
       Pi's key isn't installed yet. Host key accepted (ECDSA, first contact TOFU)
       and already in the Pi's known_hosts.
   - [ ] **Your one action:** install the Pi's public key on .65. Either:
     - (a) at .65's own console: open the **Terminal** activity (ships with
           13.2.11) and append the Pi key (printed below / in `~/Build/Apps/
           artifacts/m2-stock/` notes or ask Hermes) to
           `~/.ssh/authorized_keys` (create it, mode 700 dir / 600 file), or
     - (b) run `tools/xo-enable-ssh.sh` from the repo as root with the Pi's key
           copied next to it as `xo.pub` — written for stock OLPC OS 13.2.x /
           Fedora 18 (and it tries older sysvinit releases too). **NOT exercised
           on real hardware in the rehearsal [?]** — first run on .65 validates it.
   - **Disclosure (unchanged):** enabling/installing keys writes SSH host keys +
     authorized_keys to .65's internal storage ONCE. That is a permanent change to
     the stock OS's state — your call, your hands. It does not touch the Sugar
     profile or measurements; everything else stays read-only (tools piped over
     SSH, stdout only, `/tmp` only if it's tmpfs).
3. [ ] Tell Hermes the IP .65 got (router DHCP table, or the XO's own About/
       network panel) — it may differ from 192.168.3.65.
4. [ ] Hermes runs: `tools/m2_stock_run.sh <ip> native org.laptop.Calculate
       org.laptop.Oficina --stop-x <X> --stop-y <Y>` (+ idle/capture steps per the
       campaign script) — launch timings, 10-min idle, memory, captures, then
       restores the device to how it was found (nothing left running; no staged
       files outside tmpfs).
   - Note: on a pristine 13.2.11 boot the default ring does NOT contain Calculate
     (verified on the 13.2.11 chroot: empty favorites → default set; search finds
     nothing either) — Hermes measures it via sugar-launch (A-1), which works
     regardless of ring content.
5. [ ] Done — Hermes files the numbers next to ours (5a/5b per activity, idle RSS,
       boot→home, plus camera frames where relevant).

**Capture (decided in item 4):** shots are `xwd` piped over SSH stdout (zero
device writes). The runner probes for `xwd` on the device first; the 13.2.11 tree
has it, .65's own system should too (verify at run time). If a device lacks xwd:
bench camera (Instruction 40) — no ctypes fallback is implemented in the runner.

**Bundle ids (verified against the official 13.2.11 tree, 2026-12-11):**
Calculate = `org.laptop.Calculate` v45.1 · Paint = `org.laptop.Oficina` v69
(matches the Calculate-45.1 / Paint-69 metadata). For reference, the 883 tree
carries Calculate v37 (same bundle id).

**Stock frame + wizard outcome (rehearsal, item 3 — resolved):** stock Sugar
started OK on BOTH trees. A first-run wizard IS encountered on a fresh profile
(13.2.11: 4 steps — nickname → color → gender → grade, Done disabled until a
grade is picked; 883-era frame similar family). Hermes walked it via XTEST and
reached the home view (icon ring around the central avatar, top bar with search
pill) on both; captures archived in the report (§4b/§4c). **Caveat stands:** the
chroot profiles now have nickname/color set — a truly pristine stock boot shows
its own first-run experience; treat wizard-encountered as EXPECTED, not a fault.

**Duration estimate (from rehearsal timings, ESTIMATE):** power-on → home with
wizard ≤ ~5 min (first paint ~75-80 s cold on these slow generations); 10-min
idle window; two activity measure cycles ~2 min each on 13.2.11 (launch 5a/5b
~35-40 s via sugar-launch; ~13-15 s ring-click on 883) + stops; captures +
restore ~5 min. **Plan ~25-35 min per device**, mostly unattended after step 4.

---

## M2a — .152 (stock OLPC OS 11.3.0 build 883, on its own NAND)

The BEETX card (our stack + rehearsal trees) comes OUT; .152 boots its own stock
OS from NAND. Same SSH procedure, then Hermes re-inserts the card afterwards.

1. [ ] Power .152 off, pull the BEETX card (owner's hands), power on — it should
       boot stock 883 from NAND. Verify by eye: the stock frame appears
       **[reference: report §4b/§4c captures — icon ring + central avatar, top bar;
       a pristine first boot may show the first-run wizard instead — expected]**.
       Confirm the OS version on screen (About) says 11.3.0 build 883 — if it
       boots something else, stop and tell Hermes.
2. [ ] Enable SSH on the stock OS — **[?] NOT covered by the chroot rehearsal
       (hard rule: nothing was ever written to .152's internal storage; NAND stock
       boot never touched).** Plan: try `tools/xo-enable-ssh.sh` as root from .152's
       console (it claims older-sysvinit OLPC release support — unverified on 883
       hardware [?]); if it fails, the console Terminal route (same as M2b step 2)
       or fall back to camera-only measurement.
   - **Disclosure (same as M2b):** host keys + authorized_keys written to internal
     storage ONCE — owner's decision, owner's hands.
3. [ ] Networking on stock 883 — **[?] unknown (NAND boot never touched):** the
       card-based SSH rides the USB-Ethernet (asix) interface; whether stock 883
       drives it is unverified. If .152 gets no IP on stock: **camera-only run**
       (Instruction 40 bench camera measures power-on→home externally; that is
       exactly what M2a needs — no tools on that boot at all).
4. [ ] Tell Hermes the IP (or "no network" — camera plan takes over).
5. [ ] Hermes runs the same measurement set (SSH route if network works; camera
       route otherwise), then you re-insert the BEETX card and power-cycle — the
       card stack comes back exactly as it was (lock-free, trial kernel not armed).

---

## After both runs

- [ ] Hermes posts the side-by-side (stock 883 vs stock 13.2.11 vs our build):
      boot→home, 5a/5b per activity, idle RSS, plus caveats (wizard state, ring
      contents, capture method per run).
- [ ] Instruction 40 will amend this checklist: **camera first for M2a/M2b**,
      SSH only as fallback (that instruction is queued behind 39).