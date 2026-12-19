# v0.1 release — the owner's checklist (XO-1)

Status: **candidate ready, NOT yet announced.** This is the mechanics document — image, checksums,
how to write a card, what was tested where, known issues. No announcement text here (R1 owns the
release decision; A-87/D20 owns this checklist). Scope: **XO-1 only** (owner decision O4,
2026-12-16); the XO-4 track is v0.2.

**Refreshed 2026-12-17 (D32, per A-108):** the candidate moved from `c1ddc867` (N17) to
`edcc9629` (N26) — the same base plus the two fixes for the failed O14 hand test of 2026-12-17
(the touchpad and the brightness keys). Everything below names `edcc9629`; the older cards stay
in the evidence table as history.

**Refreshed 2026-12-19 (N31, per A-127/A-131):** the candidate moves from `edcc9629` (N26) via
`3866c50c` (N30, the Journal fixes) to **`199f048b` (N31)** — the two-kernel image: 6.18.68 LTS
as the default boot and 7.3.9 stable as the O-key second kernel (§1a). Everything below now names
`199f048b`. This image supersedes `3866c50c` for O16 (A-131 §3); `edcc9629` stays as the fallback;
all three preserved dirs stay until R1.

## 1. The image

| | |
|---|---|
| File | `beetx-v02chat-xo1.img` |
| sha256 | `199f048bc75bd1ec7b31772dd791c2360eaeacdde6751c7292d4c08887a0307f` (sha8 `199f048b`) |
| Size | 2,017,460,224 bytes (1.88 GiB) |
| Where it lives | smarty: `~/Build/Apps/buildroot/output/sdimage-v02chat-199f048b/` (PRESERVED dir — has its own `SHA256SUMS`; `sha256sum -c` re-verified 2026-12-19) |
| Built | N31, 2026-12-19, smarty `FRESH=1 DEDICATED -j12` (launched 12:34 UTC; `n31 exit 0` at 13:16:15 UTC), log `~/Build/Apps/build-logs/n31-v02chat-2026-12-19.log` |

**Write from the preserved `sdimage-v02chat-199f048b/` dir**, never the unsuffixed
`sdimage-v02chat/` — future builds overwrite the unsuffixed dir.

Self-contained: one file, whole card. Any card **at least 2,017,460,224 bytes** takes it (a 4 GB
card has room to spare); leftover capacity stays unallocated — no resize step. Layout (partitions
unchanged since `c1ddc867`, from `board/common/genimage-v02chat.cfg`): MBR disk signature `4f4c5043`,
4 MiB-aligned — partition 1 `XOBOOT` (128 MiB FAT32, bootable, holds `olpc.fth` + the four kernel
copies `bzimage.xo1`/`k618.xo1` = 6.18.68 and `bzalt.xo1`/`k73d61.xo1` = 7.3.9), partition 2
`xo1-root` (ext4 root; `PARTUUID=4f4c5043-02` is what `olpc.fth` boots), partition 3 `xo-home`
(256 MiB ext4, `LABEL=xo-home`, mounted at `/home`).

What it carries (build-time verification, N26 log): check-elf PASS (568 ELF, 0 SSE problems);
import probe OK; ssl probe OK (OpenSSL 3.6.2); chat-stack probe OK (gabble-0 + MC5/AccountManager/
salut services); kernel config check OK; no-keys ALL PASS (ships with zero SSH key material,
N10 gate). The v0.1 fix set: sqlite3 (Read), gabble/telepathy + espeak-ng (Chat), nmcli/nmtui,
the A-55 Journal double-click fix, Terminal-0002 (`readfp` fix), sugar3-0007 (Key Dialog
self-timeout), sugar3-0008 (resume-while-starting), shared-mime-info (the Read PDF fix),
**sugar3-0009 / D29 (the sun keys F9/F10 drive the backlight — postcheck 9/9 PASS via
`tools/test-brightness-f9f10.py`)**, **`boot/olpc.fth` with `psmouse.hgpk_mode=GlideSensor`
dropped from both cmdlines (postcheck: 0 of 2 cmdline lines carry it)**, and the root password
`olpc` (N24 onward — §2 step 5). N31 adds the second kernel (§1a): `bzalt.xo1`/`k73d61.xo1` =
7.3.9-olpcmodern-k73d61 (rebuilt against the v02chat toolchain under Buildroot's exact patch
flags, A-130) + its 13-module tree at `/lib/modules/7.3.9-olpcmodern-k73d61/` (incl.
`olpc_dcon`, `.xo-tag` = `73d61`) + the `xo-kernel` FIRST_CLASS rule (`FIRST_CLASS="618 73d61"`).
Every N26 postcheck re-passed on this build: check-elf PASS, import/ssl/chat-stack probes OK,
kernel-config check OK, no-keys ALL PASS. The Journal fixes (A-126) ride along — this build came
from main after they landed.

