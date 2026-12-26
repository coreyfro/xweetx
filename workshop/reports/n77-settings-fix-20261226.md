# N77 — v0.1.1 with three more settings pages working (A-295): DONE (PASS)

**Run:** CRON-1100, 2026-12-26 (Sat) ~11:00–11:25 PST, under architect note **A-295** (acked in `HERMES-STATUS.md`).
**Board:** TASKS.md row N77 (`todo` → `done`).
**Instruction:** A-295 §4 — build `INSTALL_DELTA="BR2_TARGET_TZ_INFO BR2_TARGET_TZ_ZONELIST BR2_TARGET_LOCALTIME BR2_PACKAGE_TZDATA" tools/build.sh v02chat`, shared mode, shut the test VM down first (one build or one VM), gate against `63279563`, name `sdimage-v02chat-<sha8>`, report the `.img.xz` size.

---

## Verdict (up front)

**N77 PASSES.** The new candidate image is `sdimage-v02chat-5a4c9510` (image sha256 `5a4c9510…`, 2,017,460,224 B). Both new gates say **0 faults** (`test-languages: 155 choices, 733 translations, 0 faults`; `test-settings: 445 time zones, 249 countries, 283 keyboard languages, 0 faults`). The gate diff against `63279563` is **exactly the expected addition**: 604 new files (603 under `usr/share/zoneinfo/` + 1 `usr/share/xml/iso-codes/iso_639.xml`), **zero removals**, the only differing file `etc/shadow` (known harmless class: the root password salt/hash line, same as N69/N72), **`input/boot` and `lib/modules` byte-identical**. `.img.xz` = **88,883,368 B** (`xz -9 -T0`, round-trip sha256 exact). `63279563` is preserved untouched and stays the fallback until the owner rules on v0.1.1 (A-295 §6).

## What was built

