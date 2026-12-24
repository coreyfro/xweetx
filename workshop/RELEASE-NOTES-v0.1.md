# v0.1 release notes — BEETX/XWEETX for the XO-1

<!-- The owner's release notes (moved from docs/ on 2026-12-24: the public text is docs/release/v0.1-RELEASE-PAGE.md).
     D63/D79. Plain words for the owner. Every claim cites its source line in an HTML comment.
     One page. No marketing tone. Mechanics detail lives in workshop/RELEASE-v0.1.md;
     public drafts live in docs/release/. Refreshed 2026-12-22 (cron-2030, D79): the candidate
     identity moved 199f048b (N31) -> 34a8f259 (N37) and the shipped artifact is the N51 release
     file. Refreshed 2026-12-23 (cron-0200, N53 re-cut per A-222/A-223): candidate -> 651d816f
     (N53 = N37 + the boot-mute fix), release files re-cut into output/release-v0.1-n53/.
     Refreshed 2026-12-23 (cron-0430, N54 re-cut per A-224/A-225): candidate -> 60f43006
     (N54 = N53 + the TurtleBlocks Python-3.14 fix), release files re-cut into
     output/release-v0.1-n54/.
     Refreshed 2026-12-23 (N56 re-cut per A-231): candidate -> c53efd97
     (N56 = N54 + 16-bit colour; owner decision "16 bit and tested kernels
     only"), release files re-cut into output/release-v0.1-n56/.
     Refreshed 2026-12-24 (N57 re-cut per A-234 §4/K37): candidate -> c3031f8f
     (N57 = N56 + sound at boot: /etc/init.d/S40xo-mixer, the stock AC'97
     playback values; K37 measured the N56 state silent at boot), release
     files re-cut into output/release-v0.1-n57/ -- THE FINAL v0.1 SET.
     Claims per A-215: ONLY what a test proved; everything else says "untested" or "planned". -->

**What this is.** A complete education OS for the XO-1 laptop, written to an SD card: one file,
the whole card. Sugar desktop, Terminal, Read, Write, Journal, chat, and the network tools, all in
one image. Built with Buildroot 2026.02.3 and our Sugar 0.122-series patch set. This is the N57
candidate `c3031f8f` (the N56 shape plus **sound at boot** — A-234 §4: K37 measured the N56 state
silent through the card's own microphone while the stock mixer values make sound; N57 sets those
stock values from `/etc/init.d/S40xo-mixer` at every boot, before Sugar; both kernels are
byte-identical to N54's), and the shipped artifact is
the N57 re-cut release file `xweetx-v0.1-xo1-sd.img.xz` (84,990,236 B; `xz -dc` of it is
byte-exact the image `c3031f8f…` — round-trip hash proven twice, smarty
`build-logs/n57-recut-20261224T09*.log` §6b + independent re-verify 2026-12-24 01:32 PST). XO-1 only — the XO-4 track is v0.2.
<!-- RELEASE-v0.1.md header ("Scope: XO-1 only (O4)"); n57 recut log Verification §6b;
     A-219 correction 2 (the owner writes the RELEASE file, so what ships is what was tested);
     A-223 §3 (the preserved image is a proven-equivalent write source);
     workshop/reports/k37-acoustic-loopback-2026-12-24.md + workshop/reports/n57-sound-respin-2026-12-24.md -->

**The release files.** On smarty, `~/Build/Apps/buildroot/output/release-v0.1-n57/` (nothing
uploaded yet; the older `release-v0.1-n56/`, `release-v0.1-n54/`, `release-v0.1-n53/` and
`release-v0.1/` sets are marked SUPERSEDED and kept):

| File | sha256 |
|---|---|
| `xweetx-v0.1-xo1-sd.img.xz` (85 MB — the card image) | `21f14ad9f317b043ded83249de3daee8add822ee8fd1d4e48e98bc0efd21def4` |
| `xweetx-v0.1-source.tar` (1.9 GB — repo at the build commit + every package's source and licence + provenance notes) | `50349fb65a525e6f9ac314eb2632efabd27b7186f60fc142f679462a05154f76` |
| `sbom.json` (188 packages, machine-readable parts list) | `8825c2a63510f31d75159ddad2c21edfb471d8552a664e522dcb49571b2b28e5` |
| `SHA256SUMS` — **publish AS IS, unsigned** (you have no signing key for v0.1; decision C) | over the three |

Decompressed image: 2,017,460,224 bytes — any card ≥ that size takes it.
<!-- n51 report Artifacts table; A-219 correction 1 (no "sign those three hashes" anywhere);
     A-206 decision C -->

**The card carries two kernels:**

| Slot | Kernel | How it boots |
|---|---|---|
| default | **6.18.70-olpcmodern** (LTS) | every normal power-on |
| O key | **7.4.0-olpcmodern-k74** (stable) | hold the O (game) key at power-on, or `xo-kernel use 74` + reboot |

Both kernels carry the full fix set and the chat-stack multicast fix (`CONFIG_IP_MULTICAST=y`;
N47, and the N37 rebuild caught that the banked k74 tarball predated the flip — fixed before any
card was written). The guard never boots you out of either shipped kernel.
<!-- workshop/reports/n37-mcast-k74-respin-2026-12-22.md (k74 rebuild, module tree
     lib/modules/7.4.0-olpcmodern-k74, FIRST_CLASS "618 74"); N47 row; xo-kernel.conf -->

**What's new versus the stock OS.**

- **The Journal survives a power cut.** Stock Sugar can lose entries when power dies mid index
  rebuild; this image carries the fix (verified in VM power-cut tests: no loss).
<!-- RELEASE-v0.1.md §5 item 14 (D47 found it, D49/D50 fixed, owner chose to ship, A-126) -->
- **16-bit colour, as on OLPC's own images.** v0.1 draws at 16-bit — about twice our 24-bit
  drawing speed on this hardware (K31 measured it), and the mode OLPC's own software used.
  Colours are very slightly less smooth than 24-bit; that is the design, not a fault. Way back
  to 24-bit: delete `/etc/X11/xorg.conf.d/30-depth16.conf` on the card and reboot.
<!-- A-231 (owner: "16 bit and tested kernels only"); workshop/reports/k31-depth16-2026-12-23.md (2.0-2.1x
     blit throughput, K31); N56 gate (the conf + the fallback-note line are the ONLY rootfs
     delta vs 60f43006). Never phrase this "faster than the original XO" -- we have not
     measured that; the claim is strictly vs our own 24-bit drawing speed. -->
- **It boots with sound — measured, not inferred.** Two bugs were stacked here. N53 fixed the
  first: the mute switch was never restored, so nothing played until you pressed a volume key
  (A-222, found by the Hermes probe; sugar3-0013, native test 5/5). But K37's acoustic loopback
  on .118 (2026-12-24) then measured the card STILL coming up silent: the AC'97 codec itself
  boots with PCM off/0, and only Sugar's Master restore ran. The stock OLPC mixer values DO make
  sound through the card's own speaker+microphone (tail RMS ~1430 vs a ~46 silence floor), so
  N57 sets exactly those five stock values from `/etc/init.d/S40xo-mixer` at every boot, before
  Sugar — and the loopback was repeated on .118 with the script installed: audible, matching the
  stock-value runs (tail RMS 1425/1426). The file-by-file gate proves the new image differs from
  the N56 candidate only in that one added file. Hand test 7a (`espeak-ng -w /tmp/h.wav "hello" && aplay /tmp/h.wav`
  right after a fresh boot) is the listen check, and it passed on the release card (owner, 12-24).
<!-- A-222 (N53 mute fix); workshop/reports/k37-acoustic-loopback-2026-12-24.md (booted = silent, stock
     values = sound, objective); A-234 §4 (N57 promotion gate); workshop/reports/n57-sound-respin-2026-12-24.md
     (build + gate + .118 card verification); HANDTEST 7a -->
- **Shutdown and Restart from Sugar's menu work.** The stock 0.122 menu left the XO hanging
  (you found it on .93, and it happens on 6.18 too — an image bug, not a 7.4 finding); fixed
  (xo-power D-Bus service + jarabe fallback chain + a modal error alert instead of the silent
  hang). Software chain VM-proven end-to-end, and menu Shutdown powered off the release card (owner, 12-24; hand-test 8a).
<!-- N50 row; workshop/reports/n50-session-shutdown-2026-12-22.md §9; HANDTEST 8a/8b; A-213 §1 -->
- **Your work space fills the card.** First boot grows /home to use the whole card (a 4 GB card
  gives about 2 GB instead of 256 MB; corrected 12-24, A-252). VM first-boot proof on THIS image: grown 256 MiB → 2.2 GiB,
  online, no second ioctl on reboot, markers intact.
<!-- N39 row; workshop/reports/n37-mcast-k74-respin-2026-12-22.md A-213 §4 gate (first-boot proof on the
     N37 image, PASS); supersedes the old "/home is 256 MB" known issue -->
- **The sun keys drive the real backlight — down to zero, and back.** F9 down / F10 up, clamped at
  both ends — proven on a live card and again on your bench 12-22. At zero the backlight is off
  but the reflective screen stays readable under a lamp or daylight (**passive mode**).
<!-- D92 claim line 1 (workshop/reports/d92-keys-and-clock-2026-12-23.md); K17; K19 Part 4; owner bench
     12-22; HANDTEST 7/8 -->
- **The volume keys work** (code + library level proven, D91: F11/F12 bound in the shell table,
  step 0–100, any press unmutes; the Frame slider follows both ways). Physical keypress → keysym
  is the one link left: hand-test 7b.
<!-- D91 report workshop/reports/d91-volume-keys-2026-12-22.md; D92 claim line 2; A-214; HANDTEST 7b -->
- **Screenshots to the Journal** (Alt+1 or Print), **Alt+Tab / Alt+Shift+Tab** switch activities,
  **Alt+Escape closes** one. **Ctrl+Q does nothing** — there is no binding anywhere in the shell;
  phrase "close" as Alt+Escape.
<!-- D92 claim lines 3-5; HANDTEST 7d -->
- **Most other XO-1 special keys do nothing in v0.1** — search, gear (fn+space), the top-right
  frame key, overlay, the game modifiers, and the five chassis frame buttons (desk-review verdict:
  no binding path exists in the shipped image). Binding them is v0.2. No language key exists;
  layout rides Sugar's keyboard settings.
<!-- D92 claim lines 6, 8; OLPC-QOL #18/#19; v0.2 -->
- **The clock sets itself over the network** — chrony runs from boot, steps the clock whenever it
  is >1 s off (even years off; the RTC comes up January 2013), keeps the hardware clock right, and
  re-triggers whenever a connection comes up. Desk-verified by construction; needs Wi-Fi + NTP
  reachability.
<!-- D92 claim line 9; OLPC-QOL #33 -->
- **The touchpad works as a pointer** (tap-to-click is off in v0.1 — see known issues). Wi-Fi join
  proven on a card, in-dialog. Chat stack in the image (gabble/telepathy).
  Terminal, Read (PDFs), Write stacks all fixed and present.
<!-- RELEASE-v0.1.md §1/§4/§5; K4/K11/K15/K17 rows -->
- **Root password is `olpc`** — a deliberate, public fallback on our own bench images so a card is
  never unreachable. Console or SSH.
<!-- RELEASE-v0.1.md §2 step 5 (A-91 owner rule); N24 postcheck -->

**What changed since the candidate you last tested (`199f048b`, N31).**

- The double-click guard (D74, sugar3-0011): fast double-clicking a Journal entry used to start
  4–5 instances and freeze the XO; now exactly one window, proven in the VM at 256 MB.
- The session now waits for X before starting Sugar (D76) — the 7.x boot that died with
  "_start_window_manager AttributeError" cannot recur.
- The 7.x display fix (patches 0001–0003, gpio-cs5535): the black-panel fault on 7.x is gone at
  register level (K27: bit 11 HIGH 6568/6568 samples) — and the second kernel moved **7.3.9 →
  7.4.0** (N33/N37), which K28 then proved on real hardware (boots to Home on .152 and on your
  .93 stick run; lid and brightness legs; clean returns; ACCEPTED, A-213/A-207).
- The 6.18 slot moved **6.18.68 → 6.18.70** (point release; A-143's "bump at each new build").
- Shutdown/Restart fix (N50), /home auto-grow (N39), multicast in both kernels (N47), and the
  k74-tarball catch (N37 — the banked 7.4 tarball predated the multicast flip; rebuilt and
  re-proven before any card was written).
<!-- D74/D76/K26-K28/N33/N37/N47/N50/N39 rows; workshop/reports/o14-handtest-2026-12-20.md (the failures
     these fix); workshop/reports/k27-gpio-fix-2026-12-21.md; K28 acceptance A-213 -->

**The hand test (DONE for the release, 2026-12-24: your check on the release card passed: 7a sound heard, 8a
Shutdown powered off; results table in `docs/HANDTEST-v0.1.md`).** The original plan, for the record: Lines 1–8 + 7b/7c/7d +
8a/8b on a normal boot; lines 9–10 for the second kernel. Recheck list: **lines 2, 4** (failed
the 2026-12-20 run; component fixes since proven — D75 chain, D74 VM at 256 MB) and **9, 10**
(the new 7.4.0 tags). Everything else is proven at component, VM or earlier-card level and the
hand test confirms it under a finger on the release card.
<!-- HANDTEST-v0.1.md (refreshed this pass); A-215 §3 (7c battery icon, 7d screenshot added);
     r1-evidence pack claim rows -->

**Claims and their basis — one place.** The R1 evidence pack carries the full claim table
(`workshop/reports/r1-evidence-v0.1.md`, refreshed this pass with the new identity): every claim marked
**[card]**, **[VM]** or **[build]**, with what is still pending and the pass condition. Per A-215,
anything without a test says "untested" or "planned" — including the low-battery behaviour:
Sugar shuts the XO down at 5% on battery (after a 90 s boot grace) to protect the Journals, and
that is claimed **untested on hardware** only — the first check needs the charger unplugged and
comes after 12-25 (the warning-then-countdown patch is staged for v0.2, `patches/v0.2/sugar3/0014`,
native tests 8/8).
<!-- A-215 (claims discipline); A-218 §1 (the v0.1 claim note); A-218 §2 (staged patch, K34);
     OLPC-QOL #13 -->

**Not in v0.1 yet (and the plan).** Same list as the public release page (A-215 §3): boot
animation; power saving and sleep (lid, idle, power button — battery runs down faster than the
original OLPC OS until this lands); tablet mode (fold-flat switch, rotate button, game pad as
arrows); language and keyboard from the laptop's factory data; and sharing activities between two
XOs — the v0.2 headline (machinery built and VM-proven; two real XOs next). Low-battery warnings
join the power package. Software updates are later still.
<!-- OLPC-QOL.md (owner's list, 2026-12-23); A-215 §2 (Q1-Q4 design rows, after 12-25);
     A-217 (lane split); docs/release/v0.1-RELEASE-PAGE.md (same section, public wording) -->

**Known issues (the short list).**

1. **No `sshkeys.pub` on the card → no agent access.** Step 4 below is mandatory; check the file
   isn't 0 bytes afterwards (one bench card had exactly that).
2. **Tap-to-click is off** in v0.1 (the pad is a plain pointer); it returns after v0.1.
3. **Launches can feel slow / need two attempts** — not yet human-measured on this candidate;
   import costs are measured (D1). Performance pass is after v0.1 by your order.
4. **Mono (sunlight) mode has no UI yet** — driver path ships; manual:
   `echo 1 > /sys/devices/platform/dcon/monochrome`.
5. **The bench serial cable is dead** (zero RX since 12-15) — a bad card write has no console
   rescue path until it's reseated/replaced. Another reason step 4 matters.
6. AT-SPI degrades mid-session (harness-visible only; the hand test doesn't depend on it);
   ReadActivity fork artifact is an open watch item; two-XO chat needs a second XO.
7. **Special keys**: most XO-1-only keys and the chassis frame buttons do nothing (D92 verdict);
   close is Alt+Escape, Ctrl+Q does nothing; no language key.
8. **Low battery**: silent badge only, auto-shutdown at 5% untested on hardware (A-218); v0.2
   patch staged.
<!-- items 1-6 carried from the 12-19 version (sources unchanged); 7-8 new per D92/A-218.
     The old item 7 ("/home is 256 MB") is REMOVED — n39-home-grow ships in this image and the
     first-boot VM proof is in the N37 report -->

**How to write the card** (full detail: `workshop/RELEASE-v0.1.md` §2):

1. Confirm the device yourself (`lsblk` before/after plugging in).
2. Verify the source on smarty: `cd ~/Build/Apps/buildroot/output/release-v0.1-n57 &&
   sha256sum -c SHA256SUMS` (expect 3/3 OK; the img.xz sha must be `21f14ad9…`).
3. `xz -dc xweetx-v0.1-xo1-sd.img.xz | sudo dd of=/dev/sdX bs=4M conv=fsync status=progress && sync`
   (substitute YOUR confirmed device; this erases the card). A flashing tool like balenaEtcher
   takes the `.xz` directly.
4. Put the allowed public keys in `sshkeys.pub` at the **top level of XOBOOT** (not in its `boot`
   folder), and check it isn't empty afterwards.
5. If keys ever fail: console or SSH as `root`, password `olpc`.
6. Card into the XO-1, power on. If it doesn't start by itself: `ok boot sd:\boot\olpc.fth`.
<!-- A-219 correction 2 (write the RELEASE file); n51 report verification §2-3 -->

**After it's written (DONE 2026-12-24).** You wrote the card from the release file, your check passed, K38 recorded
the fresh card, and R1 is done: v0.1 is `c3031f8f`. The plan, for the record: you write the card (O16) from the release file → the hand test (O14) on
that exact card → the architect makes the release call (R1) off your results and this pack. Per
A-138 the other card tests (K8/K18) are off the release gate. Publish (owner: late 12-24 Pacific): upload the four
release files to the GitHub release and post SHA256SUMS as is — no signing step.
<!-- r1-evidence §4 (gate chain, refreshed identity); A-138; A-219 correction 1 -->