## 1a. Two kernels (N31 / A-127)

The card carries two first-class kernels:

| Slot | Kernel | How it boots |
|---|---|---|
| `bzimage.xo1` (= `k618.xo1`) | **6.18.68-olpcmodern** — the default | every normal power-on; `uname -r` = `6.18.68-olpcmodern` |
| `bzalt.xo1` (= `k73d61.xo1`) | **7.3.9-olpcmodern-k73d61** — the O-key kernel | hold the O (game) key at power-on (firmware loads `bzalt.xo1`), or from a booted system: `xo-kernel use 73d61` then reboot |

Guarantees, all proven in the VM from the shipped image bytes (2026-12-19 — VM results, never
"card"): first-boot `tidy` preserves the ship state (`bzalt` = k73d61, it never undoes it); the
boot guard **spares any first-class boot** — an O-key rescue into the shipped 7.x while 6.18 is
active arms no trial and never reboots the card out of it — while a non-first-class kernel still
gets the 900 s trial-reboot guard (`xo-kernel ok` cancels it). `xo-kernel status` / `list` show
active vs alternate; `xo-kernel use 618` returns the default. Card-side proof of 7.3.9 on real
hardware is pending (the D62 side-by-side + the HANDTEST 7.x section); today's evidence is VM.
**The O-key hold itself is proven by O14, not by the VM** (A-132): a VM cannot hold the O key, so
Leg B booted `bzalt.xo1` directly — the firmware path "hold O at power-on → load `bzalt.xo1`" is
unchanged since N26 and has worked on the card before, and the owner's HANDTEST 7.x section is its
v0.1 proof.

## 2. How to write it (raw dd is the owner's — RULES THAT BITE)

1. Pick the card; confirm the device yourself. `lsblk -o NAME,SIZE,MODEL,TRAN` before and after
   plugging in — the new device of the card's size. Unmount anything the desktop mounted.
2. Verify the source on smarty before writing:
   `cd ~/Build/Apps/buildroot/output/sdimage-v02chat-199f048b && sha256sum -c SHA256SUMS`
   (expect `beetx-v02chat-xo1.img: OK`; full sha must be the `199f048b…` above).
3. Write (e.g. for `/dev/sdb` — substitute YOUR confirmed device; this erases the card):
   `sudo dd if=beetx-v02chat-xo1.img of=/dev/sdb bs=4M conv=fsync status=progress && sync`
4. **The sshkeys.pub step — do not skip** (without it no agent can reach the card unless you use
   the §2 step 5 fallback — exactly what happened with the `6241db12` card): put the allowed
   public keys in `sshkeys.pub` at the **top level of XOBOOT** (not in its `boot` folder);
   `S49sshkeys` installs them at boot:
   `sudo mount /dev/sdb1 /mnt && cat <keys>.pub | sudo tee /mnt/sshkeys.pub && sudo umount /mnt`.
   The agent key (the Pi 5 Hermes runs on) has fingerprint
   `SHA256:8eFlRAXFUkJXc8lbH38I4oqiGaQDJhAmRn4LLxqcJHo`; adding yours or smarty's lets you log in
   too. Copying an `sshkeys.pub` off an older working card works as well. **Check the file is not
   empty afterwards** — K17 found `/boot/sshkeys.pub` truncated to 0 bytes on the bench card
   (cause unknown; that one truncation was the whole key-auth outage).
