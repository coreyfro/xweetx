# N74 — why did the libraries go bad in the n70-after machine?

**Run:** CRON-2100, 2026-12-25 (Fri) ~20:30–22:00 PST, under architect note **A-285** (acked in `HERMES-STATUS.md`).
**Scope tonight:** N74 steps **1, 2, 3, 5** done and saved; step 4 estimated at block level only; steps 6, 7 remain. The n70-after VM was **not stopped, restarted or repaired** at any point (A-285 §3) — every guest/image interaction was read-only (`debugfs` without `-w`, `cat`/`dd` read-out, `sh -s` recon, `dlopen` probe). It is still running (pid 779552, `:2275`) as the crime scene.

---

## Verdict (up front)

**The published v0.1.1 image is NOT bad.** The "bad libraries" are a **memory-only page-cache corruption inside the test VM**: three library files each have **exactly one 32-bit word replaced with `0x80000000`, at a page-aligned offset (in-page offset 0)**. The VM's on-disk copies of all three are **byte-identical to the clean `63279563` build image**, and the filesystem is structurally sound (`e2fsck -fn` clean). So the damage is in the guest's RAM (page cache), not on its disk and not in the artifact.

This **confirms A-285 §4** (the architect's correction): "persists after drop_caches" did **not** prove on-disk — the corrupted page is mapped read-only into four running `dbus-daemon` processes, so the kernel pins it and `drop_caches` (run at guest uptime 6315 s) could not evict it. **The CRON-1900b "corrupted ON DISK" claim is retracted.**

**Cause: not the file system (ruled out), not the image (ruled out).** Whether it is the **test machine** (qemu / host RAM) or **our guest kernel** is **not yet determined** — but the fingerprint is a *page-granular software writer*, not random bit-flips (see §Fingerprint). Steps 6 (n70-before), 7 (fresh-copy recurrence) and K48(a) (.152 real card) are what decide it. **v0.1.1 publishing stays on hold until we know**, per A-285 §3 — but the fear that drove N74 ("the image itself is defective") is answered: it is not.

---

## A. What was done (steps, commands, evidence)

All raw evidence lives on smarty under `~/n74-evidence-20261225/`; the durable text logs + the corrupted binaries are committed to `workshop/reports/n74-evidence-20261225/` in this repo.

- **Step 1 — copy out the bad files + dmesg (read-only).** Guest recon script (`n74-guest-recon.sh`) run via `ssh -p 2275 root@127.0.0.1 sh -s` → `guest-recon.txt` (25.5 KB): inodes/sizes match the clean image; guest clock is **UTC** (so its "20:09" mtimes = 12:09 PST = build time — the libs were *not* touched tonight); root is `rw` ext4; `dbus-daemon` pids + their `libdbus` maps; full `dmesg`. The three suspect libs were tarred out → `guest-bad-files.tar.gz` (sha `ad07f24c…`).
- **Step 2 — the decisive on-disk-vs-memory test (A-285 §4).** Three-way `sha256` + `cmp -l` (`n74-step2.sh`): guest page-cache view vs VM `rootfs.img` (via `debugfs -c`, read-only) vs the clean `63279563` image. Result: **libdbus-1 guest ≠ disk** (4 bytes), **disk == clean** (0 diff); **libgtk-3 and libatspi guest == disk == clean** (0 diff). `debugfs stat`: the VM-disk inode metadata equals the clean image's except atime/checksum; mtime/ctime/crtime all = build time. → **damage is memory-only.**
- **Step 3 — `cmp -l` characterisation + ELF context + live probe.** Offsets, byte counts, what is there instead (§Fingerprint). A `dlopen` probe in the guest reproduced the failure live and showed the *chain* (§Mechanism). A corrected `.dynsym` scan (`n74-dynsym-fix.py`) pinned the exact symbol + relocation (§Mechanism).
- **Step 5 — `e2fsck -fn` on a COPY of the disk.** `cp rootfs.img` (1.6 GB) then `e2fsck -fn` → **rc=0, no structural corruption**; only benign counter drift from copying a live image (free blocks/inodes off by 25/4, no orphan inodes). The filesystem is sound.
- **Spread check (beyond the task's 3 files).** Hashed **every** `.so*` under `/usr/lib` (339 files) in the guest page cache and against the VM disk (`debugfs cat` per file) → **exactly 3 mismatches** (§Fingerprint): the corruption is **not** confined to libdbus. (§A2 correction: `rdump` DOES work as non-root — the chown warnings are cosmetic and the content lands; the spread-check's 0-file rdump result was a missing destination directory, not rdump failing.)
- **Block-level VM-disk vs clean estimate (step 4, partial).** Chunked compare of `rootfs.img` vs the clean image: **3501 differing 4 KiB blocks, ~2.1 MB total, in 6 regions** (largest 11.8 MB @ 0x30000000, 4.5 MB @ 0x16fba000, 3.4 MB @ 0x0). These are consistent with expected runtime writes (ext4 journal, inode-table atime updates, logs) — **none of the three libraries' data blocks are among them** (step 2 already proved them byte-identical). The full file-level sweep that *names* each differing file is step 4 proper — **DONE, see §A2** (exact counts: 3,582 blocks / 13.99 MiB / 53 regions; the "~2.1 MB / 6 regions" figure above was a coarse chunk-level approximation).

---

## A2. Step 4 (full) — the complete sweep (done 2026-12-25 ~22:05 PST, CRON-2100 continuation)

**Method (all read-only against the VM and both images).** Fresh snapshot of the live n70-after rootfs → `disk-copy-step4-20261225.img` (1,610,612,736 B, sha256 `7e1aa22f92ce86c1bc8fbd516897632d6966573841745f5482a43114c73b8363`, taken 21:18 PST while the VM was still up — same live-copy caveat as the step-5 e2fsck copy). Exact 4 KiB block diff against the clean `63279563` image (`n74-step4-blockdiff.py` → `step4-blockdiff-regions.txt`). Full-tree `debugfs rdump` of both images (`n74-step4-rdump.sh`; **8,017 VM files / 8,005 clean files**; rdump works fine as non-root — the chown warnings are cosmetic and the content lands). `diff -r --brief` of the two trees (`step4-diff-brief.txt`). Block→file attribution via `debugfs icheck`/`ncheck` + per-file `stat` extents (`n74-step4-attribute.sh` → `step4-block-attribution.txt`). Filesystem geometry from `dumpe2fs` (12 groups, flex_bg, 4 KiB blocks, inode size 256).

**Block level: 3,582 differing blocks (13.99 MiB) in 53 contiguous regions** — superseding §A's coarse estimate ("3501 blocks, ~2.1 MB, 6 regions"; that was a chunk-level approximation). Every region is accounted for:

| Regions | Blocks | Size | Structure | Cause |
|---|---|---|---|---|
| 0 | 0–1 | 8 KiB | primary superblock + group descriptor table | runtime free-inode/free-block counters + checksums |
| 1–3 | 99, 101, 109–110 | 16 KiB | block bitmaps (groups 2, 4) + inode bitmaps (groups 0, 1); flex_bg keeps all 12+12 in blocks 97–120 | new blocks/inodes allocated at runtime |
| 4–40 | 121–851 (548 blocks) | 2.1 MiB | inode tables, groups 0+1 (121–632, 633–1144) | one-time relatime atime updates on first read + mtime/ctime of changed dirs/files |
| 41–51 | 68 blocks | 272 KiB | data: entry blocks of 15 dirs + data of 12 new files | runtime/harness writes (below) |
| 52 | 196608–199567 (2960 blocks) | 11.56 MiB | **journal** (inode 8 = blocks 196608–204799 in BOTH images; the first 2960 of its 8192 blocks written) | journal writes across the session's boots |

**File level: ZERO content differences.** Every one of the 8,005 files present in both images is byte-identical — including all 339 `.so*` (whole-image re-confirmation of step 2: the three corrupted libraries' on-disk copies are exactly the clean image's). The 17 one-sided entries, all classified:

- **Harness edit (the documented fbdev fallback, CRON-1730):** VM `etc/X11/xorg.conf.d/10-fbdev.conf` is a **byte-identical rename** of clean's `10-fbdev.conf.inactive` (verified by diff); clean's `30-depth16.conf` was removed. The directory's mtime 17:55:24 PST = the edit moment.
- **Runtime/harness artifacts (VM-only; +12 files net, matching 8,017−8,005 exactly):** `/etc/dropbear/{dropbear_rsa,dropbear_ed25519}_host_key` (dropbear keygen; clean's `/etc/dropbear` is a dangling symlink → `/var/run/dropbear`), `/root/.ssh/authorized_keys` (harness SSH access), `/root/.config/glib-2.0/settings` (empty dir), `/run/mount` (+ the same dir via the `/var/run`→`../run` symlink), `/var/lib/chrony/drift`, `/var/lib/NetworkManager/*` ×7 (2 eth0 leases, state, secret_key, seen-bssids, timestamps, intern.conf), `/var/lib/seedrng/seed.credit`, `/var/lib/xo-log/messages` (141 KB live log, last write 20:56 PST; clean's xo-log holds only its README).

**Attribution cross-checks (all pass):**
- New-file extents ⊆ diff regions: `messages` → 94497, 94499–94510, 94722–94732, 94736–94737, 94741, 94742–94750 (regions 48+49); `chrony/drift` → 95239 (region 50); `seedrng` dir block → 94493 (region 48); `NM/secret_key` → 94735 (region 49).
- All 68 data-region blocks → inodes (full list in `step4-block-attribution.txt`): 15 directories — `/etc`(103), `/etc/X11/xorg.conf.d`(120), `/etc/dropbear`(141), `/root`(676), `/run`(677), `/var/lib`(11602), `/var/lib/NetworkManager`(11603), `/var/lib/chrony`(11606), `/var/lib/xo-log`(11612), `/run/mount`(11664), `/var/lib/seedrng`(11665), `/root/.ssh`(11669), `/root/.config`(11678), `glib-2.0`(11680), `glib-2.0/settings`(11681) — plus the 12 new files' data blocks. **No library data block is among them.**
- Atime spot-check (the inode-table mechanism): libdbus VM atime **17:40:53** vs clean 12:09:15 (build), mtime/ctime **identical** in both → one-time relatime first-read update; same for libxklavier (17:55:42), libgtk-3 (17:42:01), libatspi (17:42:01). No content or metadata change to any library.
- The 12 paths `diff -r` could not stat through (dangling symlinks): 11 are **byte-identical symlink targets on both sides** (`dev/{fd,log,stdin,stdout,stderr}`, `etc/mtab`, `etc/resolv.conf`, `var/lib/{avahi-autoipd,dbus}`, `var/lib/iwd/hotspot`, `var/lock`); the 12th (`etc/dropbear`) is the symlink→directory change above. No hidden content diffs.

**Verdict (step 4):** the VM disk differs from the published clean image only by (a) the documented fbdev fallback edit and (b) ordinary runtime state (journal, relatime atimes, logs, NM/chrony/dropbear/seedrng state, harness SSH keys). **Nothing unexpected differs. The filesystem and the published artifact are fully cleared at byte level; the corruption remains memory-only** — the search narrows to the test stack (qemu/host RAM vs our guest kernel page cache), which is exactly what steps 6/7 and K48(a) are for.

---

## A3. Step 6 — the v0.1 machine (`~/n70-before`), whole-image check (done 2026-12-25 ~22:30 PST)

**State finding first:** `~/n70-before/rootfs.img` would not open in debugfs — "Block bitmap checksum does not match bitmap"; `file` says "(needs journal recovery)". Cause identified and benign: `qemu-out.log` reads "qemu-system-i386: terminating on signal 15 from pid 779504 (/bin/sh)" — the before VM was **stopped by SIGTERM at ~17:40** (same pid era as the after VM's setup) without a clean guest shutdown → dirty journal + torn group-0 bitmaps. A stop artifact, not corruption evidence.

**Method:** sha256 of the original (`78e2030a…`; VM stopped, file static); read-only copy `disk-copy-step6-before.img` (same hash); `e2fsck -fy` **on the copy** (original untouched) → journal recovery + group-0 inode/block bitmap checksum fixes + 4 free-counter fixes, rc=1 "FILE SYSTEM WAS MODIFIED", **no structural damage** (11082 files, 104493/393216 blocks); UUID matches the clean c3031f8f baseline (`63bac780…`) confirming the image family; journal inode 8 = blocks 196608–204799, same geometry.

**Block level (dirty original vs clean, recorded):** 1,975 differing blocks (7.8 MiB) in 74 regions (`step6-blockdiff-regions.txt`) — fewer blocks than n70-after's 3,582; the extra regions vs §A2 are the unreplayed-journal + torn-bitmap artifacts of the dirty state.

**File level (repaired copy vs clean c3031f8f):** rdump 7,688 VM files / 7,667 clean (+21). **`diff -r --brief`: ZERO content differences** — every common file, including every `.so*`, is byte-identical. The 20 one-sided entries, all runtime/harness: NM state ×10 + `Sugar Modem Connection.nmconnection`, `xo-log/messages` + rotated `messages.0`, `chrony/drift`, `seedrng`, `/root/.ssh/authorized_keys`, `/root/n70` (the before-arm's working dir), `/run/mount` (+ via `/var/run`), and clean-only `30-depth16.conf` — **removed in the before VM too** (the harness display edit; the after VM additionally activated fbdev, the before VM did not). The 12 paths diff could not stat = the same 11 dangling symlinks (identical targets both sides) + the `etc/dropbear` symlink→directory change as step 4.

**Fingerprint check on the damaged metadata (the original, pre-repair):** group-0 block bitmap (block 97) and inode bitmap (block 109) contain **zero** occurrences of the u32 `0x80000000` (od word-scan of both full blocks); their checksum mismatches are torn-write/journal artifacts, not the corruption writer.

**Verdict (step 6): the v0.1 machine shows NO trace of the fingerprint — on disk, in libraries or metadata. The corruption is specific to the n70-after session's runtime memory, not to the image family, not to the v0.1 machine's disk.** (The before VM's memory was never checked live and is gone — the VM was stopped — but step 6's disk-side answer is: clean.) Together with step 4 (§A2), both test machines' disks are fully cleared; the writer remains a runtime-memory event in the test stack (qemu/host vs guest kernel) — steps 7 + K48(a) decide.

---

## A4. Step 8 (A-286) — live memory scan of all running machines (done 2026-12-25 ~23:15 PST)

**Method.** `pmemsave 0 0x10000000` over each VM's monitor socket (read-only; the VM pauses a moment), 256 MB per machine; dumps kept on smarty only (`ram-after.bin`, `ram-n68a.bin`, `ram-n68b.bin` — never in the repo, nothing deleted, A-286 §6). `tools/memscan.py` (A-286) scans each dump for the word `0x80000000` and, against the matching clean tree, reports every RAM page that is a clean file page differing in ≤16 words. smarty runs **QEMU 11.0.2** (Debian 1:11.0.2+ds-2) — newer than the 8.2.2 the architect tested pagecross under. Uptimes: n70-after **4 h 13 m** (up since 17:40:44); n68-pair-a/b **14 h 35 m** (up since 07:17/07:18). n70-before: **VM stopped (~17:40, SIGTERM) — its memory is gone, nothing to scan** (§A3).

**n70-after (v0.1.1, Sugar + dbus active) — 3 fingerprint pages, one of them NEW:**

| pfn | file @ offset | clean word → RAM word | state |
|---|---|---|---|
| 18604 | libdbus-1.so.3.32.4 @ 28672 | `6465725f` ("der_") → `00000080` | known (since ~19:44–19:49) |
| 54374 | libxklavier.so.16.4.0 @ 32768 | `83ec0c8b` → `00000080` | known (matches step 3's offset and word exactly) |
| 26020 | **libgmp.so.10.5.0 @ 36864** | `83ec0c83` → `00000080` | **NEW — libgmp was clean in the ~20:45 spread check (all 339 `.so*`); the corruption recurred in a new file while we watched** |

**libinput_drv.so @ 20480 (the third original) is no longer in memory** — no DAMAGED page for it in any pattern: its page-cache page was evicted or the driver unloaded between the spread check and this scan (it is an Xorg input driver). The corrupted set is therefore time-varying: {libdbus, libxklavier, libinput_drv} @ ~20:45 → {libdbus, libxklavier, **libgmp**} @ 21:51. libdbus and libxklavier persist because their pages stay mapped (4 dbus-daemon processes; the X stack); libinput_drv's did not.

**The other 24 DAMAGED lines are benign** — private COW copies of file pages with runtime relocations applied (multi-word diffs in the +3700..+4092 range, targets are resolved pointers like `a03ce9b7`, never `00000080`, never at +0; libgcc_s appears 3× = 3 processes' copies). memscan cannot separate them from damage by itself; the fingerprint class (`+0 → 00000080`) is unambiguous and is exactly the 3 pages above. 27,317 of 65,536 pages hold a clean file page unchanged.

**n68-pair-a and n68-pair-b (v0.1 baseline, `-snapshot`, 14.5 h up) — ZERO fingerprint pages.** Their 684/693 DAMAGED lines are the same benign COW/relocation class. The corruption is **not** a property of the qemu/host/test stack in general: two machines on the same qemu, same host RAM, running 3.5× longer than n70-after, show nothing. (Baseline identified: their rootfs has no `/usr/bin/locale` → v0.1/c3031f8f family; libdbus is byte-identical across the two image families, so the locale binary is the discriminator. Scanned against the §A3 c3031f8f clean tree.)

**Answering A-286 §2's questions.** Page-start PFNs on n70-after: scattered, plus **one run of 32 consecutive pages (pfn 23873–23904)** whose "next words" are `00000080 01000000 02000000`, 92% zeros — **the same PFN run appears in all three dumps** (n70-after, n68a, n68b), so it is a deterministic kernel structure at a fixed guest-physical location, not file damage and not random. Place +0 is elevated (n70-after: 41 starts vs 16.10 usual-per-place; N68: 60/58 vs ~9.1) but the elevation is dominated by that kernel run and other non-file pages; the clean-file-page match is what isolates real damage (3 on after, 0 on the pair). The two file-corruption PFNs (18604, 26020) are isolated — not in a row, not evenly spaced.

**What this decides / not.** Decides: the writer is active in n70-after's session (libgmp is new), it is not a one-off historical event, and it is not a property of the shared test stack (the 14.5-h pair is clean). It correlates with n70-after's workload (Sugar + dbus + X on the v0.1.1 kernel) — but v0.1-kernel/idle vs v0.1.1-kernel/busy differs in three ways at once, so this is **not yet** the kernel-vs-machine verdict. Step 7 (fresh copy + periodic checks — now with a live recurrence to chase) and step 9 (pagecross, A-286 §4–5) remain the deciders; K48(a) and A-286 §5 (.152 pagecross) gate the v0.1.1 hold.

---

## B. The corruption fingerprint (the facts)

Three files, each with **exactly one differing 4-byte run**, each a single u32 = **`0x80000000`**, each at a **page-aligned offset with in-page offset 0**:

| file | 0-based offset | page | in-page off | clean u32 (disk) | guest u32 | what the clean bytes are |
|---|---|---|---|---|---|---|
| `/usr/lib/libdbus-1.so.3.32.4` | 28672 | 7 | 0 | `0x5F726564` (`der_`) | **`0x80000000`** | middle of the `.dynstr` string `_dbus_header_get_byte_order` |
| `/usr/lib/libxklavier.so.16.4.0` | 32768 | 8 | 0 | `0x8B0CEC83` | **`0x80000000`** | `.text` function prologue (`83 ec 0c` = `sub rsp,0xc`) |
| `/usr/lib/xorg/modules/input/libinput_drv.so` | 20480 | 5 | 0 | `0x830CEC83` | **`0x80000000`** | `.text` function prologue (`83 ec 0c` = `sub rsp,0xc`) |

Context bytes (libxklavier @32768): guest `… 66 90 | 00 00 00 80 | 46 14 50 …` vs disk `… 66 90 | 83 ec 0c 8b | 46 14 50 …`. Identical shape for the other two.

Properties established:
- **Not a bit-flip.** Clean word vs corrupted word differ in 15 bits (`0x5F726564` → `0x80000000`); a hardware cell flip changes 1–2 bits. This is a **whole-word value write** of `0x80000000`.
- **Page-granular.** All three land at in-page offset 0 (page starts), in three *different* files at different page indices. A random wild write would not consistently hit page starts with the same value.
- **Memory-only.** Disk == clean for all three (step 2 + the block diff). The corrupted bytes exist only in the guest's page cache.
- **Static, not growing.** libdbus's 4 bytes re-read identical three times over ~30 min (sha `715a3c00…` every time); the file's on-disk sha never changes. The writer is not continuously re-writing.
- **Pinned.** The corrupted libdbus page is mapped `r--p`/`r-xp` into four running `dbus-daemon` processes (system, session, at-spi, restarted-session) — that is why `drop_caches` could not remove it (A-285 §4 mechanism, now directly observed).

---

## C. Why one word in libdbus kills the whole desktop (mechanism, proven)

The `dlopen` probe in the guest (read-only) gave, live:

```
/usr/lib/libdbus-1.so.3      LOAD FAIL: Error relocating /usr/lib/libdbus-1.so.3: _dbus_hea: symbol not found
/usr/lib/libgtk-3.so.0       LOAD FAIL: (same libdbus error)
/usr/lib/libatspi.so.0       LOAD FAIL: (same libdbus error)
/usr/lib/libdbus-glib-1.so.2 LOAD FAIL: (same libdbus error)
```

The corrected `.dynsym` scan closes the loop:

- **sym#545 = `_dbus_header_get_byte_order`** (defined, `st_shndx=18`, `st_value=0x1a5e0`, `st_size=9`); its name string occupies file offsets **28663..28690** — the corrupted word [28672,28676) sits **inside the name**.
- **`.rel.plt[156]`** (a GOT/PLT relocation) **references sym#545** (`r_offset=0x5fad4`). It is the only relocation in the file that touches this symbol.

Chain: a fresh process loads libdbus → musl's loader processes `.rel.plt[156]` → reads the symbol name from the **corrupted page-cache page** → the string now terminates at the injected NULs, reading **`_dbus_hea`** → the loader hashes `_dbus_hea` and probes `.gnu.hash`, whose buckets were built from the *original* names' hashes → the real symbol lives in a different bucket → **not found** → `Error relocating … _dbus_hea: symbol not found` → **the entire libdbus load fails**. On the clean image the full name resolves and the load succeeds.

Because **libgtk-3, libatspi and libdbus-glib all pull libdbus-1 into their dependency closure** (the probe proves it — all four fail with the *same* libdbus error), **one corrupted word in one file takes down the entire GUI stack**: every new process that touches X/GTK/accessibility/dbus fails to start. The running session survives only on its pre-corruption mappings. This is why the desktop "went bad" but glib/gobject/gio/X11 (which do not depend on libdbus) were fine.

---

## D. The segfault link (guest `dmesg`)

Three segfaults, and their fault addresses **are the corrupted value plus a small offset**:

```
[5957.24] dbus-daemon[1662]: segfault at 80000008 ip b7f7a84a sp bfdb38f0 error 4 in libc.so[…]
[5996.25] metacity[5192]:    segfault at 80000014 ip b774f171 sp bff15e60 error 4 in libgtk-3.so.0.2419.32[…]
[6016.00] metacity[5266]:    segfault at 80000008 ip b7f647e6 sp bfb87250 error 4 in libc.so[…]
```

The `Code:` bytes confirm the dereference pattern: `39 78 08` (`cmp [eax+8],edi`) and `ff 50 14` (`call [eax+0x14]`) with the base register holding **`0x80000000`**. So the same poisoned value was **also dereferenced as a pointer** in running processes — i.e. the corruption event wrote `0x80000000` into **at least two kinds of memory**: page-cache pages (the three files, which survive because they are pinned) **and** pointer/object memory in live processes (lost when those processes died and their pages were reclaimed). That is why only the page-cache corruption is still visible.

---

## E. Timeline (what is known; epoch-stamped)

Guest clock is UTC; PST = UTC−8. Epochs from the previous run's `session-1798256089-shell.log`.

- **17:55 PST** — VM boots (from the clean `63279563` image; boots fine).
- **17:57–19:34** — N70 after-arm tests run normally; libraries load; the session works.
- **19:34:37** — Language section opens and renders fine.
- **19:34:53** — old `dbus-daemon[1662]` **segfaults at `0x80000008`**; the Sugar session restarts (new jarabe pid 5034; metacity 5047 loads fine at 19:34:53.833). *First poisoned-pointer crash.*
- **19:34:56–19:35:13** — early metacity restart loop fails with *"Screen 0 already has a window manager"* (old metacity 312 still squatting) — **not** a library failure.
- **19:41, 19:44** — metacity 5192/5266 **segfault inside GTK code** at `0x80000014`/`0x80000008` — they *loaded* fine, so the libdbus `.dynstr` page was still clean at 19:44.
- **between 19:44 and 19:49:49** — the libdbus `.dynstr` page gets corrupted: the first `Error relocating … _dbus_hea` appears in the shell log at epoch **1798256989 = 19:49:49 PST**. (The earlier run's "~19:37" conflated the WM-squatting loop with the library failures; the epoch stamps are authoritative.)
- **19:45** — last screenshot (`n70a-state.ppm`).
- **~20:35–21:30 (this run)** — corruption present and stable (libdbus sha unchanged across three reads); the spread check finds libxklavier + libinput_drv also corrupted with the identical fingerprint.
- **now** — the metacity restart loop is still cycling (zombie metacity 10338; old metacity 312 squatting); every fresh GUI process dies on the libdbus relocation error.

---

## F. Known vs guess (explicit, per N74 step 7's "report what is known and what is a guess")

**Known (proven by the evidence above):**
1. The VM's on-disk libdbus/libgtk/libatspi are byte-identical to the clean image; the filesystem is sound; the published artifact is intact.
2. The corruption is memory-only: one u32 = `0x80000000` at in-page offset 0, in ≥3 page-cache pages (libdbus, libxklavier, libinput_drv), static over 30+ min.
3. The libdbus word breaks every fresh GUI load via sym#545 / `.rel.plt[156]` (relocation `_dbus_hea: symbol not found`), and libgtk/libatspi/libdbus-glib fail only because they pull in libdbus.
4. The same value `0x80000000` was dereferenced as a pointer in three segfaults (dmesg `Code:` bytes).
5. A-285 §4 is confirmed: mapped pages pin the corruption; `drop_caches` cannot evict it; "on disk" was wrong.

**Guess (labelled — not proven):**
- **The writer is a page-granular software event**, not random hardware bit-flips (basis: whole-word value, page-start offsets, same value in 3 files). *Candidates, undetermined:* (a) a **guest-kernel bug** in our `6.18.70-olpcmodern` (e.g. a bad write in the page-cache/readahead/writeback path); (b) a **qemu/host memory-corruption** event on smarty (qemu writing into guest RAM, or a host-side glitch); (c) less likely, a guest userspace wild write (the corrupted pages are mapped read-only, so a user write would fault — unless via another mapping). smarty's `dmesg` shows **no EDAC/MCE/hardware-error lines**, but consumer Strix Halo may not report memory errors that way, so this is weak evidence either way.
- **The `0x80000000`-at-in-page-offset-0 pattern** suggests something writing a 32-bit flag/sentinel/descriptor word at a page start — *no specific culprit identified.*
- **Whether the corruption is still active** (could hit more pages) is unknown; libdbus has been static for 30+ min, which argues against an ongoing writer, but the two newly-found files were only just characterised and their stability is not yet confirmed over time.

---

## G. What this means for the v0.1.1 gate (A-285 §3)

- **File system: ruled out.** **Image / published artifact: ruled out** — the corruption is a runtime memory event in the test VM, not in `sdimage-v02chat-63279563`. Step 4's full sweep (§A2) confirms it at byte level: zero content differences across all 8,005 common files; every differing block is journal/metadata/runtime state.
- **Test machine vs our guest kernel: undetermined.** The page-granular, same-value, page-start fingerprint rules out random bit-flips and points at a software writer. Deciding it needs:
  - **Step 7 — fresh-copy recurrence:** boot a fresh copy of the clean image, repeat the library checks every 10 min. If it comes back → reproducible (points at the guest kernel / a workload trigger); if not → likely a one-off.
  - **Step 6 — n70-before (v0.1) whole-image check:** did the v0.1 machine show the same fingerprint? **§A3: NO** — zero on-disk trace; the before image's dirty state is a SIGTERM-stop artifact (~17:40, pid 779504), e2fsck-cleaned on a copy with no structural damage; the fingerprint word is absent from its damaged bitmaps too.
  - **Step 8 (A-286) — live memory scan (§A4):** the writer is active in n70-after (libgmp damaged NEW since the spread check; libinput_drv's page gone), and the 14.5-h N68 pair on the same qemu/host is clean → correlates with n70-after's workload, not yet the kernel-vs-machine verdict.
  - **K48(a) — .152 real card:** if the real XO's files stay clean after days of use, that says a lot (points away from our kernel/image and toward the qemu/host test stack).
- **Publishing v0.1.1 stays on hold until the cause is known**, per A-285 §3. The artifact itself is clean and can be re-verified at any time.

---

## H. Remaining N74 steps (next run)

Steps 4, 6 and 8 (A-286 memory scan) are **DONE** — §A2, §A3, §A4. Remaining:

- **Step 7:** boot a fresh copy of the clean image; re-run the library checks every 10 min; does the corruption come back? (The decider — and §A4 gives it a live recurrence to chase: libgmp.) N70 continues here per A-285 §6, accessibility on as before.
- **Step 9 (A-286 §4–5):** build `tools/pagecross.c` with the Buildroot compiler (`-O1 -mmmx -static`); run in the step-7 fresh machine (`pagecross /tmp/f 500 32`, alone then with Sugar busy, 3× each) and on .152 (`/tmp`, memory only, `500 32`, at Home, 2×) after K48(a). FAIL on .152 → stop, change nothing, report at once.
- Then **K48(a)** (.152 read-only sha256 sweep), per A-285 §5. **v0.1.1's hold ends when .152 passes K48(a) twice and step 9, whatever the machine's cause turns out to be (A-286).**

---

## I. Evidence index

- **smarty `~/n74-evidence-20261225/`:** `guest-recon.txt`, `guest-probe.txt`, `n74-step2.log`, `elf-analysis.txt`, `dynsym-fix.txt`, `new2-diff.txt`, `spread-check.log`, `so-sweep-mismatches.txt`, `guest-so-hashes.txt`, `disk-so-hashes.txt`, `guest-bad-files.tar.gz`, `guest-libxklavier.so.16.4.0.bin`, `guest-libinput_drv.so.bin`, `disk-lib*.bin`, `disk-copy-rootfs.img` (the e2fsck copy), `clean/`, `disk/`, `guest/` (the three libs each way). Staged scripts on smarty: `n74-guest-recon.sh`, `n74-step2.sh`, `n74-guest-probe.sh`, `n74-elf-analysis.py`, `n74-dynsym-fix.py`, `n74-spread-check.sh`, `n74-new2-diff.py`.
- **This repo `workshop/reports/n74-evidence-20261225/`:** all the text logs above + `guest-libdbus-1.so.3.32.4.corrupted` (sha `715a3c00…`, the only durable copy of the corrupted bytes) + `guest-libxklavier.so.16.4.0.bin` + `guest-libinput_drv.so.bin` + `guest-bad-files.tar.gz` (step-1 artifact). **Step 4 additions (§A2):** `step4-blockdiff-regions.txt` (the 53 regions, exact), `step4-diff-brief.txt` (`diff -r --brief`: 0 content diffs, 17 one-sided entries), `step4-block-attribution.txt` (68 data blocks → inode/path), `rdump.log`, `step4-dumpe2fs-{vm,clean}.txt`, `disk-copy-step4-20261225.sha256` (snapshot hash; the 1.6 GB image stays on smarty), scripts `n74-step4-blockdiff.py` / `n74-step4-rdump.sh` / `n74-step4-attribute.sh`. **Step 6 additions (§A3):** `step6-blockdiff-regions.txt` (1,975 blocks / 74 regions, dirty-vs-clean), `step6-diff-brief.txt` (0 content diffs, 20 one-sided entries), `step6-e2fsck.log` (the recovery record), `disk-copy-step6-before.sha256`.
- **Key hashes:** libdbus guest `715a3c00379322c4f32db0446357a82a149cb413f63c8fdc865e533b8c4e40cd`; libdbus disk==clean `269cf329f3d93aec153297ad3c9f10540e1316e62848357b65a5377f3e5ea03e`; libgtk-3 (all three equal) `812d31c7b210910364809200733d1272d24acf4f10043195045a4f8b6829c01b`; libatspi (all three equal) `9c127332c5093acc54ceff7aadc90b2d46e1cc3c223ec475348f5af19cfd7c59`; step-1 tar `ad07f24c53375f4c4e34fb57f6bdabf4c3b991267ec7fc56f058da0c1cc3c2df`.
- **VM identity:** n70-after pid 779552, `qemu-system-i386 -M pc -cpu pentium2 -m 256`, mgmt ssh `127.0.0.1:2275` (root, default key). Clean source: `~/Build/Apps/buildroot/output/sdimage-v02chat-63279563/input/xo1-rootfs.ext4` (1610612736 B).
