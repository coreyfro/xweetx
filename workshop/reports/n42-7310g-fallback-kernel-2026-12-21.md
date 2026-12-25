# N42: N37's fallback 7.x kernel pre-built — 7.3.10 + 0001-0003, tag `7310g` — 2026-12-21/22

Run: cron-1700 (continued). Architect note: A-187. Worktree `xweetx-n41` @ `a48d070`
(carries the N41 `ALT_KERNEL_EXTRA_FRAGS` hook; the artifact build sets no extra
fragments = main's script behaviour exactly). **Nothing went on a card**; every dynamic
result below is a **VM** result (TCG i386, pentium2, 256 MB), never a card measurement.

## What the N42 row asked for, and the result

| Requirement | Result | Evidence |
|---|---|---|
| 7.3.10 (latest 7.3.y at build time) + `patches/linux-xo1-7/0001-0003` via `scripts/build-alt-kernel.sh`, new tag | **PASS** — tag `7310g`; releases.json checked today: 7.3.10 is the latest 7.3.y (top entries 7.4 / 7.3.10 / 6.18.70, none EOL); 7.3 still **not** longterm → this is the K28-failure fallback, not a SPEC 6 promotion | §1, §3 |
| Zero compiler warnings on gpio-cs5535 | **PASS** — 0 warnings mentioning cs5535 in **both** builds; total warning lines across the full build logs: **0** | run-1 + fixup logs, §2 |
| Tarball beside `kernel-xo1-74.tar` on smarty | **PASS** — `output/alt-kernels/kernel-xo1-7310g.tar` 6,809,600 B, sha256 `1d680861…`, 13 modules, `sha256sum -c` OK | §3 |
| VM boot to Home on the D74 harness | **PASS** — Sugar frame view vision-confirmed on run 2; run 1 proved kernel boot + Xorg + session launcher | §4 |
| Do not modify `board/xo1/alt-kernel.tag` | **HELD** — `git status` clean on that path, checked after every build | §6 |
| Nothing goes on any card | **HELD** | no card contact anywhere in this run |

## 1. Method — two carriers again (the N41/A-186 pattern)

- **7310g = the artifact.** Pure recipe (allnoconfig + `board/xo1` fragments) + the patch
  series (`patches/linux-xo1/0001` pegasus base + `linux-xo1-7/0001-0003`, all four logged
  `applied` on the fresh tree) through `build-alt-kernel.sh`. This is the card-line kernel
  N37's respin would deploy (`tools/xo-kernel-deploy.sh <xo> xo1 …/kernel-xo1-7310g.tar` —
  the deploy command the build itself prints).
- **7310v = the measurement variant for the VM leg.** Same recipe + patches +
  `qemu-test.fragment` (virtio disk/net — the D74 harness boots root on virtio vda) +
  `qemu-video.fragment` (DRM_BOCHS — without a DRM driver `/dev/fb0` never appears and
  Xorg dies "no screens found", observed in D74 bring-up 2026-12-20). Built through the
  same `build-alt-kernel.sh` via `ALT_KERNEL_EXTRA_FRAGS`. **Artifact-purity gate:** 7310g's
  config carries neither `VIRTIO_BLK` nor `DRM_BOCHS` (checked — the recipe stays pure).
- **Source:** fresh extraction of the pre-existing smarty tarball
  `~/n35/linux-7.3.10.tar.xz` (sha256 `42d0e97a…1030a1`, 162,733,828 B; byte-identical to
  the `~/d72/tarballs` copy — two independent task eras agree; kernel.org publishes no
  plaintext sums for v7.3.x — `sha256sums.txt` 404s, `.asc` only — so the dual-copy
  agreement + recorded sha is the provenance record).

## 2. Build record — and the rule-7 refusal seen in the wild

