# R1 evidence pack — v0.1 candidate `199f048b` (D68, facts only)

**Purpose (A-145):** so the release call is quick once the card results land. One row per v0.1
claim: the evidence so far, what is still pending, and the pass condition. **Facts only — no
verdict here; the verdict is the architect's (R1).**

Candidate: `beetx-v02chat-xo1.img`, sha256 `199f048bc75bd1ec7b31772dd791c2360eaeacdde6751c7292d4c08887a0307f`
(sha8 `199f048b`), 2,017,460,224 bytes; preserved dir smarty
`~/Build/Apps/buildroot/output/sdimage-v02chat-199f048b/` (own SHA256SUMS, re-verified 2026-12-19).
Built N31 2026-12-19, `FRESH=1 DEDICATED -j12`, `n31 exit 0` 13:16:15 UTC.

**Label convention (RELEASE-v0.1.md §1a):** every number below carries its basis —
**[VM]** = QEMU on smarty (never claimed as card evidence; TCG where noted), **[card]** = a real
bench card, **[build]** = build-time postcheck/gate on the built image. Compiled 2026-12-20
(cron-0030) from the repo records; sources named per row.

**Panel-visibility caveat (A-161, added 2026-12-20 cron-1300):** wherever this pack cites
**73d61 / 7.3.9** boot evidence, the evidence is kernel-level (boots, banners, timings, memory,
DCON sysfs state, framebuffer CONTENT in memory). Nothing here claims 7.3 *shows Sugar on the
panel* — K19's fb-read and DCON-sysfs checks cannot see the panel, and O14 line 9 (owner's
second XO-1, 7.3.9 O-key boot, 2026-12-20) **FAILED**: black panel updating only on X-VT
re-entry (`reports/o14-handtest-2026-12-20.md`; K26 open, diagnosis held pending access).
A 7.3 panel claim requires a person's eyes (O14-style) on the specific build.

## 1. The claim table

