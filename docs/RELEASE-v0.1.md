# v0.1 release — the owner's checklist (XO-1)

Status: **candidate ready, NOT yet announced.** This is the mechanics document — image, checksums,
how to write a card, what was tested where, known issues. No announcement text here (R1 owns the
release decision; A-87/D20 owns this checklist). Scope: **XO-1 only** (owner decision O4,
2026-12-16); the XO-4 track is v0.2.

## 1. The image

| | |
|---|---|
| File | `beetx-v02chat-xo1.img` |
| sha256 | `c1ddc8679cbf6901b339702013acc73d4c184955d314d45010f2f7584401dde9` (sha8 `c1ddc867`) |
| Size | 2,017,460,224 bytes (1.88 GiB) |
| Where it lives | smarty: `~/Build/Apps/buildroot/output/sdimage-v02chat-c1ddc867/` (PRESERVED dir — has its own `SHA256SUMS`) |
| Built | N17, 2026-12-16 ~03:07 PST, smarty, dedicated mode; `build.sh exit 0`, log `~/Build/Apps/build-logs/v02chat-n17-sharedmime-20261216.log` |

**Write from the preserved `sdimage-v02chat-c1ddc867/` dir**, never the unsuffixed
`sdimage-v02chat/` — future builds overwrite the unsuffixed dir. (N20, the clean-room rebuild
in flight 2026-12-16, writes there too.)

Self-contained: one file, whole card. Any card **at least 2,017,460,224 bytes** takes it (a 4 GB
card has room to spare); leftover capacity stays unallocated — no resize step. Layout (from
`board/common/genimage-v02chat.cfg`): MBR disk signature `4f4c5043`, 4 MiB-aligned —
partition 1 `XOBOOT` (128 MiB FAT32, bootable, holds `olpc.fth` + the three kernel copies
`bzimage.xo1`/`bzalt.xo1`/`k618.xo1`), partition 2 `xo1-root` (ext4 root; `PARTUUID=4f4c5043-02`
is what `olpc.fth` boots), partition 3 `xo-home` (256 MiB ext4, `LABEL=xo-home`, mounted at `/home`).

What it carries (build-time verification, N17 log): check-elf PASS; import probe OK (python3 +
sugar3 + jarabe + the GI stack under pentium2 qemu); ssl probe OK (OpenSSL 3.6.2); chat-stack
probe OK (gabble-0 + MC5/AccountManager/salut services); kernel config check (MSR, IOPL/IOPERM,
DEVMEM, STRICT_DEVMEM on; IO_STRICT off — the devmem-capable 6.18.66 kernel); no-keys ALL PASS
(ships with zero SSH key material, N10 gate); 48/48 postcheck tests. Stack: sqlite3 (Read),
gabble/telepathy + espeak-ng (Chat), nmcli/nmtui, hgpk touchpad kernel, the A-55 Journal
double-click fix, Terminal-0002 (`readfp` fix), sugar3-0007 (Key Dialog self-timeout),
sugar3-0008 (resume-while-starting), shared-mime-info (the Read PDF fix — N17).

## 2. How to write it (raw dd is the owner's — RULES THAT BITE)

1. Pick the card; confirm the device yourself. `lsblk -o NAME,SIZE,MODEL,TRAN` before and after
   plugging in — the new device of the card's size. Unmount anything the desktop mounted.
2. Verify the source on smarty before writing:
   `cd ~/Build/Apps/buildroot/output/sdimage-v02chat-c1ddc867 && sha256sum -c SHA256SUMS`
   (expect `beetx-v02chat-xo1.img: OK`; full sha must be the `c1ddc867…` above).
3. Write (e.g. for `/dev/sdb` — substitute YOUR confirmed device; this erases the card):
   `sudo dd if=beetx-v02chat-xo1.img of=/dev/sdb bs=4M conv=fsync status=progress && sync`
4. **The sshkeys.pub step — do not skip** (this is O12's second half; without it no agent can
   reach the card — exactly what happened with the `6241db12` card): put the allowed public keys
   in `sshkeys.pub` at the **top level of XOBOOT** (not in its `boot` folder); `S49sshkeys`
   installs them at boot:
   `sudo mount /dev/sdb1 /mnt && cat <keys>.pub | sudo tee /mnt/sshkeys.pub && sudo umount /mnt`
   The agent key (the Pi 5 Hermes runs on) has fingerprint
   `SHA256:8eFlRAXFUkJXc8lbH38I4oqiGaQDJhAmRn4LLxqcJHo`; adding yours or smarty's lets you log in
   too. Copying an `sshkeys.pub` off an older working card works as well.
5. Card into the XO-1, power on. If it doesn't start by itself: `ok boot sd:\boot\olpc.fth`.

## 3. What a fresh card shows

First boot lands on the **first-boot setup wizard** (fresh state — seen on the `6241db12` card,
camera evidence `reports/k14-card-access-firstboot-still-2026-12-16.png`); complete it and Sugar's
home view comes up. With `sshkeys.pub` in place, dropbear accepts the agent key and the bench can
reach the card over SSH; without it, SSH is denied for every agent key (root has no password by
design). Once the card is reachable, the whole scripted card session is one command
(`tools/o12-session/run-session.sh`, D17 runbook): K14(a) Terminal, K14(b) Key Dialog self-close +
clean failure, K14(c) double-resume, K15 Read re-test, K16 timed human-style launches, D1 cProfile
half — evidence auto-lands in `reports/o12-evidence-<stamp>/`.

