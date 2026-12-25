# N10 — "No keys in an image" as a checked fact (A-70)

Date: 2026-12-15, run cron-1130 (Hermes, Pi checkout). Instruction 44, board task N10
(P1, BUILD, 30 min), architect note A-70 (owner decision: agents may manage their own
PUBLIC key on bench cards; keys of any kind in an IMAGE or the repo remain absolutely
forbidden).

## Done when (per A-70)

1. Every SD-image script fails the build if the boot input holds `sshkeys.pub` or the
   rootfs holds `root/.ssh/authorized_keys` or any `id_*` private key. — DONE, wired.
2. The same check run read-only against the five preserved images
   (`adeb4552`, `43701aae`, `fe19ad9d`, `06491f01`, `40355d84`), PASS per image. —
   DONE, 5/5 PASS (table below).

## What was built

`tools/check-no-keys.sh` (commit `fe54c7c`, mode 100755) — POSIX sh, fail-closed by
design (any check that cannot run is itself a violation):

- **tree sweep** — every file under a sdimage work dir: violation if named
  `sshkeys.pub`, `authorized_keys{,2}`, or `id_*` (A-70: no keys of ANY kind in images).
- **ext4 walk** — bounded recursive `debugfs ls -l` of the key-bearing trees in every
  `*.ext4` input (`/root` `/home` depth 4; `/tmp` `/var/tmp` `/etc/ssh` `/etc/dropbear`
  depth 2; `/etc` depth 1; `/` depth 2; `xo-home.ext4`: `/` depth 3). `debugfs` cannot
  read an ext4 image → FAIL closed.
- **vfat scan** — `boot.vfat` byte scan for FAT 8.3 short-name forms
  (`SSHKEYS.PUB`, `AUTHORI~1`, `ID_RSA`, `ID_DSA`, `ID_ECDSA`, `ID_ED25~1`) plus an
  `mdir` listing grep as a second signal. Pre-genimage runs note-and-skip (the file does
  not exist yet; the tree sweep covers the boot inputs exactly).
- **`-img IMAGE` traceability** — every MBR partition of the final image must hash to one
  of the checked inputs (artifact-level completeness: the content checks covered exactly
  what shipped). Streams through `dd | sha256sum`, no scratch copies.
- Tool resolution: PATH first, then `~/Build/Apps/buildroot/output/*/host/{sbin,bin}`;
  override `CHECK_NO_KEYS_HOSTBIN=dir[:dir...]`. Missing tool ⇒ FAIL closed.

Wiring: all four image scripts call it **before genimage**, against the populated work
dir — `scripts/mk-sdimage.sh` (line 23), `scripts/mk-v01-sdimage.sh` (28),
`scripts/mk-v02-sdimage.sh` (39), `scripts/mk-xo4-sdimage.sh` (54). A violation aborts
the script (non-zero rc) before any image is written.

## Provenance

The tool + wiring were found UNCOMMITTED in the Pi checkout at recovery (mtimes
11:17:07 scripts, 11:24:44 tool; the session that wrote them ended without committing;
`~/.hermes-live` stale since Dec 12 → no live-chat conflict, A-18). Recovered per
FIRST:RECOVER step 2 ("commit unpushed edits of yours"), then verified and fixed before
committing — see bugs below. Nothing was taken on faith: every claim in this report is
from a command run in this session.

## Bugs found in the inherited tool (fixed in `fe54c7c`)

1. **Partition matcher IFS leak (false FAIL on every `-img` check).** `check_img` sets
   `IFS='\n'` for the partition loop; the `while read -r _ch _cn` candidate matcher
   inherited it, so `read` could not split hash from path — `_ch` received the whole
   line (`sh -x` trace: `[ 0550c384…  /home/…/boot.vfat = 0550c384… ]` → never equal).
   All three partitions of `adeb4552` false-FAILed even though each hashes to its input
   (independently confirmed by probe: boot.vfat and xo-home.ext4 prefix/full hashes
   MATCH; all three input files are exactly partition-sized). Fixed: IFS-independent
   `awk -v h="$_h" '$1 == h { sub(/^[^ ]+ +/, ""); print; exit }'`.
2. **`$_CHECKS` summary typo (set -u abort on CLEAN runs only).** The ALL-PASS summary
   read `$_CHECKS` while the counter is `CHECKS`; under `set -u` that aborted with rc=2
   exactly when a check passed cleanly — the branch every previous run never reached
   (all prior runs had violations). Fixed to `$CHECKS`.

Both bugs failed CLOSED (no false PASS was ever possible), but bug 1 would have made
every build die at the new gate and bug 2 broke the success path — neither was acceptable
to ship unverified.

## Verification evidence

Tool sha256 (post-fix, both ends): `39e16310363e9d2e…` — Pi checkout and smarty mirror
identical. `sh -n` clean on tool + all four scripts.

### Negative test (detection proof; dummy content only, no real key material)

Planted work dir on the Pi (scratch, `mke2fs -d` staging): `input/boot/sshkeys.pub`
(tree), `root/.ssh/authorized_keys` + `root/id_rsa` inside a real ext4 (debugfs walk).

```
FAIL: …/w: key material in tree: …/w/input/boot/sshkeys.pub
FAIL: VIOL …/w/input/xo1-rootfs.ext4: /root/.ssh/authorized_keys
FAIL: VIOL …/w/input/xo1-rootfs.ext4: /root/.ssh/id_rsa
FAIL: check-no-keys: 3 violation(s) - image(s) NOT clean
negative-test rc=1 (expect 1)  → NEGATIVE-TEST-OK
```