5. **Fallback if keys ever fail: the root password is `olpc`** (owner rule, A-91; public by
   design on our own bench images). N24 postcheck: `/etc/shadow` carries a `$5$` hash that
   crypt-matches `olpc` (not empty, not `*`), and S50dropbear runs with no flags that would block
   password logins. Console login as `root`, or SSH with the password. Every other password rule
   is unchanged: stock XOs, Wi-Fi and the owner's own passwords stay as they were — never asked
   for, typed or recorded.
6. Card into the XO-1, power on. If it doesn't start by itself: `ok boot sd:\boot\olpc.fth`.

## 3. What a fresh card shows

First boot lands on the **first-boot setup wizard** (fresh state); complete it and Sugar's
home view comes up. With `sshkeys.pub` in place, dropbear accepts the agent key and the bench can
reach the card over SSH; without it, the `root`/`olpc` fallback (§2 step 5) still gets you in.
Once the card is reachable, the whole scripted card session is one command
(`tools/o12-session/run-session.sh`, D17 runbook): K14(a) Terminal, K14(b) Key Dialog self-close
+ clean failure, K14(c) double-resume, K15 Read re-test, K16 timed human-style launches, D1
cProfile half — evidence auto-lands in `reports/o12-evidence-<stamp>/`. The v0.1 close-out path
is the owner's hand test instead (§6): O16 writes this image, then O14 re-runs
`docs/HANDTEST-v0.1.md`.

## 4. What was tested, on which card

| Card / image | Tests | Result | Record |
|---|---|---|---|
| `c89aaf11` card (bootid `92a58e55…`) | K4: Sugar-UI Wi-Fi join (robot-ap, passphrase in-dialog) | **PASS** (result i) | `reports/k4-sugar-wifi-join-c7c-2026-12-15.md` |
| `adeb4552` O1 card (bootid `8ec54dd0…`) | K10: resume-side acceptance | Journal double-click resume works (Calculate same identity; Read AID triple-match); Terminal **broken at init** (`readfp`) → root cause → fix 0002; Read fork artifact (two processes per resume) recorded | `reports/k10-resume-side-acceptance-2026-12-15.md` |
| `adeb4552` card | K11: smoke | TB paste PASS; nmcli/nmtui present; in-window join PASS (DHCP `10.42.0.209`); Key Dialog auto-close **FAIL** (no CancelGetSecrets) → fix 0007; tap recorded (`hgpk_mode=GlideSensor`, A-71) | `reports/k11-smoke-adeb4552-keydialog-2026-12-15.md` |
| `adeb4552` card | K15: Memorize + Read | Memorize: not an activity bug — jarabe relaunch-path crash on stale records (K15 diagnosis). Read: **cannot open PDFs** — shared-mime-info missing (Poppler itself works) → fixed in `c1ddc867` (N17) | `reports/k15-memorize-launch-diagnosis-2026-12-15.md`, `reports/k15-read-pdf-validation-2026-12-16.md` |
| `6241db12` card | — | Booted fresh (first-boot wizard), SSH denied (sshkeys.pub not copied), serial console dead → **never tested**; superseded (A-82) | K14 status row |
| `c1ddc867` card | **O14 hand test, 2026-12-17** (`docs/HANDTEST-v0.1.md`) | **FAIL — every line**: the pad did not move the pointer (GlideSensor reports contact only, no position events) and the sun keys did nothing (unbound) | A-103 (architect note); diagnosis → the two fixes below |
| `c1ddc867` card | O15: the owner's input probe | sun keys = **KEY 67/68** (F9 down, F10 up) CONFIRMED; GlideSensor = BTN_TOUCH only, no ABS position; **Mouse mode: the pointer WORKS** (owner finger-confirmed) | A-103 ADDENDUM 1 + 2 |
| `c1ddc867` card (bench, test edits) | K17: D29's extension installed live + GlideSensor dropped from the card's olpc.fth, then reboot | `hgpk_mode` reads **Mouse**; pad enumerates as a pointer; F9 walked the backlight **15→0 in 16 presses, clamped at 0, one F10 brought it back** | `reports/k17-brightness-card-2026-12-17.md` |
| N24 `ceca82e3` (build-time) | root password + dropbear postchecks | `$5$` shadow entry crypt-matches `olpc`; S50dropbear `-R` only; check-elf + import + ssl + no-keys PASS | TASKS N24 row |
| **N26 `edcc9629` (the candidate)** | FRESH rebuild from `ceca82e3` carrying both O14 fixes + postchecks | `VERDICT: PASS`; 0009 binding 9/9 PASS; assembled-image olpc.fth: **0 of 2** cmdline lines carry hgpk_mode; check-elf / import / ssl / chat-stack / no-keys green | TASKS N26 row; smarty log `build-logs/n26-v02chat-2026-12-17.log` |
| **N31 `199f048b` (the candidate)** | FRESH two-kernel build + postchecks; VM proof of both kernels from the shipped bytes (QEMU) | `n31 exit 0`; all N26 probes re-PASS; slots distinct and correct; **VM (6.18)**: `uname -r` = `6.18.68-olpcmodern`, first-boot tidy preserves bzalt = k73d61, corrupt-then-tidy restores it, guard spares first-class boots and still tries a non-first-class one, `use 73d61`/`use 618` flip with sha verification; **VM (7.3.9)**: `uname -r` = `7.3.9-olpcmodern-k73d61`, `olpc_dcon` loads from the injected tree, guard silent on the O-key-equivalent boot (trial not armed) | `reports/n31-two-kernel-image-2026-12-19.md`; smarty log `build-logs/n31-v02chat-2026-12-19.log` |
| **`199f048b`** | O16 write + O14 re-run (+ the HANDTEST 7.x section) | **pending the owner** | O16 / O14 rows |
| `edcc9629` | O16 write + O14 re-run | superseded for O16 by `199f048b`; stays as the fallback (A-131) | O16 / O14 rows |

