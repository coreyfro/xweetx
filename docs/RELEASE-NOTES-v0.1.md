# v0.1 release notes — BEETX/XWEETX for the XO-1

<!-- D63. Plain words for Corey. Every claim cites its source line in an HTML comment.
     One page. No marketing tone. Mechanics detail lives in docs/RELEASE-v0.1.md. -->

**What this is.** A complete education OS for the XO-1 laptop, written to an SD card: one file,
the whole card. Sugar desktop, Terminal, Read, Write, Journal, chat, and the network tools, all in
one image. Built with Buildroot 2026.02.3 and our Sugar 0.122-series patch set. This is candidate
`199f048b`, built 2026-12-19. XO-1 only — the XO-4 track is v0.2.
<!-- RELEASE-v0.1.md header ("Scope: XO-1 only (O4)"); docs/BUILDING.md + SMARTY.md (buildroot
2026.02.3); RELEASE-v0.1.md §5 item 14 ("stock Sugar 0.122") -->

**The card.**

| | |
|---|---|
| File | `beetx-v02chat-xo1.img` |
| sha256 | `199f048bc75bd1ec7b31772dd791c2360eaeacdde6751c7292d4c08887a0307f` |
| Size | 2,017,460,224 bytes (1.88 GiB) — any card ≥ that size takes it |
| Lives at | smarty `~/Build/Apps/buildroot/output/sdimage-v02chat-199f048b/` (preserved dir, own SHA256SUMS) |

<!-- RELEASE-v0.1.md §1 table; "Write from the preserved sdimage-v02chat-199f048b/ dir, never the
unsuffixed one" (§1) -->

**What's new versus the stock OS.**

- **Two kernels.** Boots 6.18.68 LTS by default; hold the O (game) key at power-on for 7.3.9
  stable. From a booted system: `xo-kernel use 73d61` / `use 618`, then reboot. The guard never
  boots you out of either shipped kernel.
  <!-- RELEASE-v0.1.md §1a table + guarantees; VM-proven from shipped bytes, card proof = K19/O14 -->
- **The Journal survives a power cut.** Stock Sugar can lose entries when power dies mid index
  rebuild; this image carries the fix (verified in VM power-cut tests: no loss).
  <!-- RELEASE-v0.1.md §5 item 14 (D47 found it, D49/D50 fixed, owner chose to ship it, A-126);
  reports/d49-* kill proofs -->
- **The sun keys drive the real backlight — down to zero, and back.** F9 down / F10 up, clamped at
  both ends — proven on a live card (15→0 in 16 presses, one F10 back up). At zero the backlight is
  off but the XO-1's reflective screen stays readable under a lamp or daylight (**passive mode**,
  your request); one key press up brings it back.
  <!-- RELEASE-v0.1.md §1 (sugar3-0009/D29, postcheck 9/9) + §4 K17 row (card evidence);
  HANDTEST-v0.1.md line 8 (passive mode, owner request) — the under-a-lamp readability check
  itself awaits O14 -->
- **The touchpad works as a pointer.** The broken GlideSensor mode is gone; Mouse mode enumerates a
  working pointer (owner finger-confirmed). Tap-to-click is off in v0.1 — see known issues.
  <!-- RELEASE-v0.1.md §4 O15/K17 rows + §5 item 2 -->
- **Chat stack in the image** (gabble/telepathy + espeak-ng speech); Wi-Fi join proven on a card
  (in-dialog passphrase, result i).
  <!-- RELEASE-v0.1.md §1 (chat-stack probe) + §4 K4 row -->
- **Terminal, Read (PDFs), Write stacks** all fixed and present; Read opens PDFs again.
  <!-- RELEASE-v0.1.md §1 (v0.1 fix set) + §5 items 7, 8 -->
- **Root password is `olpc`** — a deliberate, public fallback on our own bench images so a card is
  never unreachable. Console or SSH.
  <!-- RELEASE-v0.1.md §2 step 5 (A-91 owner rule); N24 postcheck -->

**What's proven where.**

- **On real cards:** Wi-Fi join (K4), resume-side behaviors (K10), smoke + in-window join (K11),
  Memorize/Read diagnosis (K15), brightness keys + pad (K17, with test edits), root password
  postchecks (N24).
  <!-- RELEASE-v0.1.md §4 table rows -->
- **In the VM, from the shipped bytes:** both kernels boot and run; the kernel switcher, guard,
  and tidy all behave; idle memory and boot timing are equal between the two kernels (D62).
  <!-- reports/d62-kernel-comparison-2026-12-19.md §3/§7; RELEASE-v0.1.md §1a ("VM results, never card") -->
- **Pending your hand test (O14):** the whole feature set under a finger on a freshly written card
  — `docs/HANDTEST-v0.1.md`, ~15 minutes, 10 lines (lines 9–10 boot the second
  kernel; required, A-127). The physical EC→X key delivery is decided there, not in any VM.
  <!-- RELEASE-v0.1.md §6 + §4 closing paragraph; HANDTEST-v0.1.md -->

