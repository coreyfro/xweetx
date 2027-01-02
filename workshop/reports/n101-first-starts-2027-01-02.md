# N101 — first start on both virtual XOs — 2027-01-02

**Result: both first starts PASS.** XO-1 (d74 harness, factory home): SSH up,
Xorg + zygote + Sugar session, `earlyoom` and `xo-buttons` running, the
first-boot wizard on screen. XO-4 (n95 round on the combined card image):
brightness gate 253.9, Home 22671 B, wizard → Owner menu → Shutdown, QEMU
exited on its own with **4c=1 4b=0**, zero oops. Evidence in
`workshop/reports/n101-evidence/`, every file copied by command and
checksummed on both ends.

## XO-1 — d74 harness (`tools/d74-vm-harness.sh`)

- Invocation: `D74_SRC=…/sdimage-v02both-v02next-0102`, **`D74_HOME` set
  explicitly to the image's factory `xo-home.ext4`** (`~/d74/home-seeded.img`
  exists and the harness would otherwise prefer it — a seeded home would
  skip the first-boot wizard), port 2252, work
  `~/n101-vm-xo1-v02next`, tcg, 256 MB, kernel `~/d74/kernels/var-618-vm.xo1`
  (the proven 14:20 recipe; the card kernel is proven by the build and the
  real hardware).
- SSH up in ~4 min. Guest: `Linux xo 6.18.68-olpcmodern #1 … i686` (the VM
  kernel, as in the accepted 14:20 run).
- Console (full file `xo1-first-start-console.log`): `Starting earlyoom: OK`,
  `Starting Xorg: OK`, `Starting dropbear sshd: OK`,
  `Starting the session launcher: OK`, `sshkeys: 2 key(s) installed`.
- Processes: `earlyoom` (via `/etc/init.d/S02earlyoom`), `xo-buttons`,
  `Xorg :0.0 vt01`, `zygote.py`, `dbus-run-session -- sugar` — the new
  v02next daemons are both up on the first start.
- Screen: the **first-boot wizard** ("Click to change color:" step with
  Back/Next) — `xo1-first-start-wizard.png`, verified by vision.
- One benign line: `modprobe: can't change directory to '6.18.68-olpcmodern'`
  — the VM kernel's version vs the rootfs module tree (6.18.70); same as the
  accepted 14:20 run; boot continues on built-ins.
- VM stopped after the evidence (`down`); work dir kept on smarty.

## XO-4 — xo4 board + n95 round

- Image: throwaway copy of the combined SD image — gated on the **final**
  sha `212b9504…` (see the note below) — with `n95checks.sh` + an inittab
  `::once` injected into part 3 (sector 3416064), by
  `~/scratch/n95/n101-prepare.sh`. **No kernel replacement:** the image
  already carries the v02next kernel (A-467 §7 verified below).
- Round `n95-round.sh n101` (04:08:44 → 04:11:55): boot → brightness gate
  **253.9** → wizard clicks → **Home frame 22671 B** (gate ≥ 16000) → 45 s
  for the checks script → Owner menu → Shutdown → **PASS, qemu exited on its
  own, 4c=1 4b=0**.
- `checks.txt` (3823 B): `Linux xo 6.18.70-olpcmodern #1 SMP Fri Jan 1
  16:24:15 PST 2027 armv7l` — the N101 kernel; `root=PARTUUID=4f4c5043-03`
  (part 3, the injected xo4 rootfs); OLPC XO sound card present (rt5631);
  `devices_deferred` empty; `aplay` rc=1 — terminated by the shutdown, and
  the rt5631 `ASoC error (-121)` lines are the codec absent under QEMU,
  same as N88/N116.
- `dmesg.txt` (70339 B): **0** Oops/panic/BUG. Exactly two early-boot
  WARNINGs, the **same two as the N116 baseline**: `devtree.c:129
  arm_dt_init_cpu_maps` (the DT has 2 cpu nodes, `nr_cpus=1` caps them) and
  `clk-divider.c:145 divider_recalc_rate` (disp1 zero divisor). Both are
  WARNs (taint G W); boot continues.
- Screens: wizard frame (`xo4-first-start-wizard-frame.png`), **Neighborhood
  view** (`xo4-first-start-home.png`, verified by vision: avatar + activity
  ring), Owner menu (`xo4-first-start-owner-menu.png`).

## A-467 §7 checksums — folder ↔ SD image input ↔ image partition

| Artifact | Build folder | SD image `input/` | Image partition |
|---|---|---|---|
| XO-4 kernel `zImage.mmp3-olpc-xo-4` | `1756d37c…` | `boot/zimage.xo4` `1756d37c…` | `::boot/zimage.xo4` `1756d37c…` ✓ |
| XO-4 rootfs `rootfs.ext4` | `ae18dfec…` | `xo4-rootfs.ext4` `ae18dfec…` | part 3 `ae18dfec…` ✓ |
| XO-1 kernel `bzImage` | `4d3d57b1…` | `boot/bzimage.xo1` `4d3d57b1…` (k618.xo1 same) | ✓ |
| XO-1 rootfs | raw folder `37e527b9…` | `xo1-rootfs.ext4` `9a9e0c7c…` (sdimage post-processing) | part 2 `9a9e0c7c…` = input ✓ |

Partition table: part1 boot FAT 128 MiB @ 4 MiB, part2 xo1 rootfs 1536 MiB,
part3 xo4 rootfs 1536 MiB, part4 home 256 MiB.

## The SD image sha, for the record

The battery's `runs.json` (00:36) recorded `59137c24…`; the image on disk
now hashes **`212b9504…`**, which is what the directory's own `SHA256SUMS`
and `BOOTFILES.sha256` record. The image's mtime is 00:36:32 — the battery
hashed it mid-build, seconds before finalisation, and the 00:55 status
quoted the pre-finalisation sha. The final image is verified part by part
in the table above; the battery's rootfs results are unaffected (part 3 is
the clean folder rootfs). The n101 prepare gate now checks `212b9504…`.

## Evidence files (`workshop/reports/n101-evidence/`)

- A-471 §2: `py-sources-sha256.txt` — 365 lines (sugar3-0.122 = 210,
  sugar-toolkit-gtk3-0.122 = 109, sugar-activity-read-v124 = 22,
  sugar-activity-memorize-v59 = 24); the regenerated lists are
  byte-identical between the two build folders (536 lines each over all of
  A-467 §5's globs). The 00:30 run's "1078-line list" was not preserved and
  could not be reconstructed; the four families A-471 §2 names are complete.
- A-471 §3: `same-software-1.log` (the 00:36 battery run, 130 diffs, sha
  `463bf354…` = the `runs.json` value) and `same-software-rerun-a471.log`
  (re-run with the updated `scripts/compare-images.py`: **15 differences
  remain**, exit 1 — `libgstgtk.so` ruled in A-471 §1 and switched off for
  the next image; 5× `.applied_patches_list`, which activities no longer
  ship; 9 build-tool content diffs left for the architect. All listed in
  that directory's README.)
- First starts: `xo1-first-start-console.log`,
  `xo1-first-start-harness.log`, `xo1-first-start-wizard.png`,
  `xo4-first-start-n101-round.log`, `xo4-first-start-checks.txt`,
  `xo4-first-start-dmesg.txt`, `xo4-first-start-boot.out`,
  `xo4-first-start-wizard-frame.png`, `xo4-first-start-home.png`,
  `xo4-first-start-owner-menu.png`.

## Next (A-471 §4)

N81 on the virtual XO-1 (7.3.11: `kernel-xo1-73.tar`, rel
`7.3.11-olpcmodern-k73`), then K89 from 08:00 PST.