All three detection paths fired (tree sweep + both ext4 names). The vfat path is
exercised on the preserved images (boot.vfat present there).

### Official five-image run (read-only; from the synced mirror at `fe54c7c`)

Command per image: `tools/check-no-keys.sh -img output/<dir>/<img> output/<dir>` on
smarty. Full log: smarty `/tmp/n10-official-1219.log` (embedded below; tmp, vanishes on
reboot — this report is the record).

| Preserved image | Work dir | Image | Result |
|---|---|---|---|
| `adeb4552bd20f5c9…` | `sdimage-v02chat-adeb4552/` | `beetx-v02chat-xo1.img` | **PASS** rc=0 — 3/3 partitions trace (boot.vfat@8192, rootfs@270336, xo-home@3416064) |
| `43701aae311d0b7a…` | `sdimage-v02chat-43701aae/` | `beetx-v02chat-xo1.img` | **PASS** rc=0 — 3/3 trace |
| `fe19ad9dba4ca4b4…` | `sdimage-xo4v02-fe19ad9d/` | `beetx-v02-xo4.img` | **PASS** rc=0 — 3/3 trace (boot.vfat@8192, xo-home@270336, rootfs@794624) |
| `06491f015dca0ddb…` | `sdimage-xo4v02-06491f01/` | `beetx-v02-xo4.img` | **PASS** rc=0 — 3/3 trace |
| `40355d84ceaf6677…` | `sdimage-xo4/` | `beetx-v01-xo4.img` | **PASS** rc=0 — 3/3 trace |

Image sha prefixes re-verified against dir names before the run (all five match).
20 PASS lines total (5 × [3 partition traces + ALL PASS]); zero violations.

Full log as captured:

```
===== sdimage-v02chat-adeb4552 (beetx-v02chat-xo1.img) =====
PASS: …/beetx-v02chat-xo1.img: partition@8192 traces to …/boot.vfat
PASS: …/beetx-v02chat-xo1.img: partition@270336 traces to …/input/xo1-rootfs.ext4
PASS: …/beetx-v02chat-xo1.img: partition@3416064 traces to …/xo-home.ext4
PASS: check-no-keys: ALL PASS (1 workdir(s), 1 checked)
rc=0
===== sdimage-v02chat-43701aae (beetx-v02chat-xo1.img) =====
PASS: …/beetx-v02chat-xo1.img: partition@8192 traces to …/boot.vfat
PASS: …/beetx-v02chat-xo1.img: partition@270336 traces to …/input/xo1-rootfs.ext4
PASS: …/beetx-v02chat-xo1.img: partition@3416064 traces to …/xo-home.ext4
PASS: check-no-keys: ALL PASS (1 workdir(s), 1 checked)
rc=0
===== sdimage-xo4v02-fe19ad9d (beetx-v02-xo4.img) =====
PASS: …/beetx-v02-xo4.img: partition@8192 traces to …/boot.vfat
PASS: …/beetx-v02-xo4.img: partition@270336 traces to …/xo-home.ext4
PASS: …/beetx-v02-xo4.img: partition@794624 traces to …/input/xo4-rootfs.ext4
PASS: check-no-keys: ALL PASS (1 workdir(s), 1 checked)
rc=0
===== sdimage-xo4v02-06491f01 (beetx-v02-xo4.img) =====
PASS: …/beetx-v02-xo4.img: partition@8192 traces to …/boot.vfat
PASS: …/beetx-v02-xo4.img: partition@270336 traces to …/xo-home.ext4
PASS: …/beetx-v02-xo4.img: partition@794624 traces to …/input/xo4-rootfs.ext4
PASS: check-no-keys: ALL PASS (1 workdir(s), 1 checked)
rc=0
===== sdimage-xo4 (beetx-v01-xo4.img) =====
PASS: …/beetx-v01-xo4.img: partition@8192 traces to …/boot.vfat
PASS: …/beetx-v01-xo4.img: partition@270336 traces to …/xo-home.ext4
PASS: …/beetx-v01-xo4.img: partition@794624 traces to …/input/xo4-rootfs.ext4
PASS: check-no-keys: ALL PASS (1 workdir(s), 1 checked)
rc=0
```

(Paths abbreviated to `…` for the work-dir prefix; full paths in the smarty log.)

## Mirror sync

Per the bundle SOP (smarty cannot auth to github): bundle `x-fe54c7c.bundle` created on
the Pi (sha256 `1c0646de25365d3b…`), piped over ssh (scp is blocked), sha equal on both
ends, mirror `~/Build/Apps/xweetx` pulled ca7e691 → `fe54c7c` (clean fast-forward,
mirror was clean by design). `tools/check-no-keys.sh` sha256 verified equal on both ends
after sync. Bundle left in `~/.hermes/cache/scratch/` (rm blocked in cron mode; harmless).

## Scope notes / limitations (carried in the tool header)

- A private key hidden OUTSIDE the scanned trees (e.g. `/usr/bin/id_rsa`) is not
  detected; the task names root/.ssh + id_* material, which lives in the scanned
  locations. The tree sweep covers the boot inputs exactly.
- Build-time runs skip the vfat scan (boot.vfat does not exist pre-genimage); the boot
  TREE is swept instead, which is where `sshkeys.pub` would enter the image. Post-hoc
  runs (preserved dirs, as here) scan the actual boot.vfat.
- The ext4 walk is depth-bounded by design (speed); a key file deeper than the bounds
  under a scanned tree would be missed. Bounds chosen to cover every location the task
  and S49sshkeys use.

## Card state

None — this task touched no card, no lock, no XO. Read-only against smarty's preserved
dirs only.