- **Run 1:** 7310g GREEN (exit 0). The 7310v attempt **refused by design**: reusing the
  already-patched 7310g tree, `build-alt-kernel.sh`'s per-patch idempotence check
  (zero-fuzz reverse dry-run, `-F0`) could not reverse `0001-Input-psmouse…` because later
  patches in the same series (0002/0003) shift its hunk context — the standalone pegasus
  patch was detected fine (`already in the tree`). The script's message — *"does not apply
  to 7.3.10: refresh it (rule 7: don't force it)"* — is correct behaviour, **not a bug**;
  the script was not touched (rule 12).
- **Fixup (`n42-fixup.sh`):** partial 7310v dirs moved aside (never deleted —
  `*.partial-run1-20261222T020959Z`), fresh extraction into a dedicated parent, all four
  patches `applied`, build GREEN (exit 0), every gate green, full postcheck re-run.
- **Lesson for future multi-tag builds:** give each tag its own fresh extraction, or expect
  the rule-7 refusal mid-series. Worth knowing before the K28/N37 respin scripts reuse trees.

## 3. Artifacts and sizes

| Item | Value |
|---|---|
| `kernel-xo1-7310g.tar` | 6,809,600 B, sha256 `1d680861b991f9f1d5b6f49fcdd6e2b80126263e34ea4a72ebd75d3956504cfc`, 13 modules, `sha256sum -c` OK — **beside `kernel-xo1-74.tar` (6,860,800 B)** as the row requires |
| `k7310g.xo1` (staged kernel) | 5,513,728 B, sha256 `3f8a3ea6…` — **same size as the existing `k7310.xo1`** (5,513,728 B, sha `5303629f…`): faithful reproduction of the 7310 lineage (bytes differ only in build-id/timestamps); the 0001-0003 series adds **zero** net bzImage size vs the old baseline, which carried the same recipe+patches |
| `kernel-xo1-7310v.tar` / `k7310v.xo1` | 7,505,920 B sha `4ca67149…` / 6,177,280 B sha `1ac627ab…` (+663,552 B vs baseline = virtio + Bochs DRM + M586MMX, all built-in; 13 modules — fragments add none) |
| Releases | `7.3.10-olpcmodern-k7310g` / `…-k7310v`; both 32-bit (`CONFIG_X86_32=y`, 64BIT off — the allnoconfig recipe pins explicitly; N41's newline-pin trap does not apply, gates checked anyway) |
| 7310v gates | `VIRTIO_BLK=y`, `VIRTIO_NET=y`, `DRM=y`, `DRM_BOCHS=y`, `M586MMX=y` — all present post-olddefconfig |
| Manifest | `~/n42/artifacts.sha256` (4 entries) |

## 4. VM leg — D74 harness (TCG i386, 256 MB, port 2232, work `~/n42/vm`; my instance only)

- **Run 1 — kernel proof:** boots as `Linux xo 7.3.10-olpcmodern-k7310v #1 PREEMPT … i686`,
  SSH up in ~17 s, **Xorg OK**, **session launcher OK**, 0 panics/oops. Screenshot showed
  the **intro wizard** (first-run color step) — a property of the harness's seeded home
  image, not of the kernel. Expected module mismatch recorded: the 199f048b rootfs carries
  `6.18.68-olpcmodern` + `7.3.9-olpcmodern-k73d61` trees, neither matching k7310v → one
  `modprobe: can't change directory` warning (the N39 precedent: warns, still reaches Home).
  Honest deviation: my settle loop had a seconds-vs-iterations mixup, so run 1 measured at
  uptime 98 s instead of ≥120 s (state was settled: load1 0.10, session procs up). Fixed
  in run 2; recorded rather than hidden.
- **Run 2 — Home proof:** seeded home copy via `n42-seed.sh` — the canonical D40
  `seed_intro()` end state (keyfile `[org/sugarlabs/user]` section + ed25519 owner keypair,
  debugfs, uid/gid 1000) written to **my private copy** of `home-seeded.img`
  (`~/n42/home-seeded-n42.img`), picked up through the harness's documented `D74_HOME`
  override — the shared `~/d74/home-seeded.img` was never touched. Plus the in-guest
  `GSETTINGS_BACKEND=keyfile` pin + clean session restart — the N33 §4 / `n38-intro-fix.sh`
  proven sequence. Result: **Sugar frame view, vision-confirmed** (frame bar with search
  entry, home/neighborhood toggle, hamburger menu; session icon centered; no wizard, no
  error). Console: 10 OK / 2 FAIL (the same cosmetic syslogd/klogd double-start every arm
  on this rootfs shows) / 0 panics / 1 expected module-dir warning. Session processes
  (`jarabe.main` + `sugar` as olpc) running; load settled.
- Both runs stopped cleanly (work dir kept); the **D74 tenant on port 2231 was untouched
  throughout**; no model server was needed.

## 5. What this unblocks

- **N37's respin no longer waits on K28:** if the owner's 7.4 card session fails,
  `kernel-xo1-7310g.tar` is a verified fallback (recipe + full patch series + zero-warning
  gate + VM-boot proof).
- **SPEC 6 readiness:** if kernel.org ever marks 7.3 longterm, this is the first build of
  that line (tag `7310g`, verified recipe+patches+warnings) — the row's second purpose.
- K28 itself (owner-at-bench, 7.4 card) is untouched by all of this.

## 6. Evidence index, rules

- Logs (smarty `~/Build/Apps/build-logs/`): `n42-7310g-*.log` (run 1),
  `n42-7310v-fixup-*.log` (GREEN), `n42-vm-*.log` (run 1), `n42-vm2-*.log` (run 2).
- VM evidence: `~/n42/vm2-measure.txt`, `vm2-console.txt`, `shots-home-n42-2.png`
  (vision-confirmed Home); run 1: `vm-measure.txt`, `vm-console.txt`,
  `shots-home-n42.png` (intro wizard, recorded); seeds: `~/n42/home-seeded-n42.img`,
  `~/n42/seed-tmp/keyfile-readback`.
- Scripts (smarty `~`): `launch-n42.sh`, `n42-fixup.sh`, `n42-seed.sh`, `n42-vm.sh`,
  `n42-vm2.sh`.
- Rules: nothing on a card; `board/xo1/alt-kernel.tag` untouched (checked every build);
  shared build script untouched (rule 12 — the rule-7 refusal is by design); no deletions
  (move-aside pattern); D74 tenant and model servers untouched; all dynamic results
  labeled **VM**.