# N37 respin — the multicast gap, the k74 rebuild, the image re-run, and the N39 first-boot proof (2026-12-22)

Run: cron-1830 (Hermes). Tree: `66d3da3a` (N37 branch tip; includes `a21c4c9` multicast merge,
`bb979d3` n39-home-grow, `5f9b2a4` n50-power). Owner hand-tests the same-day candidate for the
XO-Mas announcement on **2026-12-25**.

## 0. Headline — the v0.1 candidate identity CHANGED

The shipped N37 image (`sdimage-v02chat-66d3da3a`, img sha `ea2b8b57…`) had a **spec violation**:
its 7.x slot kernel predates the `CONFIG_IP_MULTICAST=y` flip, so the card would have booted the
7.4 kernel WITHOUT multicast — violating A-201 ("IP multicast goes into v0.1 via N37, BOTH
KERNELS") and breaking Salut shared rooms on the 7.x boot. The 6.18 slot was correct.

The 7.4 tarball was rebuilt from pristine source with the flip, the image step re-run (N38b
recovery path — the FRESH build tree was never touched), and everything re-verified. **The new
candidate is `sdimage-v02chat-34a8f259`:**

| artifact | old (superseded) | NEW (candidate) |
|---|---|---|
| preserved dir | `sdimage-v02chat-66d3da3a-pre-mcast-ea2b8b57` | **`sdimage-v02chat-34a8f259`** |
| img sha256 | `ea2b8b57e68a3e81c13552240a7be6a2b8e3d69ec7179d3dafb4b6eed7143410` | **`34a8f259cbe40d5399cde19cb798c1d8ad34a76a7e9bdaae755d429a3d5756a6`** |
| `bzalt` == `k74` | `632c5266e7a2582d3d1ca1cdc339af9d83fa992b917dffeb742e1c58e62c8751` (no multicast) | **`37e6244b69f9f2ec06396967cb104570ce7f4e4a645606efe41fd1bd49e55093`** |
| `bzimage` == `k618` | `9673e7ca0aa3df4693462e80c664d1fbca36680aab030dd894fc2d0a5c247720` | **unchanged** `9673e7ca…` |
| `kernel-xo1-74.tar` | `c1ce437d9f3638b576e388c5a3dbe50ea0047b06ae685a8acbb8416485c5a2f9` (built 12-21 04:30, N33) | **`e9b995ac08fef719aa91738f2398941e9ac0f0c143646e5eba91d394f9107212`** |
| k74.xo1 size | 5,558,784 B | 5,566,976 B (**+8,192 = exactly N47's measured multicast price ≤8 KB**) |
| rootfs CONTENT | — | **identical** (rdump diff path sets identical between the two image steps; only ext4 metadata from re-injection differs) |

Everything else about the candidate is byte-for-byte the verified N37 build: same FRESH tree,
same 12 postchecks' subjects, same LICENSES.txt/olpc.fth/N31 injection, N10 gate ALL PASS.

## 1. The discovery (why the 7.x slot was wrong)

- The multicast flip `e868c3d` (branch `n47-multicast`; merged via `a21c4c9` 2026-12-22) adds
  `CONFIG_IP_MULTICAST=y` to `board/xo1/linux-6.18.config` (line 760) AND
  `board/xo1/linux.fragment` (line 70). Rationale (N47 report): Salut shared rooms ride
  reliable-multicast clique groups (224.0.0.0/4 + 239.255.71.x); without the bool the XO sends
  no IGMP reports and a snooping Wi-Fi AP drops room traffic.
- The N37 FRESH build (launched 12-22 01:37 UTC-era, from the flipped tree) compiled the 6.18
  kernel WITH the flip: built `.config:767 CONFIG_IP_MULTICAST=y` ✓.
- But the 7.4 slot does NOT compile at image time — `mk-v02-sdimage.sh` takes the banked
  `kernel-xo1-74.tar` (tag-derived, `alt-kernel.tag`=74). That tarball was N33's, built
  **2026-12-21 04:30** from the then-current tree, sha `c1ce437d…` — one day BEFORE the flip
  existed. Its `.config:798` reads `# CONFIG_IP_MULTICAST is not set` ✗.
- Why nothing caught it: `build-alt-kernel.sh`'s fragment guard checks the *source tree's*
  fragment file (which had the flip), and the image postchecks verify tag/sha consistency
  (tarball ↔ conf ↔ injected tree) — all of which passed. The gap was between the guard's
  world (tree) and the artifact's world (tarball built earlier from a different tree state).

## 2. The rebuild (smarty, 2026-12-23 02:49–02:55 UTC)

Launcher: `~/launch-k74-rebuild.sh` (staged copy of
`~/.hermes/cache/scratch/launch-k74-rebuild.sh`). Log:
`~/Build/Apps/build-logs/k74-rebuild-mcast-20261223T024957Z.log` (+ the `.SUPPLEMENT` file
appended to it — see §2.4).

Inputs and guards, all verified before the build:

1. **Pristine source.** N33's extracted tree (`~/n33/linux-7.4`) could NOT be reused: its four
   patches are interdependent (0002 mutates 0001's context), so the script's reverse-check sees
   0001 as "fits neither way" on an already-patched tree and rule-7 correctly stops. Instead:
   fresh extraction from `~/d72/tarballs/linux-7.4.tar.xz`, whose sha256
   `59e4a4492710120c2bbbb4308a230137d40e5c3addfda656ef443153f02c5db6` matches N33's
   kernel.org-verified record EXACTLY (size 164,871,804 B too). Extracted to
   `~/n33/linux-7.4-rebuild-20261223T024957Z`; a pristine-proof guard confirmed 0/4 patches
   reverse-apply before building.
2. **Recipe**: `scripts/build-alt-kernel.sh xo1 <src> 74 $BR` from the N37 worktree
   (`~/Build/Apps/xweetx-n37` @ `66d3da3a`, so `linux.fragment` carries the flip), with
   `ALT_KERNEL_HOST_DIR=$BR/output/xo1-v02chat/host` (N33's override). All four patches applied
   `-F0` (zero fuzz): pegasus, HGPK-carry, hgpk_init-call, gpio-cs5535.
3. **Config gates**: `CONFIG_IP_MULTICAST=y` + `CONFIG_INET=y` in the built `.config`;
   `# CONFIG_64BIT is not set` + `CONFIG_X86_32=y` (the D62/N43 flip concern does not apply —
   allnoconfig pins 64BIT=n explicitly).
4. **The one POSTCHECK FAIL in the log is a false negative** (documented in `.SUPPLEMENT`): the
   launcher grepped `file` output for `ELF 32-bit.*i386`, but `file` calls a bzImage "Linux
   kernel x86 boot executable" (the ELF is the embedded vmlinux/.ko). Re-gated properly:
   `readelf -h vmlinux` → **ELF32 / EXEC / Intel 80386**; `file` on `ctr.ko` and
   `olpc_dcon.ko` → **ELF 32-bit LSB relocatable, Intel i386**.
5. **Artifact identity vs the old tarball**: 13 modules + `olpc_dcon`; module NAME SET
   identical (`KO-NAME-SET-DIFF-LINES=0` — the bool is built-in, not modular); k74 +8,192 B
   (matches N47's measured ≤8 KB price); `.xo-tag` = 74 at `lib/modules/7.4.0-olpcmodern-k74/`.
6. **The `.config` delta is exactly the flip**: old vs new `build-xo1-74/.config` differ in 8
   diff lines — substantively one line, `# CONFIG_IP_MULTICAST is not set` →
   `CONFIG_IP_MULTICAST=y`; the other two additions are `# CONFIG_IP_MROUTE is not set` and
   `# CONFIG_AMT is not set` (neighboring symbols olddefconfig now spells out explicitly).
   Nothing else moved.

Old artifacts preserved under versioned names (never deleted): `kernel-xo1-74.tar.pre-mcast-c1ce437d…`,
`kernel-xo1-74.tar.sha256.pre-mcast-c1ce437d…`, `build-xo1-74-pre-mcast-*`, `stage-xo1-74-pre-mcast-*`.

## 3. The image-step re-run (N38b recovery path)

Launcher: `~/launch-n37-image-rerun.sh`. Log:
`~/Build/Apps/build-logs/n37-image-rerun-mcast-20261223T025523Z.log`. The FRESH build tree
(`output/xo1-v02chat`) was intact and untouched; only `mk-v02-sdimage.sh` re-ran (it wipes its
own work dir, derives the tarball from `alt-kernel.tag`, verifies the tar's sha256 sidecar, and
re-does the debugfs injections).

- Guards: worktree HEAD == `66d3da3a…` ✓; build tree `.config.built` + LICENSES.txt present ✓;
  tarball sha == the rebuild record `e9b995ac…` ✓; no concurrent build ✓.
- Old preserved dir moved aside (never deleted): `sdimage-v02chat-66d3da3a` →
  `sdimage-v02chat-66d3da3a-pre-mcast-ea2b8b57`.
- `IMAGE_EXIT=0`; N10 check-no-keys gate: **ALL PASS**; all **16 postchecks PASS** (the
  launcher's 12 + 4 re-run-specific: `bzalt`==`k74` sha match; `bzalt` differs from the pre-mcast
  `632c5266…`; the 7.4.0-k74 module tree is in the rootfs; the injected k74 equals the tarball's).
- Preserved: **`sdimage-v02chat-34a8f259`** (named by the NEW image sha8, A-142 §2 convention),
  `SHA256SUMS` verify OK inside. img 2,017,460,224 B (geometry unchanged: 3,940,352 sectors).

## 4. Rootfs diff vs the 199f048b baseline — fully bucketed, zero unexplained

Method (N38 template): `debugfs rdump` both rootfs ext4 + `diff -rq`. Reference =
`sdimage-v02chat-199f048b/input/xo1-rootfs.ext4` (N31, 2026-12-19; note `199f048b` is that
IMAGE's sha prefix, not a git sha). Candidate side = the SHIPPED `34a8f259` rootfs
(`~/n37-rootfs-diff/differ2.txt`; scripts `~/n37-rootfs-diff2.sh`, `~/n37-bucket3.sh`).
The intermediate 66d3da3a-era run gave the SAME relative path sets (`rel-differ.txt` IDENTICAL)
— the image re-run changed no rootfs content, only ext4 metadata from re-injection.

**2550 `Files … differ`** — every one bucketed:

| bucket | count | cause |
|---|---|---|
| `.pyc` header-only | 2212 | header embeds source mtime/size; tails (from byte 17) byte-identical (N38 method, re-run here) |
| `.pyc` REAL bodies | 8 | `jarabe/journal/misc.pyc` ×4 (sugar3 source landed between the ref build and now — N38-recorded) + `jarabe/model/session.pyc` ×4 (**D51 `0622602`**, 12-18 19:00, "Switch to Desktop" cpsection — landed after the ref tree's cutoff; same category as N38's four) |
| BusyBox area | 276 | `bin/busybox` grew (A-175 tar fragment era) → every applet hardlink differs; includes the two diff-quoted `[` / `[[` paths |
| activity packaging metadata | 40 | `.files-list-*` / `.files-list.*` / `.applied_patches_list`: inodes, mtimes, build-path, module-tree rename |
| rebuilt `.so` | 10 | `libcrypto` / `libpython3.14` / `libabiword` ×2 arch — embedded build-date strings only |
| `etc/shadow` | 1 | root hash re-salted each build (same `olpc` password, N28-verified) |
| INTENDED config changes | 3 | `etc/xo-kernel.conf` (`FIRST_CLASS="618 74"`), `etc/default/xweetx-session` (D76 X_WAIT/X_POLL), `etc/init.d/S49sshkeys` (A-136 comment rewrite) |
| **total** | **2550** | **zero unexplained** |

**5 Only-in-REF**: `etc/init.d/S11syslog` (removed by the D86 guard — upstream `S01syslogd`
present on both sides, so keeping it would double-spawn syslogd) + the 4 old module trees
(`6.18.68-olpcmodern`, `7.3.9-olpcmodern-k73d61` × lib/lib32).

**76 Only-in-NEW**: `S01growhome` (N39) · `usr/libexec/xo-power` + `org.beetx.XoPower.service`
+ `beetx-xo-power.conf` (N50) · util-linux runtime libs `libfdisk.so*` + `liblastlog2.so*`
(×2 arch = 12) · 38 new `usr/bin` + 18 new `sbin` tools (the grow dependency set:
`sfdisk partx blockdev resizepart lastlog2 findmnt lsblk …` plus busybox-new applets) ·
the 4 new module trees (`6.18.70-olpcmodern`, `7.4.0-olpcmodern-k74` × lib/lib32).

Tool noise, not content: 12 `diff:` error lines for dangling symlinks in the rdumps
(`dev/fd`, `etc/mtab`, `var/lock`, …) — identical symlink sets on both sides.

## 5. N39 VM first-boot proof on the NEW image (A-206 §2 / A-213 §4 gate)

Shape: the accepted N39-rehearsal configuration — ONE virtio disk carrying the whole SD image
at offset 0 inside a 4 GiB sparse throwaway (`~/n37-vm-grow/disk4g.img`, first 3,940,352 sectors
`cmp`-verified byte-identical to the preserved image), variant kernel `var-618-vm.xo1` (virtio;
the shipped kernels carry no VIRTIO — see §7), port 2264, combined operator pubkeys injected
into the FAT partition. Launcher: `~/launch-n37-vm-proof.sh` (sed-adapted from the proven
`~/launch-n39-vm.sh`, all guards kept). The preserved image was never touched.

| criterion | result | evidence |
|---|---|---|
| first boot grows /home to fill the card | **PASS** — MBR entry 3 (`vda3`) grown 524288 → 4972544 sectors (card end, 8388608 total); ext4 grown ONLINE in the same boot in **2 s**, /home never unmounted; `df /home` 256 MiB → 2.2G; `blockdev --getsize64 /dev/vda3` = 2545942528 B | console + in-guest `growhome.log` capture (§5.1) |
| the marker stops a second attempt | **PASS** — reboot → `already grown (marker /home/.growhome-done present), nothing to do`; console holds **exactly 4 S01growhome lines across both boots** (3 grow + 1 already-grown): no second ioctl ever ran; both markers intact with boot-1 timestamps (03:03) | `console.log`, §5.2 |
| Sugar reaches Home | **PASS** — factory first-boot wizard seen (expected; vision-confirmed, `sugar-home.png`), then the standard intro-fix (`~/n38-intro-fix.sh` verbatim, sha prefix `fa3a2fe0…`, per N33 §4) → radial Home vision-confirmed (`post-fix-session.png`); after reboot, `python3 -m jarabe.main` up and radial Home rendered again (`home-boot2.png`) | §5.3 |
| df before/after | before: 256 MiB partition (genimage fingerprint 524288 sectors); after: df 2.2G (2.1G avail), partition 4972544 sectors = 2545942528 B, fs 2486272 × 1 KiB blocks | §5.1 |

Notes:
- The sfdisk "Re-reading the partition table failed.: Resource busy" line in `growhome.log` is
  the DOCUMENTED design path (BLKRRPART -EBUSY while rootfs is mounted; `partx`'s
  BLKPG_RESIZE_PARTITION is the working resize — A-150/A-151, workshop/reports/d71-growhome-*).
- A-182's finding re-confirmed: `growhome.log` lives under `/var/log` → tmpfs and does NOT
  survive reboots; the serial console capture (`-serial file:`) is the durable record. Markers
  are unaffected (rootfs + /home).
- Evidence bundle: `workshop/reports/n37-evidence-2026-12-22/` — `console.log` (the 4 grow lines),
  `launcher.log`, `qemu-out.log`, `sugar-home.png` (wizard), `post-fix-session.png` (radial
  Home), `home-boot2.png` (radial Home, boot 2). VM powered down cleanly after capture
  (guest halted per its "Power off not available" path; QEMU exited).

### 5.1 Boot-1 grow capture (verbatim, trimmed)

```
Disk /dev/vda: 4 GiB, 4294967296 bytes, 8388608 sectors ... Disk identifier: 0x4f4c5043
Old situation: /dev/vda3  3416064 3940351  524288  256M
New situation: /dev/vda3  3416064 8388607 4972544  2.4G   (p1/p2 + disk id round-trip untouched)
2026-12-23 03:03:41 S01growhome: table written: MBR entry 3 (vda3) grown from 524288 to 4972544 sectors (card end, 8388608 total); p1/p2 untouched, disk signature preserved
2026-12-23 03:03:41 S01growhome: growing /dev/vda3 online: partition 4972544 -> 4972544 sectors, filesystem to 2486272 blocks of 1024 bytes (/home stays mounted; EXT4_IOC_RESIZE_FS via python3)
2026-12-23 03:03:43 S01growhome: grown in one boot: /home now fills 2545942528 bytes; online resize took 2 s; marker /home/.growhome-done written
```

### 5.2 Boot-2 (the marker)

```
S01growhome: already grown (marker /home/.growhome-done present), nothing to do
df:  /dev/vda3  2.2G  197.0K  2.1G  0% /home     blockdev --getsize64 /dev/vda3 = 2545942528
-rw-r--r-- 1 root root 285 Dec 23 03:03 /home/.growhome-done
-rw-r--r-- 1 root root  61 Dec 23 03:03 /var/lib/growhome/started
ps: 230 olpc  python3 -m jarabe.main
```

### 5.3 Vision confirmations

- `sugar-home.png`: factory first-boot wizard page ("Click to change color" + Back/Next) — the
  expected new-card state, same class as N38's `n38-74-firstboot-wizard.png`.
- `post-fix-session.png` + `home-boot2.png`: Sugar Home/Frame — top chrome (search field,
  neighborhood button, menu), central XO emblem ringed by the seven-activity radial ring
  (Write, Turtle, Draw, Browse-grid, Maze, Chat, Calculate-grid). No wizard, no errors.

## 6. What did NOT change (and why that matters)

- **k618 slot untouched**: `bzimage`==`k618`==`9673e7ca…` before and after — the 6.18.70
  kernel already carried the flip (FRESH build from the flipped tree).
- **Rootfs content untouched**: identical rdump path sets across both image steps; the only
  boot-side deltas are `bzalt`/`k74` (and the img sha that follows from them).
- **Module set untouched**: 13 modules + olpc_dcon, name-identical — multicast is built-in.
So the re-run's blast radius is exactly the A-201 mandate: the 7.x slot kernel bytes.

## 7. Remaining items / next run

1. **Shipped-kernel VM boot leg (best effort, not the A-206 gate).** This run's proof used the
   virtio variant kernel (the accepted rehearsal shape) because the shipped kernels carry no
   VIRTIO. N38 §4.1 already boot-proved the 6.18.70 lineage and the 7.4 lineage from rehearsal
   bytes, and K28 hardware-proved the 7.4 line on the real machine; the rebuilt k74 differs
   from N33's proven kernel by exactly one built-in bool (§2.6). A usb-route boot of the
   shipped `k618`/`bzalt` from `34a8f259` bytes would close the last coverage gap — the next
   cron run can do it with `tools/vxo.sh` (VXO_IF=usb + VXO_ROOT=/dev/sda rootdelay=10; grow
   re-running under sda naming is a bonus hardware-naming data point).
2. **Owner coordination**: the candidate SHA changed (`ea2b8b57…` → `34a8f259…`). Whoever
   writes the card for the 12-25 hand-test must use `sdimage-v02chat-34a8f259`. The old
   dir remains under its `-pre-mcast` name for the record; nothing was deleted.
3. A-213 housekeeping still open (not this run's scope): HANDTEST 8a unsaved-Write line;
   N37 row's stale "K28 OUTSTANDING" correction; xo-power COPYING after 12-25.

## 8. Process notes (for the skills/report trail)

- Two launcher self-inflicted wounds caught before damage: a pgrep duplicate-guard whose
  pattern (`build[.]sh`) matched the launcher's OWN name (`launch-k74-rebuild.sh`) — the
  bracket trick does not protect against your own filename; and an `-x` guard on
  `sanitize-ldpath.sh` (the build script only *sources* it; mode 664 is fine → `-r`).
- The first launch attempt chained `cmd && … & echo` over ssh and starved `cat` of stdin
  (0-byte staged file) — stage and launch must be separate ssh calls.
- `mk-v02-sdimage.sh` names its preserved dir via the launcher's choice: N37's launcher used
  the TREE sha (`66d3da3a`), this re-run uses the IMAGE sha8 (`34a8f259`, A-142 §2
  convention). Both names are documented above so the record stays unambiguous.