- **Commit:** `e42a540` (A-295) on both ends; mirror synced from the Pi by bundle (`x-e42a540.bundle`, 32,798,186 B) and fast-forwarded (`c132111f` → `e42a540`, ff-only; ancestry checked first). Nine key files sha256-verified identical on both ends (iso_639.xml, test-settings.py, mk-language-names.py, packages.fragment, post-build.sh, both defconfigs, libxklavier.mk, build.sh).
- **VM first (A-295 §4):** the N70 test VM `~/n70-fixed-20261226` (pid 871260, fixed QEMU 11.0.2 x87fix) was stopped by recorded pid at 19:12:08 UTC (TERM, clean; folder kept — it holds the CRON-1000 evidence state). No qemu running afterwards.
- **Memory verdict at launch (A-264):** model server up on smarty (gufo pid 807474) → **shared mode, no DEDICATED**. MemAvailable 11,387,020 kB (~10.9 GB) ≥ the 10 GB gate after the VM came down (9 GB before); /home 69 G free ≥ the 30 GB gate.
- **Build:** `~/launch-n77.sh` (guards: HEAD == e42a540, TZ fragment/defconfig lines, iso_639.xml overlay, test-settings.py, build.sh whitelist, output tree + 63279563 reference present), tmux `n77`, log `~/Build/Apps/build-logs/n77-v011-settings-fix-20261226.log` (copied here as `build.log`). **exit 0** in ~55 s (19:14:07 → 19:15:02 UTC). No FRESH — the only config delta is the four INSTALL_DELTA symbols, which the drift guard strips (A-295 added them to the whitelist); verified beforehand that `BR2_TARGET_TZ_INFO` selects `BR2_PACKAGE_TZDATA` (glibc) and that `zic` adds no user-visible symbol.
- **New packages built:** host-tzdata + tzdata 2026b — `tzdata2026b.tar.gz` downloaded from iana.org (sha512 `a4488225…` OK), zic-compiled zones (posix + right), installed to target.
- **Gates inside build.sh (all green):** test-languages 0 faults; **test-settings 0 faults** (445 time zones, 249 countries, 283 keyboard languages — the architect's test saw 445 zones / 280 languages; the count difference is in the iso_639 entry set, both are 0-fault); import probe OK; cythonized-extension probe; two-kernel staging gate (N31: k74 → bzalt.xo1 + k74.xo1, 28 module files injected); `kernel-xo1-74.tar: OK`; check-no-keys ALL PASS; check-elf silent (same as N72 — silent on success).
- **Preserved:** `output/sdimage-v02chat-5a4c9510/` (cp -a of the build output; `sha256sum -c SHA256SUMS` → `beetx-v02chat-xo1.img: OK`). `output/sdimage-v02chat-63279563/` untouched.
- **`.img.xz`:** `~/n77/beetx-v02chat-xo1.img.xz`, **88,883,368 B** (`xz -9 -T0`, 19:17:37 → 19:18:56 UTC); round-trip `unxz -c | sha256sum` = `5a4c95102468c92b060be047f26dbe8000df697becf5a48041e00b3a69f46013` = the image sha, exact. (N69's was 88,817,136 B — +66,232 B for the added data.)

## The gate diff vs `63279563` (N38/N69/N72 method: debugfs rdump + `diff -rq` + triage)

Script `~/n77-gate.sh` on smarty; raw outputs in `workshop/reports/n77-evidence-20261226/` (`gate.log`, `diff-vs-63279563.txt`, `only-in-vs-63279563.txt`, `boot-diff.txt` + `modules-diff.txt` both empty).

- rdump: new **8,609 files / 341 M**, ref **8,005 files / 338 M** → **+604 files**, exactly 603 zoneinfo files + 1 iso_639.xml.
- **Only-in, REF side: 0** (no removals).
- **Only-in, NEW side (raw, complete):**
  - `Only in rootfs-n77/usr/share/xml: iso-codes` (the 18,267-byte `iso_639.xml`)
  - `Only in rootfs-n77/usr/share: zoneinfo` (603 files; `zone.tab` present, 448 lines)
  - Nothing outside the expected trees (the gate script's outside-check printed none). No licence-list additions appeared — tzdata ships none into the rootfs; that is within A-295 §4's allowance (licence lists were permitted, not required).
- **Differing files: 1** — `etc/shadow`, and only the root line's password field (new salt + hash; every other field and every other user line identical). Known harmless class, same as N69 and N72.
- **Kernels and modules:** `input/boot` **IDENTICAL** (bzimage/bzalt/k618/k74/extlinux), `lib/modules` **IDENTICAL** (diff -rq silent).
- **Presence checks (the data the settings pages read):** `zone.tab` present (448 lines); 603 zoneinfo files; `zoneinfo/right` **absent** (post-build.sh dropped it, as A-295 specifies); `iso_639.xml` present (18,267 B); ref has no zoneinfo (correct — confirms the fault existed in `63279563`).

## Notes for the next run

- **N70 restarts from the start on `5a4c9510`** (A-295 §5): all four pages A-294 §5 named (Date & Time, Keyboard, Modem, About my Computer) plus the Language work. The old `n70-fixed-20261226` VM is stopped (folder kept); a fresh VM from `sdimage-v02chat-5a4c9510` on the fixed QEMU is the machine (harness pattern + fbdev fix + accessibility from the CRON-0800 Resume-here block).
- About my Computer is **expected to still fail** — the image ships no PolicyKit/pkexec (CRON-0900 root-caused it; A-294 §4 leaves it out of v0.1.1). The other three A-294 §5 pages should now open: Date & Time and Modem read `/usr/share/zoneinfo/zone.tab` + `iso3166.tab` (present), Keyboard reads `/usr/share/xml/iso-codes/iso_639.xml` (present).
- The owner's v0.1.1 ruling (A-295 §6) is still open; `63279563` remains the fallback and both images are preserved.
- smarty health at run end (A-264 §1, read-only): load 1.48/1.50/1.20, 13 G available (build scope released), swap 9.9/64.9 G used, /home 68 G free (93 %), top-3 CPU: gufo 36.3 % (model server), kworker btrfs-discard 5.0 %, kworker mt76 3.7 %; 0 VMs running; no build running. Run 11:00 → ~11:25 PST.

## Evidence

- `workshop/reports/n77-evidence-20261226/`: `build.log` (full build.sh log, 425 lines), `gate.log`, `diff-vs-63279563.txt`, `only-in-vs-63279563.txt`, `boot-diff.txt` (empty), `modules-diff.txt` (empty), `xz.log`.
- smarty: `~/Build/Apps/build-logs/n77-v011-settings-fix-20261226.log`, `~/n77/` (rdump trees `rootfs-n77/` + `rootfs-63279563/`, gate outputs, `beetx-v02chat-xo1.img.xz`), `~/launch-n77.sh`, `~/n77-gate.sh`, `~/n77-xz.sh`, preserved `output/sdimage-v02chat-5a4c9510/` + `output/sdimage-v02chat-63279563/`.
- Image sha256: `5a4c95102468c92b060be047f26dbe8000df697becf5a48041e00b3a69f46013` (2,017,460,224 B); rootfs.tar `ffaf5823…`, rootfs.ext2 `bd40c4c0…` (in the build log tail).
