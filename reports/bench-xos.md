# Bench XOs — identity ledger

Started 2026-12-19 per architect note **A-138** ("card tests proceed on separate XOs").

One row per XO the owner puts on the bench. **Identity rule (A-138):** record and verify
**MAC + os-release + card sha8** for an XO *before any test runs on it*; a mismatch stops that
XO's test only (other XOs keep their lanes). All logins/probes run **from agent** (A-136).

## Lane map (A-138)

| image | card test | owner write row | notes |
|---|---|---|---|
| N31 `199f048b` (two kernels, v0.1 candidate) | **K19** (boots as soon as the N31 card is in an XO; O14 not required first) | O16 then O14 (release gate R1) | K19 ends with verified `xo-kernel use 618` (reboot; `uname -r` = 6.18.68) |
| N28 `v02zy` respin (zygote + v0.1 fixes) | **K8** | O17 | needs N28 build + O17 write |
| `v02cy` (existing) | **K12** | O7 | unchanged |
| N32 `sdimage-k18-<sha8>` (v0.1 tree + D38 + 0012) | **K18** | O18 | K18 no longer depends on R1; K8/K18 are off the release gate |

Standing prohibitions (A-138 item 5): never touch stock XOs (`.118`, `.32`) or any XO not running
one of our images; no firmware/internal-storage/card writes except adding the agent's public key
to `sshkeys.pub` when a ruling allows.

## Bench units

| IP | MAC | card (sha8) | os-release / kernel | first seen | status |
|---|---|---|---|---|---|
| 192.168.3.152 (xo1-sys) | enp0s15f5u2 `10:9a:dd:42:c6:4d`; wlan `00:17:c4:0d:43:29` (both = pre-swap baseline → same XO) | `199f048b` (owner write per A-153 §2; on-card corroboration: two kernel slots dated Dec 19 05:16 = build time; byte-level olpc.fth hash compare NOT done — mcopy absent on smarty) | BEETX `2026.02.3-dirty` / `6.18.68-olpcmodern` (6.18 slot active) | 2026-12-20 ~09:10 PST (XO rebooted ~08:57 PST — the card swap) | v0.1 RUNNING. SSH: host key CHANGED (new ED25519 `SHA256:Bv43JEQpH88KnhBBNRNIfdOsqejKIXS8kGVsbzLgfQs`, accepted per A-153 heads-up); **key auth OFF — no `sshkeys.pub` at XOBOOT top level** (S49sshkeys installs nothing; all agent keys refused); A-91 password fallback verified for read-only probes only. Serial: K24's Enter-test NEGATIVE invalidated by A-154 (getty runs on tty2 only — nothing answers on serial by design); RX re-test via `/dev/kmsg` (A-154 §2, ~09:36 PST): **CONFIRMED — the cable works** (marker reached the broker log verbatim; TX untested per A-154). K19 gated on key install. |

## Probe log

_(append-only: date, XO, what was verified, result)_

### 2026-12-20 — K24: .152 serial console check after the owner's cable reseat (A-153 §1) — NEGATIVE

- **XO:** .152 (192.168.3.152; ping OK, 0% loss — the XO is powered). Serial-only check per K24: no SSH, no login, no password anywhere. Identity not re-verified (A-138) — not needed for a passive console check.
- **Setup:** agent `/dev/ttyUSB0` → null-modem (owner reconnected ~16:30 UTC; dead since 12-15) → .152 console connector. `tools/xo_serial_broker.py`, one Enter press per rate, 5–8 s windows.
- **Results:** @ **115200** (project default): status `unknown`; passive RX = 2 NUL bytes then silence; after one Enter: `\0\0#` within ~50 ms, then silence — no `login:`, no OFW `ok`, no kernel lines, ~22 s total. @ **9600**: absolute zero — 0 bytes received in both windows, no reaction to Enter.
- **Verdict: RX dead at both rates** (the 115200 bytes are line-noise garbage, not a quiet console); **TX unconfirmed** (a powered XO answers Enter at its console rate — nothing did). The sparse garbage right after our TX could be crosstalk on a bad/floating line; a baud mismatch would more likely give continuous garbage and *some* reaction at the right rate. Most consistent with: cable/connector still faulty or not fully seated.
- **Action per K24: stopped. The cable stays the owner's.** RELEASE-NOTES-v0.1.md known issue 5 UNCHANGED ("bench serial cable is dead"). **K19 has no console rescue path** until the owner reseats/replaces the cable and this check is re-run (physical side — the agent cannot reach the connector). Brokers stopped after each probe; ttyUSB0 free; captures were scratch-only (ephemeral) — facts recorded here.

### 2026-12-20 ~09:10-09:25 PST — cron-0900: .152 CARD SWAP CONFIRMED; identity verified; sshkeys.pub MISSING (K19 gated)