## 4. What was tested, on which card

| Card / image | Tests | Result | Record |
|---|---|---|---|
| `c89aaf11` card (bootid `92a58e55…`) | K4: Sugar-UI Wi-Fi join (robot-ap, passphrase in-dialog) | **PASS** (result i) | `reports/k4-sugar-wifi-join-c7c-2026-12-15.md` |
| `adeb4552` O1 card (bootid `8ec54dd0…`) | K10: resume-side acceptance | Journal double-click resume works (Calculate same identity; Read AID triple-match); Terminal **broken at init** (`readfp`) → root cause → fix 0002; Read fork artifact (two processes per resume) recorded | `reports/k10-resume-side-acceptance-2026-12-15.md` |
| `adeb4552` card | K11: smoke | TB paste PASS; nmcli/nmtui present; in-window join PASS (DHCP `10.42.0.209`); Key Dialog auto-close **FAIL** (no CancelGetSecrets) → fix 0007; tap recorded (`hgpk_mode=GlideSensor`, A-71) | `reports/k11-smoke-adeb4552-keydialog-2026-12-15.md` |
| `adeb4552` card | K15: Memorize + Read | Memorize: not an activity bug — jarabe relaunch-path crash on stale records (K15 diagnosis). Read: **cannot open PDFs** — shared-mime-info missing (Poppler itself works) → fixed in `c1ddc867` (N17) | `reports/k15-memorize-launch-diagnosis-2026-12-15.md`, `reports/k15-read-pdf-validation-2026-12-16.md` |
| `6241db12` card | — | Booted fresh (first-boot wizard), SSH denied (sshkeys.pub not copied), serial console dead → **never tested**; superseded by `c1ddc867` (A-82) | K14 status row |
| **`c1ddc867` (the candidate)** | card session scripted, not yet run | awaiting O12 (this checklist) | D17: `reports/d17-o12-card-runbook-2026-12-16.md` |

So: the candidate itself has **no card test yet** — every fix it carries was diagnosed on earlier
cards and verified at build time; the O12 card session is what proves them on hardware.

## 5. Known issues (v0.1, from the K reports)

1. **Card reachability**: images ship with zero key material (N10 no-keys gate, fail-closed). No
   `sshkeys.pub` on XOBOOT → no agent access. §2 step 4 is mandatory.
2. **Launch timing is not yet human-measured**: harness observations were "launches need 2
   attempts" and 10–25 s slow launches (K16 — pending, rides the O12 session). Import costs are
   measured (D1: Calculate avg 14.8 s, shell 23.5 s, from C4 captures;
   `reports/d1-import-cost-by-cause-2026-12-16.md`); the cProfile confirm/refute half also rides
   O12. The performance pass (WP-19) comes after v0.1 by the owner's order.
3. **Journal resume edges**: 0008 + the A-55 double-click fix are in the candidate; K14(c)
   double-resume verification pending. K10 also recorded a ReadActivity fork artifact (two
   processes per resume) — open watch item, not yet root-caused.
4. **Memorize**: the activity is healthy (K15); the "no clean launch" symptom was a jarabe
   relaunch crash on stale/half-initialised records — a harness/workflow condition, mitigated by
   0008/A-55, not an activity defect.
5. **Key Dialog**: by design (0007) an untouched dialog self-closes at ~110 s
   (`SECRETS_TIMEOUT`), the join fails cleanly, and a second join works (A-19/A-26). K14(b)
   verifies this on the candidate card.
6. **Terminal**: the `readfp` init crash (fatal on `adeb4552`) is fixed by 0002 in the candidate;
   K14(a) verification pending (launch / take a command / survive close / Journal resume).
7. **Read PDFs**: broken on every image before `c1ddc867` (shared-mime-info missing — GIO sniffed
   everything as octet-stream); fixed in the candidate. Note the image ships only the compiled
   `mime.cache` (Gio reads it fine; the full DB files are not installed — N17 finding, architect's
   call if ever needed). K15 Read re-test pending on the candidate card.
8. **No serial fallback on the bench right now**: the XO-1 serial cable has been physically dead
   (zero RX) since 2026-12-15 20:24 UTC while the adapter + broker stayed healthy — cable/connector
   fault (K14). Until it is reseated/replaced, a bad card write has no console rescue path — another
   reason §2 step 4 matters.
9. **Chat across two XOs** needs a second XO on the bench (O6, optional). Single-XO chat stack is
   in the image (gabble + espeak-ng; Wi-Fi join proven, K4).
10. **Touchpad**: tap-to-click via the hgpk kernel path (K5); `GlideSensor` mode recorded per A-71
    (no feel judgment made — that is the owner's).
11. **XO-4 is out of scope for v0.1** (O4, owner 2026-12-16); XO-4 rows are P2 / v0.2.

## 6. After the card is written

Say so (or just boot it) — the bench probes detect a new card (bootid change) and the agent runs
the scripted session (§3). The session can be rehearsed first on the virtual XO-1 on smarty
(D24 `tools/vxo.sh`, A-88 — build pending; VM results are always labelled "VM"; v0.1 is still
decided on the card). Then R1 (architect) makes the release-candidate decision off the session
evidence; any announcement is the owner's + architect's, not this document's.

Audit context: `docs/SDCARD-BY-HAND.md` is the blank-card/by-hand procedure (four partitions
including an empty XO-4 root, old kernel hashes) — it is **not** the release write path; this
document supersedes it for v0.1. Full audit: `reports/d20-v01-release-mechanics-2026-12-16.md`.