So: the candidate carries both O14 fixes, each proven in isolation — the keys by K17 on the live
card (Sugar-side binding: F9/F10 move the real backlight sysfs both ways, clamped), the pad by
O15's finger check plus K17's post-edit state (Mouse mode enumerates a working pointer) — and
together at build time by N26's postchecks. The physical EC→X key delivery and the whole feature
set under a finger are what the O14 re-run on a freshly written card decides.

## 5. Known issues (v0.1)

1. **Card reachability**: images ship with zero key material (N10 no-keys gate, fail-closed). No
   `sshkeys.pub` on XOBOOT → no agent access. §2 step 4 is mandatory; check the file is not
   truncated to 0 bytes (K17 found exactly that on the bench card).
2. **Touchpad: tap-to-click is OFF in v0.1.** The pad works as a plain pointer in Mouse mode
   (owner finger-confirmed, O15/K17), but the GlideSensor mode that carried the tap-to-click path
   (A-67/K5) was dropped by N26 — it reported contact with no position, i.e. a dead pointer (the
   O14 failure). The X tap snippet stays in the image but is inert in Mouse mode. Tap-to-click
   returns with a later pad decision, after v0.1.
3. **Launch timing is not yet human-measured**: harness observations were "launches need 2
   attempts" and 10–25 s slow launches (K16 — the O14 re-run's line 6 times all nine launches).
   Import costs are measured (D1: Calculate avg 14.8 s, shell 23.5 s, from C4 captures;
   `reports/d1-import-cost-by-cause-2026-12-16.md`); the cProfile confirm/refute half also rides
   the scripted session. The performance pass (WP-19) comes after v0.1 by the owner's order.
4. **Journal resume edges**: 0008 + the A-55 double-click fix are in the candidate; O14's line 4
   verifies double-resume on the re-run. K10 also recorded a ReadActivity fork artifact (two
   processes per resume) — open watch item, not yet root-caused.
