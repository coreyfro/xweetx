# D53 — The card's boot phase table, as far as the evidence on disk goes

**Row:** TASKS.md D53 (P2, DESK, 1 h) — A-119. **Run:** cron-2030, 2026-12-18.
**Verdict: DONE** — phase table at §3 (every row marked measured / derived /
missing), the 75.2-vs-32 decomposition at §4, the K18 capture list at §5.
Nothing on the card; nothing fetched from it. **New evidence mined this run:**
the bench serial capture (`serial-logs/serial-20261212T192143Z.log`, broker on
/dev/ttyUSB0, Dec 12 19:21 → Dec 16) contains **C7(a)'s reboot cycle itself**
(2026-12-14 01:11 UTC) plus three more boot cycles on the same machine —
kernel-t0 anchors that C7(a)'s syslog-only view did not have.

## §1 Evidence mined (all already on the Pi)

1. **C7(a)** `workshop/reports/c7a-boot-to-home-2026-12-13.md`: reboot trigger → home
   75.2 s, camera-verified (MAD 0.6), syslog anchors, refs t2s/t8s/t60s/t82s/
   t100s.
2. **Serial capture** — the C7(a) cycle on the wire: old kernel's last breath
   `[8920.291]` @ 01:11:03.520 → 31.75 s dark window → new kernel's live
   stream from `[4.390]` @ 01:11:35.268, then `[10.214]` olpc_dcon,
   `[11.002]` Xorg MSR-write @ 01:11:41.979, banner + `#` prompt @
   01:11:45.7, `[25.354]` "Resetting OLPC wireless via EC" @ 01:11:56.301.
   **Machine identity proven:** the kernel C7(a) booted appears again 5 h
   later as `[18207.855676]` @ 06:14:59.934 (uptime 5 h 03 m) — same kernel
   object, same port. Three further cycles on the capture: Dec 14 06:15
   (boot A), Dec 14 06:58 (boot B), Dec 14 09:30 — same structure; Dec 15
   20:17/20:23 run later kernel builds (excluded from the numbers).
3. **Card-side dmesg dumps, Dec 11-era kernel build** (Instruction 38 field
   work, `~/Build/Apps/artifacts/i38/a9-rb1/dmesg.txt`): "Run /sbin/init as
   init process" @ **+1.186 s**, dump ends +27.4 s. Reference only — a
   different build from the v02 fold card, same hardware family.
4. **VM column**: D35 `workshop/reports/d35-boot-to-home-vm-2026-12-17.md` (boots
   3–5, kernel-t0 basis, per-script rcS table §4).

## §2 Kernel-t0 anchoring for C7(a)'s cycle — two derivations, Δ 1.2 s

- (a) live-stream anchor: `[4.390268]` arrived 01:11:35.268 → t0 = **01:11:30.878**.
- (b) five-hours-later anchor: `[18207.855676]` arrived 06:14:59.934 → t0 = **01:11:32.079**.
- C7(a)'s syslog klogd-flush anchor (01:11:32) falls inside the bracket. Take
  t0 ≈ 01:11:31.5 ± 1.2 s. The (a)/(b) spread is clock drift over 5 h; all
  kernel-INTERNAL deltas below are unaffected by it.
- Capture caveats: the early `[0.000000]` batch arrives ~2.6 s late (boot A —
  console-init delay) or not at all (boots B and the C7(a) cycle) — early
  serial rows are unreliable to ±3 s; from ~[4] on the stream is live
  (verified: kernel Δt vs wall Δt agree within 0.08 s across three anchor
  pairs in each boot).

## §3 The phase table — C7(a)'s cycle, kernel-t0 basis unless noted

