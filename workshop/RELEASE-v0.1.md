# v0.1 release — the owner's checklist (XO-1)

**FROZEN 2026-12-24: R1 is done.** v0.1 is image `c3031f8f`, release files `output/release-v0.1-n57/` on smarty
(`xweetx-v0.1-xo1-sd.img.xz`, sha256 `21f14ad9…`). The owner's check on the release card passed (sound heard, menu
Shutdown powered off). What's left is publishing: the GitHub release and the posts.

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

**Refreshed 2026-12-22 (D79, per N37/N51/A-219):** the candidate is **`34a8f259` (N37)** — the
`199f048b` base plus the double-click guard (D74/0011), the session-waits-for-X fix (D76), the
Shutdown/Restart fix (N50), /home auto-grow (N39), multicast in both kernels (N47), the 6.18 point
release (**6.18.70**) and the second kernel moved to **7.4.0-k74** (N33; K28 hardware-proven,
accepted A-213). The shipped artifact is the N51 release file
`output/release-v0.1/xweetx-v0.1-xo1-sd.img.xz` (sha `c72adc5f…`; `xz -dc` of it is byte-exact
`34a8f259…`) — **write the card from the release file** (A-219 correction 2, so what ships is what
was tested); §1/§1a/§2 below carry the new identities. The `199f048b` history stays as history.

**Refreshed 2026-12-23 (N53 re-cut, per A-222/A-223):** the candidate moves from `34a8f259` (N37)
to **`651d816f` (N53)** — the same N37 shape plus the boot-mute fix (sugar3-0013: every boot used
to come up muted until a volume key was pressed — the A-222 bug) and a regenerated `LICENSES.txt`
on the boot partition. The file-by-file gate against `34a8f259` proves the **only code change is
the mute fix** (4 copies of `jarabe/model/sound.pyc`; everything else = rebuild headers, symlinks
and caches — `workshop/reports/n53-bootmute-respin-2026-12-23.md`). The release files were re-cut from it
into **`output/release-v0.1-n53/`** (the old `release-v0.1/` set is marked SUPERSEDED and kept —
nothing deleted); the new `.xz` round-trips byte-exact to `651d816f…` (re-cut log §6b). The VM
grow proof is waived for this re-cut: the rootfs is identical apart from `sound.pyc`, so the N37
first-boot proof stands. **Per A-223 §3 the hand-test card may also be written directly from the
preserved image** `output/sdimage-v02chat-651d816f/beetx-v02chat-xo1.img` — the round-trip proof
makes the two byte-identical. §1/§2 below carry the new identities; the `34a8f259` history stays
as history.

**Refreshed 2026-12-23 (N54 re-cut, per A-224/A-225):** the candidate moves from `651d816f` (N53)
to **`60f43006` (N54)** — the same N53 shape plus the TurtleBlocks Python-3.14 fix
(`sugar-activity-turtleart` 0002: `ast.Num`/`ast.Str` → `ast.Constant`; before this, TurtleBlocks
launched but ran no program — the second v0.1 bug). The patch was proven on .152 first (zero
tracebacks x5 runs, full circle drawn), and the gate against `651d816f` proves the **only code
deltas are the three patched TurtleArt files + their three recompiled .pyc** (zero only-in;
everything else = the recorded rebuild-noise buckets; smarty `/tmp/n54gate/`). Housekeeping: the
first N54 build (`eeae5550`) shipped WITHOUT `LICENSES.txt` — its launcher omitted the A-205 chain
(the N53-attempt-1 bug); the N54R image-step re-run restored it (16,468 B; boot inputs + boot.vfat
verified) with all postchecks green; `eeae5550` is SUPERSEDED and kept. The release files were
re-cut into **`output/release-v0.1-n54/`** (the `release-v0.1-n53/` set is marked SUPERSEDED and
kept — nothing deleted); the new `.xz` round-trips byte-exact to `60f43006…` (re-cut log §6b). The
VM grow proof is waived per A-223 (rootfs identical apart from the TB files). **The hand-test card
may also be written directly from the preserved image**
`output/sdimage-v02chat-60f43006/beetx-v02chat-xo1.img` — the round-trip proof makes the two
byte-identical. §1/§2 below carry the new identities; the `651d816f` history stays as history.