| # | Claim | Evidence so far (basis) | Still pending | Pass condition |
|---|---|---|---|---|
| 1 | Two kernels and the O key | N31 build record `reports/n31-two-kernel-image-2026-12-19.md`: slots distinct/correct; from the SHIPPED BYTES [VM]: both `uname -r` verified (6.18.68-olpcmodern / 7.3.9-olpcmodern-k73d61), first-boot tidy preserves `bzalt`, guard spares any first-class boot, `xo-kernel use` flips with sha verification. D62 `reports/d62-kernel-comparison-2026-12-19.md`: kernel choice moves no boot phase over noise (Part A §7.2 [VM]); shipped-bytes delta +0.382 s to login on 7.3.9, entirely init→session-launcher, memory at login equal (Part B §3 [VM]). | K19 (card arbiter, needs O16): SPEC 6 three-boot benchmark on BOTH kernels. O14 lines 9–10 (physical O-key hold + return to 6.18 — a VM cannot hold the O key, A-132; firmware path unchanged since N26). | K19 medians on real hardware for both kernels + O14 lines 9–10 PASS. |
| 2 | Journal survives a kill | D47 found the stock defect [VM]: power cut mid index-rebuild → 122 of 2000 entries rmtree'd. D49 fix + kill proof [VM] (`reports/d49-data-loss-fix-vm-2026-12-18.md` §0/§3): 3 kills (DC 50/700/1500) → all 2000 entries standing, 0 zero-length property files, 0 quarantined, next boot sees index stale → full rebuild. D50 patch 0003 [VM] (`reports/d50-writeback-nonrecomputable-gaps-vm-2026-12-18.md`): kill proof PASS again (DC 1550 → 2000/2000, 0 empty, 0 quarantined) AND the +4.8 s rebuild tax recovered. D62 §7.4 re-ran one kill per candidate kernel [VM, 2000-seed rootfs — kernel-vs-kernel valid, NOT a v0.1 durability claim per its §7.6-5 disclosure]. Shipped in v0.1 by owner choice (2026-12-19); landed with the N30 rebuild, rides into `199f048b` (A-126). | None on the gate — the claim is VM-proven by design; the release notes state exactly that scope ("verified in VM power-cut tests"). | Met at the stated VM scope (D49/D50 kill proofs); 2000-seed-rootfs basis disclosed above. |
| 3 | Brightness keys (sun keys drive the real backlight) | sugar3-0009 (D29) in the image; build-time postcheck 9/9 PASS via `tools/test-brightness-f9f10.py` (N26, re-passed on N31) [build]. K17 live card (`reports/k17-brightness-card-2026-12-17.md`): F9 walked the backlight 15→0 in 16 presses, clamped at 0, one F10 brought it back [card — with test edits, disclosed]. O15 owner probe: sun keys = KEY 67/68 confirmed [card]. **A-159 owner report (2026-12-20, second XO-1, v0.1 card, hand-finished first boot): brightness keys work [card, owner, second XO-1, informal]. Plus cron-1130 card verification on .152 after finishing its intro: XTEST F9 x4 walked 15→11, F10 x4 back to 15, on BOTH 6.18.68 and 7.3.9-olpcmodern-k73d61 (`reports/k19-start-to-home-and-launches-2026-12-20.md` Part 4) — the earlier "keys dead" card result was the unfinished intro (A-158/A-159), resolved; claim-3 card basis reinstated.** | O14 line 7 (keys + Frame slider on the freshly written candidate card). | O14 line 7 PASS. |
| 4 | Passive mode (readable at backlight zero) | Component proven: the clamp at zero is card-proven (K17 — backlight fully off at 0) [card]. The claim itself (reflective screen readable under lamp/daylight, one press up restores) is an owner visual check — no proxy exists. Distinct from mono/sunlight mode, which has no UI in v0.1 (known issue 10). **A-159 owner report (2026-12-20, second XO-1, v0.1 card): backlight 0 works (passive mode) [card, owner, second XO-1, informal] — corroborates the zero-clamp component on v0.1; the readability visual check remains the owner's (O14 line 8).** | O14 line 8. | O14 line 8 PASS. |
| 5 | Terminal | Fatal `readfp` init crash found on the `adeb4552` card (K10, `reports/k10-resume-side-acceptance-2026-12-15.md`) → root-caused → fix Terminal-0002 in the candidate [card history]. VM: Terminal launched and ran clean in D58 (stage S3) and the D67 rehearsals [VM]. | O14 line 1 (launch / command / survive close / Journal resume). | O14 line 1 PASS. |
| 6 | Key dialog (self-close + clean join) | K11 found the original failure on card: untouched-dialog auto-close FAIL, no CancelGetSecrets (`reports/k11-smoke-adeb4552-keydialog-2026-12-15.md`) [card]. Fix sugar3-0007 in the candidate: untouched dialog self-closes at ~110 s (`SECRETS_TIMEOUT`), join fails cleanly, second join works — by design (A-19/A-26) [build]. | O14 lines 2–3. | Lines 2–3 PASS. |
| 7 | Double resume | Fixes in the candidate: sugar3-0008 (resume-while-starting) + the A-55 double-click fix. K10 accepted the resume side on card: Calculate same identity, Read AID triple-match (`reports/k10-resume-side-acceptance-2026-12-15.md`) [card]. | O14 line 4 (double-click an entry straight away while it is still starting). | Line 4 PASS (exactly one window, no error). |
| 8 | Read opens PDFs | K15 diagnosed the original break on card: shared-mime-info missing, GIO sniffed everything octet-stream; Poppler itself worked (`reports/k15-read-pdf-validation-2026-12-16.md`) [card]; fixed since `c1ddc867`. D58 F3: Read-with-PDF leg 6/6 PASS on the CANDIDATE rootfs — live Gio mime, ShowObject opened Read, log clean (`reports/d58-wp19-memory-open-work-2026-12-19.md` §2/F3) [VM, candidate rootfs]. Note: the image ships only the compiled `mime.cache` (N17 finding — Gio reads it fine; full DB files not installed). | O14 line 5 (PDF from a USB stick). | Line 5 PASS. |
| 9 | Launch times | Harness history: K16 recorded "launches need 2 attempts" + 10–25 s slow launches [harness, pre-fix candidate]. Import costs measured: D1 Calculate avg 14.8 s, shell 23.5 s (`reports/d1-import-cost-by-cause-2026-12-16.md`). D67 rehearsal: nine DIRECT launches, exec→window medians 4.15/4.16 s, all HIT attempt 1, TCG label, per-activity spread ±26 % (`reports/d67-k12-rehearsal-2026-12-19.md` §2.1) [VM]. D62: first jarabe window 14.90/14.79 s after boot [VM]. Known issue 3 stands: NOT yet human-measured on this candidate. | O14 line 6 — the nine human-style timings ARE the measurement; K16 resolves there (frozen by A-96). | Line 6 numbers recorded (each activity opens on first click); the judgement is the architect's — no preset threshold. |
| 10 | Idle memory | D62 §7.3 [VM, dedicated settled boots]: idle Σ PSS at Home 99,497 kB (6.18) vs 99,741 kB (7.3.9) — product-equivalent 94.9/95.2 MB; MemTotal−MemAvail 62.1/62.5 MB; ZERO swap both; equal within ~0.25 MB. D58 [VM, candidate rootfs]: idle used 63,348 kB « SPEC's 150 MB budget; with three activities open, peak 128,364 kB and swap starts TRIVIALLY at the third (560 kB / 140 pages, zram cross-checks). | K19 measures idle memory + swap on the card (SPEC 6 benchmark). | SPEC 150 MB budget — VM evidence passes; the card number is K19's. |
| 11 | Boot time | D62 §7.2 [VM, TCG]: boot→Home medians 17.70 s (6.18) vs 17.49 s (7.3.9); every range overlaps → no difference over noise in any phase. Part B §3 [VM, shipped bytes]: T0→login 11.252 vs 11.634 s (+0.382 s on 7.3.9, entirely init→session-launcher; kernel→init identical); A-137 breakdown: the delta is distributed (crng init +0.219 s, olpc_dcon load +0.172 s, rcS +0.158 s) — no single named source. | K19 — start-to-Home on the real XO-1, medians of 3, both kernels. | K19 card medians (no preset threshold; equality is the documented VM expectation). |
| 12 | Root password `olpc` | N24 build-time postcheck: `/etc/shadow` carries a `$5$` hash that crypt-matches `olpc` (not empty, not `*`); S50dropbear runs with no flag blocking password logins; re-passed on N26/N31 postchecks [build]. Owner rule A-91; public by design on our own bench images (RELEASE-v0.1.md §2 step 5). Independently crypt-verified via debugfs on the v02zy card image (N28 scoping proof, 2026-12-19) — same mechanism, sibling image. | None (build-time claim). | Met at build time; disclosed as postcheck evidence, not a card run. |
| 13 | No keys in the image | N10 gate (A-70, commit `3b676bf`): every `mk-*-sdimage.sh` runs `tools/check-no-keys.sh` BEFORE genimage — fail-closed if `sshkeys.pub` / `authorized_keys{,2}` / `id_*` appear anywhere (tree sweep + debugfs ext4 walk + vfat scan); N31 build log: "no-keys ALL PASS" [build, candidate]. | None — fail-closed gate by construction. | Met (N31 log). |