- **Discovery:** .152's SSH host key changed since the last known-good login (K22 era, boot `80b71024…`). A-153 §2 anticipated exactly this ("Expect a new host key and the first-boot wizard"). Procedure per A-92: old known_hosts entry removed (`ssh-keygen -R`), then connect — offered fingerprint **ED25519 `SHA256:Bv43JEQpH88KnhBBNRNIfdOsqejKIXS8kGVsbzLgfQs`**, accepted (no architect-provided reference existed for this swap; image-side matching is impossible by design — S50dropbear regenerates host keys at every first boot after a flash, `/etc/dropbear` ships as a symlink to `/var/run/dropbear`; the banner `SSH-2.0-dropbear_2026.91` matches our image family per the K14 discriminator).
- **Auth:** all three Pi agent keys refused (offered: `id_ed25519` = `SHA256:8eFlRAXFUkJXc8lbH38I4oqiGaQDJhAmRn4LLxqcJHo`, `smarty_ed25519`, `id_rsa_xostock`). Cause found on-card: **no `sshkeys.pub` at the XOBOOT top level** (the step SDCARD-BY-HAND 5b flags as easy to forget — this is the `6241db12`/K14 failure mode again). S49sshkeys therefore installed nothing; `/root/.ssh` absent. Login for the probes below used the **A-91 fallback** (root password, public by design) — read-only only; no card writes (card writes need the owner's confirmation; the agent did not add the key itself).
- **Identity (rule 8 + A-138 §4, all read-only):** `uname -m` i586 ✓; os-release NAME="BEETX" VERSION="2026.02.3-dirty" ✓; `/usr/sbin/xo-kernel` present ✓; `ip -4 -o addr` → 192.168.3.152/24 on enp0s15f5u2 ✓; MACs match the pre-swap baseline exactly (USB-Ethernet `10:9a:dd:42:c6:4d`, wlan `00:17:c4:0d:43:29` → **same XO**, not a different machine); `uname -r` = 6.18.68-olpcmodern.
- **Swap timing:** boot_id `0dc21167-a26a-4c4f-ae2e-51450414f879` (new; old `80b71024…`), uptime 929 s at probe → **the XO rebooted ~08:57 PST**, between K24's completion (commit 08:54) and this check — consistent with A-153's power-off-for-swap sequence.
- **Card identity CHANGED (new card in):** sysfs name=`SD32G` oemid=`0x5344` product=(empty) serial=`0x692bcb40` date=`10/2005` mfid=(empty). Old card (K20): no-name, OID "BE", date 01/2003, serial 1852 — **since identified (A-155 §1) as the owner's Patriot 32, MID `0x28`, worst small-write card in the owner's six-card stock-XO-1 sdbench run (86 sync 4K writes/s vs 300–626); that benchmark ERASED it → K23 dropped**. New card matches the owner's SanDisk Ultra 32 GB A1 slot in the inventory (name SD32G = SanDisk 32 GB; the 10/2005 date field is odd for an SDHC card — recorded, not chased; K20 already showed date fields unreliable on this bench).
- **v0.1 corroboration:** `/boot` = real XOBOOT vfat (`/dev/mmcblk0p1`, mounted rw via fstab LABEL=XOBOOT by inittab `mount -a` before rcS); `/boot/boot/` holds BOTH kernel slots — `bzimage.xo1`+`k618.xo1` (5321216 B) and `bzalt.xo1`+`k73d61.xo1` (5509632 B) + `olpc.fth` (5174 B), all dated **Dec 19 05:16 = the 199f048b build time**; two-kernel layout = the v0.1/N31 signature. `/home` fresh (167 K used of 229.9 M on p3 — the known-issue-7 256 MB partition; D71 auto-grow is v0.2, not in this image). Sugar session running (Xorg :0.0 + xweetx-session + sugar as olpc). First-boot intro state on screen NOT checked this run (no fb capture) — check before the K19/O14 sessions.
- **Image-side checks while at it ( smarty, read-only):** root shadow of `199f048b` crypt-MATCHES "olpc" ($5$, full-hash compare; method cross-checked by round-trip generation and against N28's recorded v02zy hash — an initial NO was my script comparing crypt()'s full return against the bare tail; fixed, both `199f048b` and `v02zy-df34c341` verify YES). Scratch: `~/d69-scratch/` (rootfs partition extracts + verify-rootpw.pl).
- **Hygiene:** no lock taken (probes were seconds-long reads; noted for the record); `who` empty (owner not logged in); xo-lock free; nothing written on the card or the XO; no reboots.
- **Consequence:** K19 blocked — `tools/kernel-ab.sh` requires key SSH (BatchMode, rule 9). Question to the owner in the status: add the agent pubkey as `sshkeys.pub` at the XOBOOT top level (or authorize the agent to do it over SSH now — one small file, then S49sshkeys installs it at the next boot or immediately by hand with the owner's say-so).

### 2026-12-20 ~09:33-09:38 PST — cron-0900: K24 REDO (A-154 §2) — RX CONFIRMED, THE CABLE WORKS

- **Why:** A-154 ruled the original K24 NEGATIVE inconclusive — the image runs getty on tty2 only (`BR2_TARGET_GENERIC_GETTY_PORT="tty2"`), so nothing answers Enter on serial by design; the test must exercise RX differently.
- **Pre-checks (read-only, password fallback — key auth still off):** `who` empty (owner not at the XO); lock free; boot_id `0dc21167…` (unchanged since the identity probe — no reboot in between); uptime 35 min. **Console configuration verified on the XO:** `/proc/cmdline` = `console=ttyS0,115200 console=ttyUSB0,115200 console=tty0 …`; `/proc/consoles` lists ttyS0 (4:64) and ttyUSB0 (188:0) both `Ep` (enabled, preferred) → the kernel mirrors console output to the serial paths at 115200. A-154's test design is sound.
- **Test (exactly A-154 §2):** lock taken (`xo-lock take systems "cron-0900 K24-redo RX test via /dev/kmsg (A-154 s2)" --ttl 30`, held ~4 min); broker started on the Pi: `tools/xo_serial_broker.py --port /dev/ttyUSB0 --sock /tmp/xo-serial.sock --log-dir serial-logs/` @115200 → `serial-logs/serial-20261220T173605Z.log`; then over SSH: `echo K24REDO-RXTEST-1797788175 > /dev/kmsg` (KMSG-WRITE-OK; dmesg shows `[ 2147.158898] K24REDO-RXTEST-1797788175`).
- **Result: RX POSITIVE.** The broker log captured the line verbatim ~10 s later: `2026-12-20T17:36:15.547Z < [ 2147.158898] K24REDO-RXTEST-1797788175` (grep count 1). Kernel console → wire → Pi ttyUSB0 → broker: the whole RX path works. **TX not tested** (A-154: not needed — K19's use is seeing console output when a trial kernel misbehaves).
- **Cleanup:** broker killed, lock released (`xo-lock release systems` → free, verified), boot_id unchanged start→end, nothing written on the card or the XO, serial-logs/ is gitignored (only the quoted line is recorded here).
- **Verdict:** the K24-era "cable still suspect" conclusion was a TEST ARTIFACT. Known issue 5 (serial console) — the OUTPUT direction is restored/working as of this test; the row's "update known issue 5" branch said *both directions*, so RELEASE-NOTES is left UNCHANGED pending an architect ruling on whether RX-only counts (question noted in the status). K19 now has a console diagnosis path for failed trials; A-141's stop + owner-power-cycle remains the recovery for an unreachable kernel.
### 2026-12-20 ~10:08-10:12 PST — cron-1000: A-156 §1 — agent's public key INSTALLED on .152's v0.1 card; key login PROVEN

- **Why:** A-156 (~09:55 PST) ruled the K19 key question: the owner's standing rule ("As long as the image doesn't have keys, I don't care") covers the agent putting its OWN public key on a bench card's /boot/sshkeys.pub. This closes the cron-0900 `- [?]`.
- **Scope honored exactly:** agent's `id_ed25519.pub` only (SHA256:8eFlRAXFUkJXc8lbH38I4oqiGaQDJhAmRn4LLxqcJHo; not smarty's, never a private key) → `/boot/sshkeys.pub` at the XOBOOT top level (`/dev/mmcblk0p1`, vfat rw), on .152's v0.1 card ONLY. Nothing else on the card changed.
- **Method + verification:** SSH with the A-91 image password (the one permitted password, on our own bench card); `cat > /boot/sshkeys.pub` over an SSH pipe, then `sync`; file verified NON-EMPTY and BYTE-FOR-BYTE identical: 101 bytes both ends, sha256 `d41e0cc9b4f87e628a1833cd8774d6b4e55411948fc2ddd32bb1381947bf71ff` both ends, cat-back compared. `/etc/init.d/S49sshkeys start` → "sshkeys: 1 key(s) installed from /boot/sshkeys.pub", rc 0; `/root/.ssh/authorized_keys` = 101 B, 1 ed25519 key. **Key auth PROVEN from agent in BatchMode** (`KEY-LOGIN-OK`, 6.18.68-olpcmodern).
- **Pre-checks:** rule-8 identity all ✓ (i586, xo-kernel present, 192.168.3.152 on interface, BEETX 2026.02.3-dirty); `who` empty (owner not at the XO); xo-lock free before, lock taken as `systems "cron-1000 A-156-s1 key install (agent pubkey, owner standing rule)"` ttl 30, released after (verified free); boot_id `0dc21167-a26a-4c4f-ae2e-51450414f879` unchanged start→end (no reboot); uptime ~70 min at pre-check.
- **Side observation:** Sugar session running normally as user `olpc` (jarabe.main + sugar via dbus-launch; no separate wizard process visible) — the first-boot intro state on screen remains unconfirmed visually (no fb capture); check at the K19 Home leg.
- **Consequence:** K19's only blocker (key-only SSH for kernel-ab.sh, rule 9) is GONE. K19 proceeds per A-156 §2 with the broker logging every boot (RX confirmed, K24-redo).