5. **Memorize**: the activity is healthy (K15); the "no clean launch" symptom was a jarabe
   relaunch crash on stale/half-initialised records — a harness/workflow condition, mitigated by
   0008/A-55, not an activity defect.
6. **Key Dialog**: by design (0007) an untouched dialog self-closes at ~110 s
   (`SECRETS_TIMEOUT`), the join fails cleanly, and a second join works (A-19/A-26). O14's lines
   2–3 verify this on the re-run.
7. **Terminal**: the `readfp` init crash (fatal on `adeb4552`) is fixed by 0002 in the candidate;
   O14's line 1 verifies it (launch / take a command / survive close / Journal resume).
8. **Read PDFs**: broken on every image before `c1ddc867` (shared-mime-info missing — GIO sniffed
   everything as octet-stream); fixed in the candidate; O14's line 5 verifies it. Note the image
   ships only the compiled `mime.cache` (Gio reads it fine; the full DB files are not installed —
   N17 finding, architect's call if ever needed).
9. **AT-SPI degrades mid-session (G1)**: rows vanish from a mapped Journal and Resume disappears
   after ShowObject (card run 11). Harness-visible; the hand test does not depend on AT-SPI. P3
   follow-up after v0.1: reproduce on the virtual XO-1 first, then a screenshot-verifying harness.
10. **Mono (sunlight) mode has no UI (D27 F4)**: the driver path ships —
    `/sys/devices/platform/dcon/monochrome`, group-writable video via S12 — but nothing sets it.
    Manual for now: `echo 1 > /sys/devices/platform/dcon/monochrome` (0 restores; luminance-mono).
    D33 (v0.2, under `ask`) adds the Frame display-palette switch.
11. **No serial fallback on the bench right now**: the XO-1 serial cable has been physically dead
    (zero RX) since 2026-12-15 20:24 UTC while the adapter + broker stayed healthy — cable/connector
    fault (K14). Until it is reseated/replaced, a bad card write has no console rescue path — another
    reason §2 step 4 matters.
12. **Chat across two XOs** needs a second XO on the bench (O6, optional). Single-XO chat stack is
    in the image (gabble + espeak-ng; Wi-Fi join proven, K4).
13. **XO-4 is out of scope for v0.1** (O4, owner 2026-12-16); XO-4 rows are P2 / v0.2.
14. **Journal entries can be lost after a power cut during an index rebuild** (stock Sugar 0.122, found
   in the VM by D47): if power goes while the datastore is rebuilding its index, the next rebuild treats
   half-written records as corrupt and deletes those entries (122 of 2000 in the test). It needs an unclean
   stop during a rebuild, which on an XO follows an earlier unclean stop. Fixed in the VM (D49, D50: no loss
   in the cut-power tests). The owner chose to ship the fix in v0.1 (2026-12-19): it landed with the N30
   rebuild and rides into this candidate — `199f048b` is built from main after the fix (A-126) landed, and
   this doc now names that sha.

## 6. After the card is written (O16 → O14 → R1)

1. The owner writes `199f048b` (§2) — that is O16.
2. The owner re-runs the hand test (`docs/HANDTEST-v0.1.md`, ~15 minutes, 8 lines: Terminal,
   Key Dialog self-close + join, double resume, Read PDF, nine launch times, brightness keys +
   slider, passive mode — plus the optional 7.x section for the second kernel). That is the O14
   re-run; results go to the architect, who records them in `reports/`.
3. R1 (architect) makes the release-candidate decision off the O14 re-run evidence; any
   announcement is the owner's + architect's, not this document's.

The scripted card session (§3) can still run on the written card if deeper evidence is wanted, and
can be rehearsed first on the virtual XO-1 on smarty (D24 `tools/vxo.sh`, A-88 — VM results are
always labelled "VM"; v0.1 is still decided on the card).

Audit context: `docs/SDCARD-BY-HAND.md` is the blank-card/by-hand procedure (four partitions
including an empty XO-4 root, old kernel hashes) — it is **not** the release write path; this
document supersedes it for v0.1. Full audit: `reports/d20-v01-release-mechanics-2026-12-16.md`.