| Phase | Card | Class | Anchor / evidence | VM reference (D35 boots 3–5) |
|---|---|---|---|---|
| Reboot trigger → kernel t0 | ~30.5 s | derived | syslog rcK 01:11:01; t0 bracket §2 | n/a — QEMU loads bzImage directly, no firmware chain |
| — of which shutdown tail (services down) | ~2 s | derived | C7(a) syslog SIGTERMs 01:11:02-03, syslogd exiting 01:11:03 | n/a |
| — of which dark gap (stop tail + firmware/OFW + bootloader + kernel load) | ~27.4–28.6 s to t0; full dark window (old last breath → first captured new line) 30.6–31.9 s; **no internal detail** | measured (gap) / missing (split) | serial: 01:11:03.520 → 01:11:35.268 = 31.75 s this cycle; boot A 30.6 s, boot B 31.9 s; C7(a)'s syslog "29 s gap" falls inside | n/a |
| Kernel t0 → Xorg running | **+11.0 s** (cross-boot +11.0–12.4) | measured | serial `[11.002]` MSR-write @ 01:11:41.979 this cycle; boot A `[12.443]`, boot B `[10.996]`; C7(a) syslog 01:11:41 ✓ | X socket connectable +7.1 s; Xorg up at RC-END +5.6 s |
| Kernel t0 → xweetx-session start line | +12.9–14.1 s (bracket) | measured (syslog) | C7(a): "xweetx-session: starting … sugar as olpc" 01:11:45 (second-resolution); lands in the same second as the banner below | rcS done → session exec +7.4 s |
| Kernel t0 → serial banner + getty prompt (⇒ rcS done) | +13.6–14.8 s (bracket); cross-boot +14.8–16.2 | measured | serial banner @ 01:11:45.685 this cycle; boot A +16.2, boot B +14.8 | init +0.69, init→rcS +0.88, rcS total 6.33 ⇒ getty ≈ +8 s |
| Kernel t0 → EC wireless reset | +25.4 s (cross-boot +25.2–26.3) | measured | serial `[25.354]` @ 01:11:56.301 — reproducible post-X userspace marker on every cycle | — |
| Kernel t0 → Sugar first window | **missing**; bracketed +22 → +44.1 s | missing | camera: dark frame t60s (01:11:54 — X up, undrawn) → arrival; NM secret agent registered +41.9–43.1 s is the last pre-home event | jarabe first window +14.5–14.6 s |
| Kernel t0 → Home view on screen | **+44.1–45.3 s** (bracket; C7(a)'s ~44 s used the klogd-flush anchor) | measured (camera) | C7(a): 01:12:16.2, MAD 0.6, both ends anchored | home windows paint +27.7–31.2 s |
| Kernel t0 → Home settled | +61.9–63.1 s (bracket) | measured (ref) | ref t100s = 01:12:34 | burst complete, no churn |
| Trigger → Home (total) | **75.2 s** | measured (camera) | C7(a) | power-button equivalent ≈ 32 s from qemu launch — not comparable (D35 §7) |

Rows the current card simply has no data for (beyond the table above):
**kernel → init** — the console loglevel hides "Run /sbin/init"; the full
dmesg is on the card (untouched per the row). Reference: Dec 11-era card
build +1.186 s (§1.3); VM +0.69 s. **rcS per script** — no rcS trace on the
serial console; the kept log `/var/lib/xo-log/messages` carries it but lives
on the card. The VM's per-script table (D35 §4: S40xorg 3.03 s = the
hard-coded `sleep 3`, S10udevd 1.28 s, total 6.33 s) runs the same rootfs
scripts, so it shows where the card's rcS time goes — reference only, the
card's SD path is slower.

Reproducibility across the four v02-era cycles on this capture: dark gap
27.4–28.6 s to kernel t0 (full dark window 30.6–31.9 s); Xorg +11.0/+12.4 s;
banner +14.8/+16.2 s; EC reset +25.2/+26.3 s. The structure is stable; totals
move with the trigger type.

## §4 Where the 75.2 s vs ~32 s difference lives

- ~2 s shutdown tail — an artifact of the reboot trigger; a cold power-on
  would not have it, but would have a full POST instead.
- ~27.4–28.6 s dark gap — firmware/OFW + bootloader + kernel load to t0.
  **Entirely absent in the VM.** With the shutdown tail, everything before
  kernel t0 is ≈ 30 s ≈ **40 % of the card total**; the dark gap alone is
  ~37 %. This is the single largest structural difference.
- ~44–45 s kernel t0 → Home (camera) vs VM ~28–31 s kernel t0 → Home: the
  hardware slowdown on the Geode-LX / SD path ≈ **+13–16 s** (~19 % of the
  card total), concentrated in the Sugar-startup → first-draw stretch.
- Sum check: 2 + ~29 + 44 ≈ 75 ✓.

## §5 What K18 must capture (the missing rows)

K18 already plans power-on-to-Home window-level ×3 boots per card (D35
method). To close every gap in §3:

1. **A cold power-on from fully off** — every cycle on record is a reboot or
   power event from a running state; the true cold POST may differ (the
   row's "power-on" framing is currently unmeasured on the card).
2. **Serial broker running from the button press** — fills both ends of the
   dark gap per boot. It still cannot split OFW internally without OFW debug
   output (architect's call; likely out of scope — the split row may stay
   missing forever, honestly marked).
3. **Read-only `dmesg` at the serial `#` prompt after boot** — gives
   "Run /sbin/init" + the early init lines on the current build → the
   kernel→init row.
4. **Read-only dump of `/var/lib/xo-log/messages` after boot** (the kept
   log, named by the serial banner itself) — the rcS per-script rows plus
   the session / NM-agent / home timeline on the current build: ONE capture
   fills three missing rows.
5. **First-jarabe-window detection** (D35's watcher / AT-SPI method) —
   stated explicitly so the window-level run does not stop at "home
   visible"; the first-window row is the one WP-19 compares against the
   zygote work.

(3)+(4) are reads; nothing needs a card write. All of it fits K18's
owner-written protocol; none of it could be done from the desk.

## §6 Limits

- The serial log is ONE bench port (/dev/ttyUSB0). The C7(a)-cycle machine
  identity is proven by the `[18207.855]` uptime line; individual boots
  cannot be attributed beyond that line's reach, and the Dec 15 boots run
  later kernel builds (structure checked, numbers excluded).
- Camera phase resolution = 5 fps frames (0.2 s) + the MAD threshold;
  C7(a) calibrated both ends.
- The §4 split attributes the dark gap to "firmware/OFW + bootloader +
  kernel load" as one mass — the capture proves WHEN it ended (kernel t0
  anchors), not what happened inside it.
- Evidence extraction (for re-runs): the two serial windows quoted are
  reproducible with
  `grep -a "2026-12-14T0[01]" serial-logs/serial-20261212T192143Z.log | sed 's/\x00//g'`
  (null bytes present — always `grep -a`/`strings` this file); working
  copies in `~/.hermes/cache/scratch/d54/` (prunable).
