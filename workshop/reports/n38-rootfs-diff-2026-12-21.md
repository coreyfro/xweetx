# N38 rootfs diff — rehearsal image vs the v0.1 candidate (199f048b)

**Date:** 2026-12-21 (cron-1000) · **Branch:** `n37-rehearsal` @ `a0d2888` · **Host:** smarty
**Companion to:** `workshop/reports/n38-rehearsal-2026-12-21.md` (VM-proof leg still open — see §5).

## 0. What this is

A-176 (2026-12-21) closed N38's 73d61-default trap in the tree and asked for the image
step to be re-run post-image, then to continue N38's **VM proof** and **rootfs diff**.
This document is the rootfs-diff leg, regenerated on the FINAL rehearsal rootfs and fully
triaged. The earlier raw outputs (`~/n38/rootfs-diff.txt`, `rootfs-diff-img.txt`,
`differ-paths.txt`, 08:05–08:07) **predated build #2** — they dumped build #1's rootfs —
and are superseded by this run.

## 1. Inputs (both sides rdumped fresh, self-contained)

| side | source ext4 | rdump dir |
|---|---|---|
| reference (v0.1 candidate, N31) | `output/sdimage-v02chat-199f048b/input/xo1-rootfs.ext4` | `~/n38/rootfs-ref-c/` |
| rehearsal (this build) | `output/sdimage-v02chat-659b96a3-REHEARSAL/input/xo1-rootfs.ext4` (build #2 rootfs **+ k74 module injection**; the image step does not touch `$O/images`) | `~/n38/rootfs-n38c/` |

Both are the *shipped-style* rootfs (second-kernel module tree already injected), so the
comparison is apples-to-apples. Method: `debugfs -R "rdump /"` on each, then `diff -rq`.
Scripts: `~/n38/rootfs-diff-n38c.sh`, `triage{,2,3,4,5,6}-n38c.sh`. Raw output:
`~/n38/rootfs-diff-n38c.txt`; path list `~/n38/differ-paths-n38c.txt` (2550 paths);
`pyc-real-n38c.txt` (the 4 content-real .pyc).

## 2. Headline

**2550 `Files ... differ` + 9 `Only in` lines. Every one is accounted for — zero
unexplained.** Split: 2220 `.pyc` (2216 header-only noise + 4 real), ~283 BusyBox
applet hardlinks, 10 rebuilt `.so` (timestamp strings), 36 activity-packaging metadata
files, 5 `etc/` config/secret files, 1 `linuxrc`. Below, each bucket with its cause.

## 3. Intended content changes (the ones that SHOULD differ)

| path(s) | change | source |
|---|---|---|
| `etc/xo-kernel.conf` | `FIRST_CLASS="618 73d61"` → `"618 74"` (+ 4-line N38 rehearsal comment) | N38 prep `add0d56` (A-174) |
| `etc/default/xweetx-session`, `usr/bin/xweetx-session` | `X_WAIT` 90→60, added `X_POLL`/`X_PROBE_TIMEOUT`, real X-client probe loop (wait for X to ANSWER, not just for the socket) | D76 / A-166 §5 |
| `etc/init.d/S49sshkeys` | comment-only rewrite (root-password + sshkeys.pub wording) | architect A-136 §2(1) |
| `bin/busybox` + **all applet hardlinks** (`bin/*`, `sbin/*`, `usr/bin/*`, `usr/sbin/*`, ~273 paths) and `linuxrc`→`bin/busybox` | BusyBox binary grew (tar-compression fragment); every applet is a hardlink to it, so each "differs" | N36 / A-175 fragment |
| `usr/lib{,32}/.../jarabe/journal/misc.pyc` (+ `__pycache__`, ×2 arch = 4 files) | real bytecode change in `journal/misc` — sugar3 source that landed on main between the 199f048b build (N31, 2026-12-19) and this rehearsal | sugar3 commits on main |
| `Only in` module trees | `/lib{,32}/modules/6.18.68-olpcmodern` → `6.18.70-olpcmodern` (pin bump) and `7.3.9-olpcmodern-k73d61` → `7.4.0-olpcmodern-k74` (alt-kernel swap) | N38 prep `add0d56` + N33 k74 |
| `Only in usr/bin` | `bzip2` (new applet from the fragment) | A-175 fragment |

The 4 real `.pyc` were isolated by comparing each differing `.pyc`'s tail from byte 17
(skipping the 16-byte magic/flags/mtime/size header): 2216 of 2220 are byte-identical
after the header; only `jarabe/journal/misc.pyc` differs in body.

## 4. Rebuild noise (differ for benign, expected reasons — NOT regressions)

| bucket | count | cause (verified) |
|---|---|---|
| `.pyc` header-only | 2216 | `.pyc` header embeds source mtime/size; both trees were freshly checked out at different times. Tails identical (see §3). |
| `.so` (`libcrypto`, `libpython3.14`, `libabiword`, ×2 arch = 10 paths) | 10 | identical size; differ only in the embedded build-date string. e.g. `libcrypto.so.3` differs in **exactly 10 bytes**: `built on: Sat Dec 19 12:48:07 2026` → `built on: Mon Dec 21 16:57:39 2026`. Recompiled + re-stamped. |
| `etc/shadow` | 1 | root hash re-salted each build (`$5$Xgw3ho5P$…` → `$5$SqeQJEQTs…`); same `olpc` password (N28 verified the crypt matches), new salt. |
| activity `.files-list-{before,host,images,staging}.before` + `.applied_patches_list` (9 activities) | 36 | packaging metadata: inode numbers, mtimes, build path (`.../Apps/xweetx` → `.../Apps/xweetx-n38`), and the `6.18.68→6.18.70` module-tree rename all change. Path sets match modulo the module rename (+1 crypto module in .70); `bzImage` size/mtime track the kernel rebuild. |

## 5. Verdict + what remains

The rehearsal rootfs contains **exactly the intended changes** over the v0.1 candidate —
FIRST_CLASS 74, D76 session wait, the BusyBox tar fragment, the 6.18.70/k74 kernel swap —
plus explained rebuild noise. No stray or unexpected content.

**Remaining N38 leg (not this run): VM proof.** Boot BOTH kernels from the preserved image
bytes (`sdimage-v02chat-659b96a3-REHEARSAL`): the 6.18.70 release (`k618`/`bzImage`) must
reach Home on the 618 side, and the k74 alt (`bzalt`) must boot; run the A-175 IN-GUEST tar
suite in each (guest is the authority). The stale `n38-vm-618` QEMU (pid 738580, port 2233,
booted from a *variant* kernel `~/n38/kernels/var-618-70-vm.xo1`, not the shipped bytes) can
be reused for the 618 side or stopped per harness policy; the D74 tenant (pid 976727, port
2231) must stay untouched.