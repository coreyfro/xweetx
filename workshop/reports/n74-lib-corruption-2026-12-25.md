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
- **Spread check (beyond the task's 3 files).** Hashed **every** `.so*` under `/usr/lib` (339 files) in the guest page cache and against the VM disk (`debugfs cat` per file) → **exactly 3 mismatches** (§Fingerprint): the corruption is **not** confined to libdbus. (`rdump` was unusable — it chowns to the image's owners and fails without root; `cat` does not.)
- **Block-level VM-disk vs clean estimate (step 4, partial).** Chunked compare of `rootfs.img` vs the clean image: **3501 differing 4 KiB blocks, ~2.1 MB total, in 6 regions** (largest 11.8 MB @ 0x30000000, 4.5 MB @ 0x16fba000, 3.4 MB @ 0x0). These are consistent with expected runtime writes (ext4 journal, inode-table atime updates, logs) — **none of the three libraries' data blocks are among them** (step 2 already proved them byte-identical). The full file-level sweep that *names* each differing file is step 4 proper → next run.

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

- **File system: ruled out.** **Image / published artifact: ruled out** — the corruption is a runtime memory event in the test VM, not in `sdimage-v02chat-63279563`.
- **Test machine vs our guest kernel: undetermined.** The page-granular, same-value, page-start fingerprint rules out random bit-flips and points at a software writer. Deciding it needs:
  - **Step 7 — fresh-copy recurrence:** boot a fresh copy of the clean image, repeat the library checks every 10 min. If it comes back → reproducible (points at the guest kernel / a workload trigger); if not → likely a one-off.
  - **Step 6 — n70-before (v0.1) whole-image check:** did the v0.1 machine show the same fingerprint?
  - **K48(a) — .152 real card:** if the real XO's files stay clean after days of use, that says a lot (points away from our kernel/image and toward the qemu/host test stack).
- **Publishing v0.1.1 stays on hold until the cause is known**, per A-285 §3. The artifact itself is clean and can be re-verified at any time.

---

## H. Remaining N74 steps (next run)

- **Step 4 (full):** file-level sweep of *every* file, VM-disk vs clean — name each of the 6 differing block regions (expected: journal, inode table, logs) and confirm nothing else differs.
- **Step 6:** the same whole-image check on `~/n70-before` (v0.1).
- **Step 7:** boot a fresh copy of the clean image; re-run the library checks every 10 min; does the corruption come back? (The decider.) N70 continues here per A-285 §6, accessibility on as before.
- Then **K48(a)** (.152 read-only sha256 sweep), per A-285 §5.

---

## I. Evidence index

- **smarty `~/n74-evidence-20261225/`:** `guest-recon.txt`, `guest-probe.txt`, `n74-step2.log`, `elf-analysis.txt`, `dynsym-fix.txt`, `new2-diff.txt`, `spread-check.log`, `so-sweep-mismatches.txt`, `guest-so-hashes.txt`, `disk-so-hashes.txt`, `guest-bad-files.tar.gz`, `guest-libxklavier.so.16.4.0.bin`, `guest-libinput_drv.so.bin`, `disk-lib*.bin`, `disk-copy-rootfs.img` (the e2fsck copy), `clean/`, `disk/`, `guest/` (the three libs each way). Staged scripts on smarty: `n74-guest-recon.sh`, `n74-step2.sh`, `n74-guest-probe.sh`, `n74-elf-analysis.py`, `n74-dynsym-fix.py`, `n74-spread-check.sh`, `n74-new2-diff.py`.
- **This repo `workshop/reports/n74-evidence-20261225/`:** all the text logs above + `guest-libdbus-1.so.3.32.4.corrupted` (sha `715a3c00…`, the only durable copy of the corrupted bytes) + `guest-libxklavier.so.16.4.0.bin` + `guest-libinput_drv.so.bin` + `guest-bad-files.tar.gz` (step-1 artifact).
- **Key hashes:** libdbus guest `715a3c00379322c4f32db0446357a82a149cb413f63c8fdc865e533b8c4e40cd`; libdbus disk==clean `269cf329f3d93aec153297ad3c9f10540e1316e62848357b65a5377f3e5ea03e`; libgtk-3 (all three equal) `812d31c7b210910364809200733d1272d24acf4f10043195045a4f8b6829c01b`; libatspi (all three equal) `9c127332c5093acc54ceff7aadc90b2d46e1cc3c223ec475348f5af19cfd7c59`; step-1 tar `ad07f24c53375f4c4e34fb57f6bdabf4c3b991267ec7fc56f058da0c1cc3c2df`.
- **VM identity:** n70-after pid 779552, `qemu-system-i386 -M pc -cpu pentium2 -m 256`, mgmt ssh `127.0.0.1:2275` (root, default key). Clean source: `~/Build/Apps/buildroot/output/sdimage-v02chat-63279563/input/xo1-rootfs.ext4` (1610612736 B).