**The 8 hand-test lines, each marked** (all **awaiting O14** on a freshly written `199f048b` card —
that re-run is what decides them; component-level evidence noted):

1. Terminal: launch / run a command / survive close / Journal resume — awaiting O14 (component:
   the fatal `readfp` init crash is fixed by Terminal-0002, in the image).
2–3. Key Dialog: untouched dialog self-closes (~110 s), join fails cleanly, second join works —
   awaiting O14 (component: fix 0007 in the image; K11 found the original failure).
4. Double-resume (same activity identity) — awaiting O14 (components: 0008 + the A-55
   double-click fix in the image; K10 accepted the resume side).
5. Read opens PDFs — awaiting O14 (component: shared-mime-info fix in since `c1ddc867`; K15
   diagnosed the original break).
6. Nine launch times, human-style — awaiting O14 (K16 previously recorded 10–25 s slow launches;
   import costs measured in D1; the performance pass is after v0.1 by your order).
7. Brightness keys + slider — awaiting O14 as a line (component: F9/F10 card-proven in K17).
8. Passive mode at zero — awaiting O14 (component: the clamp is card-proven in K17).
9–10. The second kernel: boot 7.3.9 by holding O, then return to 6.18 — awaiting O14 + K19 (VM-proven from
  the shipped bytes; the physical O-key hold can only be proven on the card, A-132).

<!-- HANDTEST-v0.1.md lines 1-8; RELEASE-v0.1.md §4 rows (K10/K11/K15/K16/K17) + §1a (A-132) -->

**Known issues (the short list).**

1. **No `sshkeys.pub` on the card → no agent access.** Step 4 below is mandatory; check the file
   isn't 0 bytes afterwards (one bench card had exactly that).
   <!-- RELEASE-v0.1.md §5 item 1 + §2 step 4 (K17 truncation finding) -->
2. **Tap-to-click is off** in v0.1 (the pad is a plain pointer); it returns after v0.1.
   <!-- RELEASE-v0.1.md §5 item 2 -->
3. **Launches can feel slow / need two attempts** — not yet human-measured on this candidate;
   import costs are measured (D1). Performance pass is after v0.1 by your order.
   <!-- RELEASE-v0.1.md §5 item 3 -->
4. **Mono (sunlight) mode has no UI yet** — driver path ships; manual:
   `echo 1 > /sys/devices/platform/dcon/monochrome`.
   <!-- RELEASE-v0.1.md §5 item 10 -->
5. **The bench serial cable is dead** (zero RX since 12-15) — a bad card write has no console
   rescue path until it's reseated/replaced. Another reason step 4 matters.
   <!-- RELEASE-v0.1.md §5 item 11 -->
6. AT-SPI degrades mid-session (harness-visible only; the hand test doesn't depend on it);
   ReadActivity fork artifact is an open watch item; two-XO chat needs a second XO.
   <!-- RELEASE-v0.1.md §5 items 9, 4 (fork artifact), 12 -->
7. **`/home` is 256 MB, whatever the card's size** (230 MB free: the Journal and every kid's work). The rest
   of the card is left unpartitioned; a first-boot auto-grow is v0.2 work (D71). To use the whole card now,
   from a Linux host after writing it and before first boot (home is partition 3 on this image; check the
   device with `lsblk`): `sudo parted /dev/<card> resizepart 3 100%`, then
   `sudo e2fsck -f /dev/<card>3 && sudo resize2fs /dev/<card>3`.
   <!-- K22 (2026-12-20) found .152's p3 is 256 MiB with 27.9 GiB unpartitioned; SPEC section on the layout -->

**How to write the card** (full detail: `docs/RELEASE-v0.1.md` §2):

1. Confirm the device yourself (`lsblk` before/after plugging in).
2. Verify the source on smarty: `cd ~/Build/Apps/buildroot/output/sdimage-v02chat-199f048b &&
   sha256sum -c SHA256SUMS` (expect OK, sha must be `199f048b…`).
3. `sudo dd if=beetx-v02chat-xo1.img of=/dev/sdb bs=4M conv=fsync status=progress && sync`
   (substitute YOUR confirmed device; this erases the card).
4. Put the allowed public keys in `sshkeys.pub` at the **top level of XOBOOT** (not in its `boot`
   folder), and check it isn't empty afterwards.
5. If keys ever fail: console or SSH as `root`, password `olpc`.
6. Card into the XO-1, power on. If it doesn't start by itself: `ok boot sd:\boot\olpc.fth`.

<!-- RELEASE-v0.1.md §2 steps 1-6 verbatim mechanics; first boot lands on the setup wizard (§3) -->

**After it's written.** You write the card (that's O16) → the card test lane runs on whatever XO
it goes into: K19 (the kernel arbiter, ends with a verified `xo-kernel use 618`) can run as soon
as the card is in an XO — check you're not at that XO first → your O14 hand test → the architect
makes the release call (R1) off your hand test, K19 and D62. Per today's ruling (A-138), the other
card tests (K8/K18) proceed on their own XOs and are off the release gate; O16/O14 stay the gate.
<!-- A-138 items 1-2; RELEASE-v0.1.md §6 -->