## 2. Known issues (RELEASE-v0.1.md §5, carried verbatim in scope)

1. **Card reachability**: images ship zero key material (N10 gate) — no `sshkeys.pub` on XOBOOT
   → no agent access; §2 step 4 is mandatory, and the file must not be 0 bytes afterwards (K17
   found exactly that truncation on the bench card).
2. **Tap-to-click is OFF in v0.1**: the pad is a plain pointer in Mouse mode (owner
   finger-confirmed, O15/K17); the GlideSensor mode that carried tap-to-click was dropped by N26
   (it reported contact with no position — the O14 failure). Tap-to-click returns after v0.1.
3. **Launch timing not yet human-measured on this candidate** (K16's 10–25 s / two-attempt
   observations predate the fixes; D1 import costs measured; WP-19 performance pass is after v0.1
   by the owner's order).
4. **Journal resume edges**: 0008 + the A-55 double-click fix are in the candidate (O14 line 4
   verifies); K10's ReadActivity fork artifact (two processes per resume) is an open watch item,
   not root-caused.
5. **Memorize**: healthy (K15); the "no clean launch" symptom was a jarabe relaunch crash on
   stale/half-initialised records — harness/workflow condition, mitigated by 0008/A-55.
6. **Key Dialog**: by design (0007) an untouched dialog self-closes at ~110 s; O14 lines 2–3 verify.
7. **Terminal**: the `readfp` init crash is fixed by 0002; O14 line 1 verifies.
8. **Read PDFs**: fixed since `c1ddc867` (shared-mime-info); image ships only the compiled
   `mime.cache` (N17 finding — architect's call if the full DB is ever needed); O14 line 5 verifies.
9. **AT-SPI degrades mid-session (G1)**: harness-visible only; the hand test does not depend on
   AT-SPI. P3 follow-up after v0.1.
10. **Mono (sunlight) mode has no UI (D27 F4)**: driver path ships
    (`/sys/devices/platform/dcon/monochrome`, group-writable video via S12); manual:
    `echo 1 > /sys/devices/platform/dcon/monochrome` (0 restores). D33 (v0.2, under `ask`) adds
    the Frame switch. Do not conflate with passive mode (claim 4).
11. **No serial fallback on the bench right now**: the XO-1 serial cable has been physically dead
    (zero RX) since 2026-12-15 20:24 UTC — a bad card write has no console rescue path until it
    is reseated/replaced (another reason §2 step 4 matters).
12. **Chat across two XOs** needs a second XO on the bench (O6, optional); the single-XO chat
    stack is in the image (gabble + espeak-ng; Wi-Fi join proven, K4).
13. **XO-4 is out of scope for v0.1** (O4, owner 2026-12-16); XO-4 rows are P2 / v0.2.
14. **Journal entries can be lost after a power cut during an index rebuild** (stock Sugar 0.122,
    found by D47) — FIXED in this candidate (claim 2 above; D49/D50 proofs; owner chose to ship,
    A-126). Listed here because the release notes name the stock behaviour.

## 3. Point releases v0.1 is behind (A-143)

- v0.1 ships **6.18.68** and **7.3.9**. Re-checked live from kernel.org `releases.json` THIS RUN
  (2026-12-20 ~00:35 PST): newest tags **7.4-rc7, 7.3.10, 6.18.69** — v0.1 is **one point release
  behind on both lines** (6.18.69, 7.3.10); 7.4 is still rc7, not a stable candidate. This matches
  A-143's own confirmation (kernel.org, 2026-12-19 ~17:50 PST).
- **Ruling (A-143 §2):** the v0.1 candidate `199f048b` is FROZEN for O16/O14/K19 — no respin for
  point releases. The SPEC 6 "newest point release" rule applies at each NEW image build (N34 and
  every later build bump the pin first: 6.18 in `mkdefconfig.sh`, the 7.x tag in
  `build-alt-kernel.sh`). Per A-143 §2 this list IS the known-issue entry R1 must carry.
- N33 (daily 7.x re-check) is due 2026-12-20 in the BUILD lane; as of this run 7.4 is still rc7.

## 4. What decides v0.1 (the gate chain, current state)

1. **O16** (owner): write `199f048b` per `docs/RELEASE-v0.1.md` §2 — pending the owner.
2. **O14** (owner): the hand test re-run, `docs/HANDTEST-v0.1.md` — 8 lines + lines 9–10 for the
   second kernel (required, A-127); ~15 minutes; PASS/FAIL per line goes to the architect.
3. **K19** (Hermes, after O16): the kernel arbiter — SPEC 6 three-boot benchmark on both kernels
   (`tools/kernel-ab.sh`, A-141 unreachable-trial escalation armed), pad/F9/F10/DCON checks, ends
   with a verified `xo-kernel use 618`.
4. **R1** (architect): the release decision off O14 + K19 + D62, using this pack.

Per A-138, K8/K18 proceed on their own XOs and are OFF the release gate; O16/O14 stay the gate.
Nothing on the Hermes side blocks the chain: K19's harness is armed, O14's doc is final, and the
card-lane runbooks (K8/K18/K12) are rehearsed (D65/D67). Everything currently waits on the owner
(O16 write, then O14).

## 5. Source index

- `docs/RELEASE-v0.1.md` (mechanics, §4 card-history table, §5 known issues), `docs/RELEASE-NOTES-v0.1.md` (D63, owner-facing), `docs/HANDTEST-v0.1.md` (O14 lines 1–10).
- Builds/postchecks: `reports/n31-two-kernel-image-2026-12-19.md`, TASKS rows N24/N26/N31.
- Kernels/perf: `reports/d62-kernel-comparison-2026-12-19.md` (§3 Part B, §7 Part A, §7.4 kills), A-137 breakdown in the same report §3.1.
- Journal durability: `reports/d47-rebuild-batching-ab-vm-2026-12-18.md`, `reports/d49-data-loss-fix-vm-2026-12-18.md`, `reports/d50-writeback-nonrecomputable-gaps-vm-2026-12-18.md`.
- Memory/boot/launch: `reports/d58-wp19-memory-open-work-2026-12-19.md`, `reports/d67-k12-rehearsal-2026-12-19.md`, `reports/d65-card-harness-rehearsals-2026-12-19.md` (K8/K18 rehearsals — sibling images, off-gate), `reports/d1-import-cost-by-cause-2026-12-16.md`.
- Card history: `reports/k4-sugar-wifi-join-c7c-2026-12-15.md`, `reports/k10-resume-side-acceptance-2026-12-15.md`, `reports/k11-smoke-adeb4552-keydialog-2026-12-15.md`, `reports/k15-read-pdf-validation-2026-12-16.md`, `reports/k17-brightness-card-2026-12-17.md`.
- Rulings: A-126 (ship the Journal fix), A-127/A-131/A-132 (two-kernel candidate, O-key proof by O14), A-138 (gate split), A-143 (point releases, freeze), A-145 (this row).