**Refreshed 2026-12-23 (N56 re-cut, per A-231):** the candidate moves from `60f43006` (N54) to **`c53efd97` (N56)** — the same N54 shape plus **16-bit colour** (owner decision: "16 bit and tested kernels only"). The change is one post-build step: `/etc/X11/xorg.conf.d/30-depth16.conf` (geode driver, DefaultDepth 16) plus one line in the fbdev fallback note naming the revert. The file-by-file gate against `60f43006` proves the rootfs delta is EXACTLY those two files: zero pyc code-diffs, and the boot partition (k618.xo1, bzalt.xo1, k74.xo1, olpc.fth) is **byte-identical**, so the kernels are "exactly as shipped in 60f43006" at the byte level (smarty `/tmp/n56gate/` + `rootfs-diff.txt`; launcher log `build-logs/n56-v02chat-20261224T010843Z.log` — busybox and the kernel were rebuilt but produced byte-identical output). The release files were re-cut into **`output/release-v0.1-n56/`** (the `release-v0.1-n54/` set is marked SUPERSEDED and kept — nothing deleted); the new `.xz` round-trips byte-exact to `c53efd97…` (`build-logs/n56recut-20261223.log` §6b). **The 12-24 hand-test card is written from `output/release-v0.1-n56/`** (or the preserved image `output/sdimage-v02chat-c53efd97/beetx-v02chat-xo1.img` — the round-trip proof makes the two byte-identical). Expect `Depth 16` in Xorg's log on first boot — that is the change, not a regression; the way back to 24-bit is deleting the conf and rebooting. §1/§2 below carry the new identities; the `60f43006` history stays as history.

