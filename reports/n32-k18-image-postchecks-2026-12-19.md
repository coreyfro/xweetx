# N32 (K18 test flavour) — build + postchecks — 2026-12-19

Board row N32 (A-138/A-140 order: after N28). Build on smarty from branch
`n32-k18-test-flavour`; v0.1 tree (N31, two kernels) + D38 + 0012 enabled,
everything else identical. Result: **DONE, all postchecks green, rootfs scoping
diff vs 199f048b = exactly the staged changes.**

## Build

- Branch `n32-k18-test-flavour` @ `c5ef8603cfc28c1278496834101a1918695e700a`
  (sha8 `c5ef8603`), worktree smarty `~/Build/Apps/xweetx-n32`, inputs
  sha-verified both ends at launch (post-build.sh `26dc3f33…`, 0012 `fdf1fce2…`).
- Launched 22:52:21Z, FRESH DEDICATED `-j12`, launcher `~/launch-n32.sh`
  (guards: HEAD / D38 marker / 0012 / alt-kernel tarball all green).
- Log `~/Build/Apps/build-logs/n32-v02chat-k18-20261219T225221Z.log`
  (path also in `/tmp/n32-logname`).
- **Completed `exit 0` at 23:33:37Z (~41 min).** No second smarty power loss
  (uptime continuous since the 13:40 PST boot; the A-140 protocol was never
  needed). /home 204 G free at close.
- In-log probes (log lines): check-elf **568 ELF / 0 SSE / 0 half-float /
  0 3DNow! — PASS** (250323-4); import probe OK (250325); chat-stack probe OK
  gabble-0 (250326); ssl probe OK, OpenSSL 3.6.2 (250327); check-no-keys
  **ALL PASS** (250406).

## Image + preserve

- `beetx-v02chat-xo1.img` — 2,017,460,224 B
- sha256 `ed871354d317e09caf78b349646bde68f5fe53ad03796b06dd75c4cbe90b9523`
- **Preserved:** smarty `output/sdimage-k18-ed871354/` (full copy incl.
  SHA256SUMS; **renamed 2026-12-19 per A-142 §2** — dir named by the image
  sha8 `ed871354`; the old name `sdimage-k18-c5ef8603` used the tree/branch
  sha); `sha256sum -c SHA256SUMS` re-verified **OK** this run, and again
  after the rename.
- Root password: buildroot re-salted the shadow entry; perl
  `crypt("olpc", "$5$"+shipped_salt)` == shipped hash → **PASS**
  (via script file on smarty — see Corrections).

## Kernel slots vs 199f048b (input/boot/)

| file | result | evidence |
|---|---|---|
| bzalt.xo1 | byte-identical | sha256 `2a95487a…` both |
| k73d61.xo1 | byte-identical | sha256 `2a95487a…` both |
| olpc.fth | byte-identical | sha256 `10383a02…` both |
| bzimage.xo1 | same kernel, timestamp bytes only | see below |
| k618.xo1 | same kernel, timestamp bytes only | see below |

bzimage/k618: both `file(1)`-report **6.18.68-olpcmodern**, identical syssize
`0x50f20`, identical LZ4 payload `0x50a475` bytes, identical init_size
`0xa44000`, protocol 2.15; only the embedded build date differs
(`#1 Sat Dec 19 15:27:09` vs `05:09:47`). `cmp -l`: **35 bytes differ across
5,321,216 B**, all in the uncompressed boot-header version string. Fresh
recompile nondeterminism — benign. (The 73d61 alt kernel ships as the prebuilt
tarball — `alt-kernel.sha256` identical in both image dirs, `e1f6d032…` —
which is why it is byte-identical.)

## Rootfs scoping diff vs 199f048b

Method: `debugfs -R "rdump /"` on both `input/xo1-rootfs.ext4`
(1,610,612,736 B each; trees 339 MB each), then `diff -rq`, then per-file
byte classification (`~/n32-diff/classify.py`, output `classify.out`).
Result: **2550 files differ, 0 only-in-one-side** — 16 are the staged
changes, 2534 are explained nondeterministic rebuild artifacts.

### The staged changes — exactly 16 files

1. `etc/init.d/S40xorg` — **D38**: `sleep 3` dropped from the X-socket wait
   line (diff verified: `[ $? = 0 ] && sleep 3 && echo OK` → `[ $? = 0 ] &&
   echo OK`).
2. `etc/init.d/S49sshkeys` — **A-136 comment fix**: lines 4-7 → 4-8, all
   `#` comment lines (old "Root has no password…" → new "Root's password is
   the public 'olpc' (owner rule 2026-12-16…)" + the removed-authorized_keys
   clarification). No code change.
