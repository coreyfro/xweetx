# N54 — TurtleBlocks Python-3.14 fix: on-card proof, respin, gate, release re-cut (2026-12-23)

Ruling: A-224 (fix, ordered before the rest of K31; fallback B not needed). Patch: A-225
(`package/sugar-activity-turtleart/0002-…ast.Constant….patch` beside the package). Result:
**new v0.1 candidate `sdimage-v02chat-60f43006`, gate PASS vs `651d816f`, release files re-cut
into `output/release-v0.1-n54/`.** All work autonomous (cron); no owner action needed until the
hand test.

## 1. The bug and the fix (recap)

TurtleBlocks launched but ran no program on our image: `tatatype.py:128` used `ast.Num`, removed
in Python 3.12; the image ships Python 3.14 → `AttributeError` on every block press. Upstream has
the same bug (A-224). The fix converts the removed node classes to `ast.Constant` in three files
(`TurtleArt/tatype.py`, `TurtleArt/taprimitive.py`, `TurtleArt/util/codegen.py`). Proven at the
native level 7/7 (A-224: original fails 6), then **proven on .152 first** (cron-0200): patched
bundle on the live card, zero tracebacks x5 runs, `000-k31` full circle drawn, card restored
hash-verified afterwards.

## 2. First build (`eeae5550`) — two postcheck FAILs, diagnosed

Build launched 11:26 UTC from tree `8ab867b4` (worktree `xweetx-n54`), finished 12:07 UTC with
`IMAGE_EXIT=0` but "N54 POSTCHECK FAILURES PRESENT":

- **N37-b `LICENSES.txt missing` — REAL.** `launch-n54.sh` was copied from `launch-n53.sh` and
  inherited the same omission: the A-205 chain (`make legal-info` -> `mk-licenses-txt.sh`, which
  `launch-n37.sh` lines 61-68 carries) was never run, so the boot partition shipped without
  `LICENSES.txt`. Exactly the N53-attempt-1 failure mode (`cc877618`). The build tree was left
  intact for a re-run.
- **N54-a `built tatype.py missing or not patched` — FALSE NEGATIVE of the launcher's own glob.**
  It assumed `build/sugar-activity-turtleart*/src/TurtleArt/…`; this package has no `src/` level
  (actual: `build/sugar-activity-turtleart-v220/TurtleArt/…`). The patch WAS applied: the three
  built files are byte-identical to the on-card proof extraction (`cmp` clean), the log shows
  ">>> sugar-activity-turtleart v220 Patching", and all three files carry `ast.Constant` with zero
  non-comment `ast.Num`/`ast.Str` left.

`eeae5550` is SUPERSEDED (preserved, not deleted — cron-mode deletes are walled).

## 3. N54R re-run — ALL POSTCHECKS PASS

`~/launch-n54r.sh` (N38b shape: tree intact, image step + postchecks + preserve only; guards:
tree/rootfs.tar present, k74 sidecar tarball, no other build, >=40 GB free). Ran 12:38:58-12:42
UTC; log smarty `build-logs/n54r-v02chat-20261223T123858Z.log`:

- `make legal-info` exit 0 (306 packages collected; fast — sources already staged by the build);
  `LICENSES.txt` generated: **16,468 bytes** (same size as the N53 one).
- Image step exit 0 -> **`sdimage-v02chat-60f43006`**, image sha256
  `60f43006dc0ec7d69d62d5d921dd455df2d9fc6012834e32ce026f0b27ceb726`, 2,017,460,224 bytes.
- Postchecks, all OK: B1 boot inputs incl. `LICENSES.txt`; B2 `LICENSES.txt` inside `boot.vfat`
  (checked the N53r way — it rides the BOOT partition, not `$O/target`); `bzalt` == k74 tar
  `37e6244b…`; k618 == release bzImage `3ef2abdd…`; FIRST_CLASS "618 74"; k74 module tree
  content-verified (A-191 §2); N53-b mute present in `sound.pyc`; N54-a2 (corrected glob) patched
  built TB; **N54-c: the three built files byte-identical to the on-card proof extraction**;
  SHA256SUMS verify.

## 4. TASKS gate vs `651d816f` — PASS

Method = the proven N53 shape (`n53-diff-34a.sh` + `n53classify3.sh`): debugfs `rdump` both
rootfs, `diff -rq`, pyc diffs classified by stripping the 16-byte header (magic+flags+mtime+size)
and comparing bodies. Artifacts: smarty `/tmp/n54gate/` (rootfs-diff.txt, code-differs.txt,
nonpyc-differs.txt) + `~/n54gate-stdout.log`.