**Refreshed 2026-12-24 (N57 re-cut, per A-234 §4 — the FINAL v0.1 set):** the candidate moves from `c53efd97` (N56) to **`c3031f8f` (N57)** — the same N56 shape plus **sound at boot**. K37's acoustic loopback on .118 measured the N56 state as SILENT (the AC'97 codec comes up with PCM off/0; tail RMS 40–47 ≈ the no-playback floor) while the stock playback values make sound (tail RMS 1428–1431 through the card's own mic). N57 promotes the staged `S40xo-mixer` init script (the five stock csets, guarded, idempotent, runs before Sugar). The file-by-file gate against `c53efd97` proves the rootfs delta is EXACTLY one file added — `/etc/init.d/S40xo-mixer`, byte-identical to the tree copy — zero pyc code-diffs, and the boot partition is byte-identical again (smarty `/tmp/n57gate/`; launcher log `build-logs/n57-v02chat-20261224T091937Z.log`). Hardware proof on .118: with the script copied on, a clean boot comes up PCM on,on / 28,28 + Master Mono on / 17 + External Amplifier on, and the K37 loopback matches the audible runs (tail RMS 1425/1426). The release files were re-cut into **`output/release-v0.1-n57/`** (the `release-v0.1-n56/` set is marked SUPERSEDED and kept — nothing deleted); the new `.xz` round-trips byte-exact to `c3031f8f…` (re-cut §6b + an independent re-verify, `workshop/reports/v0.1-upload-list.md`). **The hand-test card and the publication are written from `output/release-v0.1-n57/`** (or the preserved image `output/sdimage-v02chat-c3031f8f/beetx-v02chat-xo1.img` — the round-trip proof makes the two byte-identical). Reports: `workshop/reports/k37-acoustic-loopback-2026-12-24.md`, `workshop/reports/n57-sound-respin-2026-12-24.md`. §1/§2 below carry the new identities; the `c53efd97` history stays as history.

## 1. The image

| | |
|---|---|
| Release file (what you write) | `xweetx-v0.1-xo1-sd.img.xz` — sha256 `21f14ad9f317b043ded83249de3daee8add822ee8fd1d4e48e98bc0efd21def4`, 84,990,236 bytes |
| Decompressed image | `beetx-v02chat-xo1.img`, sha256 `c3031f8fa7d14eb82d5075e5e6e169a1d3025abd9106039fb3baa8977a52c8c9` (sha8 `c3031f8f`), 2,017,460,224 bytes (1.88 GiB) — round-trip proven exact (N57 re-cut §6b + independent re-verify 2026-12-24 01:32 PST) |
| Where it lives | smarty: `~/Build/Apps/buildroot/output/release-v0.1-n57/` (release dir, own unsigned `SHA256SUMS` — publish as is, A-219); source of record `output/sdimage-v02chat-c3031f8f/` (PRESERVED dir, own SHA256SUMS); the older `output/release-v0.1-n56/`, `release-v0.1-n54/`, `release-v0.1-n53/` and `release-v0.1/` sets are SUPERSEDED (markers inside, kept) |
| Built | N57, 2026-12-24, smarty tree `xo1-v02chat` (incremental from the N56 tree per A-232; worktree `xweetx-n57` @ `46b31079`; N56 shape + `/etc/init.d/S40xo-mixer` per A-234 §4/K37); report `workshop/reports/n57-sound-respin-2026-12-24.md`; launcher log smarty `build-logs/n57-v02chat-20261224T091937Z.log`; re-cut log `build-logs/n57-recut-20261224T09*.log`; previous cut `workshop/reports/n56-depth16-respin-2026-12-23.md` (superseded set) |

**Write from the release dir** (`output/release-v0.1-n57/`, the `.img.xz`) — never the unsuffixed
`sdimage-v02chat/` dir, which future builds overwrite. Per A-223 §3 the preserved image
`sdimage-v02chat-c3031f8f/beetx-v02chat-xo1.img` is byte-identical to what the `.xz` decompresses
to, so it is a proven-equivalent write source for the hand-test card.

Self-contained: one file, whole card. Any card **at least 2,017,460,224 bytes** takes it (a 4 GB
card has room to spare). Since N39 the leftover capacity is NOT left idle: a first-boot
auto-grow (`n39-home-grow`, S01growhome) extends the /home partition and filesystem online to fill
the card — VM first-boot proof on THIS image (256 MiB → 2.2 GiB on a 4 GiB card, online in 2 s, no
second grow on reboot; `workshop/reports/n37-mcast-k74-respin-2026-12-22.md` A-213 §4 gate). Layout
(partitions unchanged since `c1ddc867`, from `board/common/genimage-v02chat.cfg`): MBR disk
signature `4f4c5043`, 4 MiB-aligned — partition 1 `XOBOOT` (128 MiB FAT32, bootable, holds
`olpc.fth` + the four kernel copies `bzimage.xo1`/`k618.xo1` = 6.18.70 and
`bzalt.xo1`/`k74.xo1` = 7.4.0), partition 2 `xo1-root` (ext4 root; `PARTUUID=4f4c5043-02` is what
`olpc.fth` boots), partition 3 `xo-home` (256 MiB ext4, `LABEL=xo-home`, mounted at `/home`, grown
on first boot).

What it carries (build-time verification, N26 log): check-elf PASS (568 ELF, 0 SSE problems);
import probe OK; ssl probe OK (OpenSSL 3.6.2); chat-stack probe OK (gabble-0 + MC5/AccountManager/
salut services); kernel config check OK; no-keys ALL PASS (ships with zero SSH key material,
N10 gate). The v0.1 fix set: sqlite3 (Read), gabble/telepathy + espeak-ng (Chat), nmcli/nmtui,
the A-55 Journal double-click fix, Terminal-0002 (`readfp` fix), sugar3-0007 (Key Dialog
self-timeout), sugar3-0008 (resume-while-starting), shared-mime-info (the Read PDF fix),
**sugar3-0009 / D29 (the sun keys F9/F10 drive the backlight — postcheck 9/9 PASS via
`tools/test-brightness-f9f10.py`)**, **`boot/olpc.fth` with `psmouse.hgpk_mode=GlideSensor`
dropped from both cmdlines (postcheck: 0 of 2 cmdline lines carry it)**, and the root password
`olpc` (N24 onward — §2 step 5). N31 added the second kernel (§1a); **N37 (the shipped candidate)
rebuilt it**: `bzalt.xo1`/`k74.xo1` = 7.4.0-olpcmodern-k74 (rebuilt from pristine 7.4 against the
v02chat toolchain under Buildroot's exact patch flags, A-130/N33 — the banked k74 tarball had been
caught pre-multicast-flip and was re-banked before any card was written) + its module tree at
`/lib/modules/7.4.0-olpcmodern-k74/` (incl. `olpc_dcon`, `.xo-tag` = `74`) + the `xo-kernel`
FIRST_CLASS rule (`FIRST_CLASS="618 74"`). N37 also carries: sugar3-0011 (D74 double-click guard),
the session-waits-for-X fix (D76), the Shutdown/Restart fix (N50: xo-power D-Bus service + jarabe
fallback chain + modal error alert), /home auto-grow (N39, S01growhome), and CONFIG_IP_MULTICAST=y
in both kernels (N47 — the chat stack's multicast need).
Every N26 postcheck re-passed on this build: check-elf PASS, import/ssl/chat-stack probes OK,
kernel-config check OK, no-keys ALL PASS. The Journal fixes (A-126) ride along — this build came
from main after they landed.

## 1a. Two kernels (N31 / A-127; N37 identity)

The card carries two first-class kernels:

| Slot | Kernel | How it boots |
|---|---|---|
| `bzimage.xo1` (= `k618.xo1`) | **6.18.70-olpcmodern** — the default | every normal power-on; `uname -r` = `6.18.70-olpcmodern` |
| `bzalt.xo1` (= `k74.xo1`) | **7.4.0-olpcmodern-k74** — the O-key kernel | hold the O (game) key at power-on (firmware loads `bzalt.xo1`), or from a booted system: `xo-kernel use 74` then reboot |

Guarantees, all proven in the VM from the shipped image bytes (the mechanism was proven on the
`199f048b` lineage, 2026-12-19 — VM results, never "card"; the N37 image carries the same
machinery with the new kernel bytes): first-boot `tidy` preserves the ship state (`bzalt` = the
shipped 7.x, it never undoes it); the boot guard **spares any first-class boot** — an O-key rescue
into the shipped 7.x while 6.18 is active arms no trial and never reboots the card out of it —
while a non-first-class kernel still gets the 900 s trial-reboot guard (`xo-kernel ok` cancels it).
`xo-kernel status` / `list` show active vs alternate; `xo-kernel use 618` returns the default.
FIRST_CLASS is `"618 74"` on this image. **Card-side proof of the 7.x slot exists for 7.4**: K28
(owner at the bench on .152 + the .93 USB-stick run — boots to Sugar Home, lid and brightness
legs, clean returns; ACCEPTED, A-213/A-207) and the owner's .93 head start; HANDTEST lines 9–10
confirm it on the release card itself. **The O-key hold itself is proven by the hand test, not by
the VM** (A-132): a VM cannot hold the O key; the firmware path "hold O at power-on → load
`bzalt.xo1`" is unchanged since N26 and has worked on the card before.

## 2. How to write it (raw dd is the owner's — RULES THAT BITE)

1. Pick the card; confirm the device yourself. `lsblk -o NAME,SIZE,MODEL,TRAN` before and after
   plugging in — the new device of the card's size. Unmount anything the desktop mounted.
2. Verify the source on smarty before writing:
   `cd ~/Build/Apps/buildroot/output/release-v0.1-n54 && sha256sum -c SHA256SUMS`
   (expect `xweetx-v0.1-xo1-sd.img.xz: OK`, sha256 `e36c2ba1…`; the file is UNSIGNED — publish
   as is, no signing step: A-219/A-206).
3. Write (e.g. for `/dev/sdb` — substitute YOUR confirmed device; this erases the card;
   A-219: write the RELEASE file, so what ships is what was tested):
   `xz -dc xweetx-v0.1-xo1-sd.img.xz | sudo dd of=/dev/sdb bs=4M conv=fsync status=progress && sync`
   — the `.xz` decompresses byte-exact to the image `60f43006…` (N54 re-cut round-trip proof); a
   flashing tool like balenaEtcher takes the `.xz` directly.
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
cProfile half — evidence auto-lands in `workshop/reports/o12-evidence-<stamp>/`. The v0.1 close-out path
is the owner's hand test instead (§6): O16 writes this image, then O14 re-runs
`docs/HANDTEST-v0.1.md`.

## 4. What was tested, on which card

| Card / image | Tests | Result | Record |
|---|---|---|---|
| `c89aaf11` card (bootid `92a58e55…`) | K4: Sugar-UI Wi-Fi join (robot-ap, passphrase in-dialog) | **PASS** (result i) | `workshop/reports/k4-sugar-wifi-join-c7c-2026-12-15.md` |
| `adeb4552` O1 card (bootid `8ec54dd0…`) | K10: resume-side acceptance | Journal double-click resume works (Calculate same identity; Read AID triple-match); Terminal **broken at init** (`readfp`) → root cause → fix 0002; Read fork artifact (two processes per resume) recorded | `workshop/reports/k10-resume-side-acceptance-2026-12-15.md` |
| `adeb4552` card | K11: smoke | TB paste PASS; nmcli/nmtui present; in-window join PASS (DHCP `10.42.0.209`); Key Dialog auto-close **FAIL** (no CancelGetSecrets) → fix 0007; tap recorded (`hgpk_mode=GlideSensor`, A-71) | `workshop/reports/k11-smoke-adeb4552-keydialog-2026-12-15.md` |
| `adeb4552` card | K15: Memorize + Read | Memorize: not an activity bug — jarabe relaunch-path crash on stale records (K15 diagnosis). Read: **cannot open PDFs** — shared-mime-info missing (Poppler itself works) → fixed in `c1ddc867` (N17) | `workshop/reports/k15-memorize-launch-diagnosis-2026-12-15.md`, `workshop/reports/k15-read-pdf-validation-2026-12-16.md` |
| `6241db12` card | — | Booted fresh (first-boot wizard), SSH denied (sshkeys.pub not copied), serial console dead → **never tested**; superseded (A-82) | K14 status row |
| `c1ddc867` card | **O14 hand test, 2026-12-17** (`docs/HANDTEST-v0.1.md`) | **FAIL — every line**: the pad did not move the pointer (GlideSensor reports contact only, no position events) and the sun keys did nothing (unbound) | A-103 (architect note); diagnosis → the two fixes below |
| `c1ddc867` card | O15: the owner's input probe | sun keys = **KEY 67/68** (F9 down, F10 up) CONFIRMED; GlideSensor = BTN_TOUCH only, no ABS position; **Mouse mode: the pointer WORKS** (owner finger-confirmed) | A-103 ADDENDUM 1 + 2 |
| `c1ddc867` card (bench, test edits) | K17: D29's extension installed live + GlideSensor dropped from the card's olpc.fth, then reboot | `hgpk_mode` reads **Mouse**; pad enumerates as a pointer; F9 walked the backlight **15→0 in 16 presses, clamped at 0, one F10 brought it back** | `workshop/reports/k17-brightness-card-2026-12-17.md` |
| N24 `ceca82e3` (build-time) | root password + dropbear postchecks | `$5$` shadow entry crypt-matches `olpc`; S50dropbear `-R` only; check-elf + import + ssl + no-keys PASS | TASKS N24 row |
| **N26 `edcc9629` (the candidate)** | FRESH rebuild from `ceca82e3` carrying both O14 fixes + postchecks | `VERDICT: PASS`; 0009 binding 9/9 PASS; assembled-image olpc.fth: **0 of 2** cmdline lines carry hgpk_mode; check-elf / import / ssl / chat-stack / no-keys green | TASKS N26 row; smarty log `build-logs/n26-v02chat-2026-12-17.log` |
| **N31 `199f048b`** | FRESH two-kernel build + postchecks; VM proof of both kernels from the shipped bytes (QEMU) | `n31 exit 0`; all N26 probes re-PASS; slots distinct and correct; **VM (6.18)**: `uname -r` = `6.18.68-olpcmodern`, first-boot tidy preserves bzalt = k73d61, corrupt-then-tidy restores it, guard spares first-class boots and still tries a non-first-class one, `use 73d61`/`use 618` flip with sha verification; **VM (7.3.9)**: `uname -r` = `7.3.9-olpcmodern-k73d61`, `olpc_dcon` loads from the injected tree, guard silent on the O-key-equivalent boot (trial not armed) | `workshop/reports/n31-two-kernel-image-2026-12-19.md`; smarty log `build-logs/n31-v02chat-2026-12-19.log` |
| **N37 `34a8f259`** | Rebuild of the N31 shape: k74 tarball re-banked from pristine 7.4 after the multicast flip was found missing (N47); image step re-run N38b path | k618 slot untouched (`bzimage`==`k618`, 6.18.70); k74 tree `7.4.0-olpcmodern-k74`, `.xo-tag`=74; multicast price measured ≤8 KB and paid (N47); **VM first-boot proof**: /home grown 256 MiB → 2.2 GiB online, no second grow, markers intact (A-213 §4 gate) | `workshop/reports/n37-mcast-k74-respin-2026-12-22.md` |
| **N53 `651d816f`** | N37 shape + sugar3-0013 boot-mute fix (A-222); LICENSES.txt regenerated from the N53 tree after the first respin (`cc877618`) missed the A-205 legal-info chain | File-by-file gate vs `34a8f259`: 2,535 differ / 0 only-in (7,665 files each); **only code delta = 4 copies of `jarabe/model/sound.pyc`** (the fix); 2,216 header-only pyc + 315 bucketed non-code (symlinks, re-salt, caches); kernels byte-identical to N37 | `workshop/reports/n53-bootmute-respin-2026-12-23.md` |
| **N54 `60f43006` (the shipped candidate)** | N53 shape + sugar-activity-turtleart 0002 ast.Constant fix (A-224; TurtleBlocks ran no program on Python 3.14 — proven on .152 first, zero tracebacks x5); first build `eeae5550` missed `LICENSES.txt` (launcher omitted the A-205 chain — the N53-attempt-1 bug), restored by the N54R image-step re-run | Gate vs `651d816f` (rdump + diff -rq + pyc header-strip): 326 differ / **0 only-in**; **code deltas = exactly the three patched TurtleArt files + their three recompiled .pyc**; everything else = recorded noise buckets (busybox rebuild bytes same size+version, 10 `.so` build-dates, shadow re-salt, bundle dotfile metadata, caches, header-only pyc); all postchecks green incl. N54-c byte-identity vs the proof extraction | `workshop/reports/n54-tb-astconstant-respin-2026-12-23.md`; smarty logs `build-logs/n54r-v02chat-20261223T123858Z.log`, `/tmp/n54gate/` |
| **N51 release files (first cut, superseded)** | Cut from `sdimage-v02chat-34a8f259`: img.xz + source.tar + sbom.json + SHA256SUMS | xz round-trip byte-exact to `34a8f259…` (§3); `sha256sum -c` 3/3 OK; source.tar = nested rebuild at the release commit `66d3da3a` | `workshop/reports/n51-release-files-2026-12-22.md` |
| **N51 re-cut (N53-era, superseded)** | Cut from `sdimage-v02chat-651d816f` into `output/release-v0.1-n53/`; old `release-v0.1/` marked SUPERSEDED, kept | Round-trip `xz -dc` == `651d816f…` EXACT (§6b); `sha256sum -c` 3/3 OK; source.tar 2,581 entries / 0 exclusion leaks / test-extract `legal-info.sha256 -c` PASS (nested repo @ `f2bc20af`, N53-tree legal-info); sbom 188 packages / 91 GPL / 0 null source hashes; GPL lines 91; re-cut log smarty `build-logs/n53recut-20261223.log` | `workshop/reports/n53-bootmute-respin-2026-12-23.md` §re-cut |
| **N51 re-cut (N54, the shipped set)** | Cut from `sdimage-v02chat-60f43006` into `output/release-v0.1-n54/`; `release-v0.1-n53/` marked SUPERSEDED, kept | Round-trip `xz -dc` == `60f43006…` EXACT (§6b); `sha256sum -c` 3/3 OK; source.tar 2,584 entries / 0 exclusion leaks / test-extract `legal-info.sha256 -c` PASS, nested repo @ `8ab867b4` carries the 0002 patch file; sbom 188 packages / 91 GPL / 0 null source hashes; re-cut log smarty `build-logs/n54recut-20261223.log` | `workshop/reports/n54-tb-astconstant-respin-2026-12-23.md` §5 |
| K28 (7.4 hardware) | Owner at the bench: .152 boot + .93 USB-stick run on the 7.4 tag | boots to Sugar Home (chime→Home 1:22–1:27); lid and brightness legs owner-verified on .93; clean returns to 6.18; **ACCEPTED, not outstanding** (A-213/A-207) | `workshop/reports/k28-linux-7.4-card-2026-12-21.md`; A-213 |
| **`60f43006` / release file** | O16 write + O14 hand test (incl. lines 7b/7c/7d, 8a/8b, 9–10) | **pending the owner** (hand test 2026-12-23/24; A-223 §3: the preserved image is a proven-equivalent write source) | O16 / O14 rows |
| `651d816f` | — | superseded for O16 by `60f43006` (N54 — the TurtleBlocks fix); stays as the lineage + fallback | O16 / O14 rows |
| `34a8f259` | — | superseded for O16 by `651d816f` → `60f43006`; stays as the fallback lineage (A-131) | O16 / O14 rows |
| `199f048b` | — | superseded for O16 by `34a8f259` → `651d816f`; stays as the fallback lineage (A-131) | O16 / O14 rows |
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
   `workshop/reports/d1-import-cost-by-cause-2026-12-16.md`); the cProfile confirm/refute half also rides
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

1. The owner writes the release file `xweetx-v0.1-xo1-sd.img.xz` (§2) — that is O16.
2. The owner runs the hand test (`docs/HANDTEST-v0.1.md`, ~15–20 minutes: lines 1–8 + 7b volume,
   7c battery icon, 7d screenshot, 8a/8b Shutdown+Restart, 9–10 the second kernel 7.4.0; recheck
   list 2, 4, 9, 10). That is the O14 run; results go to the architect, who records them in
   `workshop/reports/`.
3. R1 (architect) makes the release-candidate decision off the O14 evidence + `workshop/reports/r1-evidence-v0.1.md`;
   any announcement is the owner's (+ architect's), from `docs/release/` — not this document's.

The scripted card session (§3) can still run on the written card if deeper evidence is wanted, and
can be rehearsed first on the virtual XO-1 on smarty (D24 `tools/vxo.sh`, A-88 — VM results are
always labelled "VM"; v0.1 is still decided on the card).

Audit context: `docs/SDCARD-BY-HAND.md` is the blank-card/by-hand procedure (four partitions
including an empty XO-4 root, old kernel hashes) — it is **not** the release write path; this
document supersedes it for v0.1. Full audit: `workshop/reports/d20-v01-release-mechanics-2026-12-16.md`.