3-5. `usr/share/sugar/extensions/deviceicon/volume.py` +
   `__pycache__/volume.cpython-314.pyc` + `.opt-1.pyc` — **0012/D45**:
   `from jarabe.journal import journalactivity` moved out of module top into
   the handler (diff verified).
6-8. `usr/share/sugar/extensions/globalkey/viewsource.py` +
   `__pycache__/viewsource.cpython-314.pyc` + `.opt-1.pyc` — **0012/D45**:
   `from jarabe.view.viewsource import setup_view_source` moved into the key
   handler (diff verified).
9-12. `jarabe/main.pyc` × {`usr/lib`, `usr/lib32`} × {plain,
   `__pycache__/main.cpython-314.pyc`} — **0012** `src/jarabe/main.py`
   change (size +21 B).
13-16. `jarabe/view/keyhandler.pyc` × same four locations — **0012**
   `src/jarabe/view/keyhandler.py` change (size +1 B).

The 0012 patch touches exactly these four sources
(`volume.py`, `viewsource.py`, `main.py`, `keyhandler.py` — confirmed from
the patch file on the branch); the image ships jarabe as .pyc and extensions
as .py, so the shipped diff set matches 1:1.

### Explained rebuild noise — 2534 files

| category | count | explanation | evidence |
|---|---|---|---|
| `.pyc` header-only diffs | 2208 | source-mtime field (bytes 8-10) differs; sources re-extracted with fresh mtimes | sample `abc.pyc`: 3 bytes, max offset 10 ≤ 15 |
| busybox applets (incl. `usr/bin/[`, `[[`) | 275 | one embedded build-date string in the version banner: `BusyBox v1.37.0 (2026-12-19 04:52:59 PST)` → `(… 15:10:26 PST)` | full `strings` diff: exactly one line differs |
| activity `.files-list*.before` backups | 36 | format `mtime:inode:mode:f:size,path`; inode numbers differ (fresh ext4 mkfs); mtime/path/size identical | sample Calculate `.files-list-staging.before`: first diff byte 23 = inode field |
| `.so` libs (libabiword-3.0, libcrypto{,.so.3}, libpython3.14{,.so.1.0} × lib/lib32) | 10 | embedded build-time string; libcrypto.so.3 = 6 bytes (time part of `Sat Dec 19 12:48:07` vs `23:05:35 2026 UTC`) | od dump around offset 3143860 |
| `etc/shadow` | 1 | root line re-salted: `$5$` + new random salt, same password | crypt verify PASS (above) |
| activity `.applied_patches_list` (Calculate, Memorize, Terminal, TurtleBlocks) | 4 | build-dir path only: `/…/Apps/xweetx/…` → `/…/Apps/xweetx-n32/…` (worktree); same patch filenames | diff verified |

Note: the `.before` backups and the single global staging list are identical
*within* each image (one md5 across all 9 activities in both) — a pre-existing
packaging quirk, present in 199f048b too, not introduced by N32.

### Verdict

**The N32 rootfs differs from 199f048b by exactly D38 + 0012 + the A-136
S49sshkeys comment** (plus fully explained nondeterministic rebuild
artifacts). N32 = the K18 test flavour as specified. **O18 unblocked**: the
owner can write the K18 card from `output/sdimage-k18-ed871354/`
(renamed per A-142 §2; old name `sdimage-k18-c5ef8603`) whenever
convenient.

## Evidence locations (smarty)

- `~/n32-diff/filediff.txt` — raw `diff -rq` (2550 lines)
- `~/n32-diff/classify.out` — per-file classification (this report's tables)
- `~/n32-diff/verify.sh` — shadow crypt verify + busybox strings diff
- rdump trees (`~/n32-diff/{old,new}`, 339 MB each) deleted after
  classification — reproducible from the images in ~2 min with the same
  debugfs command.

## Corrections / lessons recorded

1. **debugfs location**: buildroot's debugfs is at
   `output/xo1-v02chat/host/sbin/debugfs` (per-target host dir). The earlier
   status note ("output/host/sbin/debugfs") is wrong for this layout; the
   first diff attempt rc=127 on the wrong path and was relaunched.
2. **Verify through script files, not nested-quoting one-liners**: the first
   shadow-crypt check ran as a doubly-quoted one-liner over ssh and returned
   a false FAIL; the identical check via a script file passed. Reinforces the
   N28/A-137 lesson (verify bytes from source, through files).