- Entries: old 11,046 / new 11,046 (`find | wc -l`, dirs included).
- **"Files differ" 326 / "Only in" 0** — nothing added or deleted anywhere in the rootfs.
- **Code deltas = EXACTLY the expected set:** the three 0002-patched `.py` files
  (`TurtleArt/tatype.py`, `taprimitive.py`, `util/codegen.py`) + their three recompiled
  `__pycache__/*.cpython-314.pyc`. Zero unexpected pyc code-diffs; zero code-extension files
  outside the TB bundle.
- Everything else is a recorded rebuild-noise bucket: busybox rebuild bytes (same 750,792 B,
  same v1.37.0) seen through identical applet symlinks (~270 entries), 10 `.so` build-date
  diffs (libabiword/libcrypto/libpython3.14 x2 arches), `etc/shadow` re-salt (1), regenerated
  caches, header-only pyc, and activity-bundle dotfile metadata — `.applied_patches_list` now
  records 0002 (and shows the n53->n54 worktree path) + 4 `.files-list*.before` bookkeeping files
  per patched activity. Not code; the 0001 clipboard patch already shipped in `651d816f` (verified
  via `git show f2bc20a:package/sugar-activity-turtleart/`), so it is not part of this delta.
- Gate-script housekeeping (guards fixed, never removed): run 1 miscounted bundle dotfile
  metadata as code diffs; run 2 had a case-sensitive exclusion (`grep -v turtleblocks.activity`
  vs the real `TurtleBlocks.activity`); final verdict logic counts only non-dotfile code paths
  and cross-checks code extensions outside the bundle. Verdict PASS 12:50 UTC.

## 5. N51 re-cut — `release-v0.1-n54/`

`~/n54recut.sh` (n53recut.sh shape), ran 12:51:29-12:52:50 UTC; log smarty
`build-logs/n54recut-20261223.log`. Identities: image `60f43006…`, source commit
`8ab867b446d73373c6fb2730fc603582627b26d6`.

| File | sha256 | size |
|---|---|---|
| `xweetx-v0.1-xo1-sd.img.xz` | `e36c2ba169ba0aa9af64f2fe538d0d207e0b389cf29ef7423f044aa1d32399d4` | 84,987,952 B |
| `xweetx-v0.1-source.tar` | `f2a6b125daf9e9febd4b4c413e2a209ea7f8ad2c509f0c1bdd77dea72ac20ec2` | 1,981,399,040 B |
| `sbom.json` | `55dc228cf1db8165b186d5c05ab5dc28e6ef67df49a730b9676b5a8e3cd28302` | 37,127 B |

Verification suite, all green: `sha256sum -c` 3/3 OK; **`xz -dc` round-trip == `60f43006…`
byte-exact (§6b)**; source.tar 2,584 entries / 0 exclusion leaks (`workshop/reports/`, `workshop/history/`);
test extract: repo scripts + **the 0002 patch file** + `manifest.csv` + notes PRESENT, extracts
clean; extracted-copy `legal-info.sha256 -c` PASS; sbom parses: 188 packages / 0 null source
hashes / identities `60f43006…` + `8ab867b4…`; GPL rows 91 (package set unchanged vs N53 — the
only tree delta is one patch FILE, not a package). `SHA256SUMS` UNSIGNED per A-206/A-219.
`release-v0.1-n53/` received its SUPERSEDED marker (kept; nothing deleted anywhere).

## 6. What ships / what's next

- **Shippable set: smarty `output/release-v0.1-n54/`** (upload-ready when the owner is; nothing
  uploaded). The hand-test card may be written from the release `.img.xz` or directly from the
  preserved image `output/sdimage-v02chat-60f43006/beetx-v02chat-xo1.img` (byte-identical, §5).
- Docs refreshed (D79/D87 identity pass): RELEASE-v0.1.md, RELEASE-NOTES-v0.1.md,
  release/v0.1-RELEASE-PAGE.md, HANDTEST-v0.1.md, OWNER-TODO.md, STATUS.md, TASKS.md N54 -> done.
- Next per A-224 ordering: K31 leg (b) Home-first-paint x3 (armed reboots on .152), then the
  depth-24 phase (remove `30-depth16.conf`, verify), report to `workshop/reports/k31-depth16-2026-12-23.md`.
  The VM grow proof stays waived (A-223): rootfs identical apart from the TB files.
