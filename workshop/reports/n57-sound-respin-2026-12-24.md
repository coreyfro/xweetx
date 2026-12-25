# N57 — sound-at-boot respin: v0.1 final candidate

**N57 DONE — `output/release-v0.1-n57/` is the final v0.1 set.** Image
`c3031f8fa7d14eb82d5075e5e6e169a1d3025abd9106039fb3baa8977a52c8c9`, source commit
`46b310791fbf9a39ff0b2f613c5a2b9bb7fb3603`. Finished 2026-12-24 01:32 PST — nearly
eleven hours ahead of the 12:00 PST image freeze (A-235).

Authorization: A-234 §4 (promote `S40xo-mixer` iff K37 proves booted-silent +
stock-values-sound — K37 proved both, `workshop/reports/k37-acoustic-loopback-2026-12-24.md`) and
A-235 §1 ("Tonight: K37, then N57 only if K37 says so"). K37 said so.

## What changed vs the c53efd97 candidate (N56)

ONE file added to the rootfs: `/etc/init.d/S40xo-mixer` (mode 0100755) — the five stock
AC'97 mixer csets (PCM Playback Volume 28,28 / PCM Playback Switch on,on / Master Mono
Playback Volume 17 / Master Mono Playback Switch on / External Amplifier on), guarded on
`cs5535audio` + amixer presence, idempotent, runs at boot before Sugar (between S36 and
S49; the Sugar session is S90). Promoted from `board/common/staged/` verbatim
(sha256 `0e5a851899ca17188d783a79b5863c7ef31013a2ff62718f51397e6cc8f1b7f1` at every
checkpoint: Pi tree, mirror, worktree, target tree, image rootfs, .118 card). Nothing
else in the tree changed: no package, patch, config, or existing-script delta
(+ docs/status/report commits only).

## Build (smarty, incremental per A-232)

- Mirror synced first: git bundle `634699541d43f537…` → mirror fast-forwarded to
  `46b31079`; S40xo-mixer sha verified identical both ends before the worktree.
- Worktree `~/Build/Apps/xweetx-n57` @ `46b31079`, clean.
- Launcher `~/launch-n57.sh` (sha `50e1c4cf…`): guards 1a–4 + idle verdict all green
  (52 GB RAM available, no model-server process — A-233: model back on luthic; smarty
  free). `DEDICATED=1 tools/build.sh v02chat`, FRESH unset, tree `output/xo1-v02chat`
  reused. **BUILD_EXIT=0**; log
  `build-logs/n57-v02chat-20261224T091937Z.log` (09:19:37 UTC → image step done minutes
  later; target-finalize is .PHONY so the overlay applied without any package rebuild).
- Postchecks: **ALL PASS** — including PRE-N57-a (target tree carries the script, sha +
  mode), N57-a (image rootfs carries it; content grep), and the N56 legs (depth16 conf,
  os-release, module tree, FIRST_CLASS, kernel identities, SHA256SUMS). Two harness
  corrections recorded honestly in the log: the first N57-a2 grepped stat output for
  `0100755`, a shape that only `ls -l` prints (stat prints `Mode:  0755`); and the
  recheck's `echo "$(...)"` capture padded bytes for a sha compare. Authoritative
  proofs: `debugfs dump` + `cmp` → **BYTE-IDENTICAL** to the tree copy; `ls -l` →
  `100755`; `stat` → Inode 188, Mode 0755, root-owned, 1105 bytes.
- Preserved: `output/sdimage-v02chat-c3031f8f/` (image sha `c3031f8f…`).

## Gate vs c53efd97 (the TASKS gate): PASS

`~/n57-gate.sh sdimage-v02chat-c3031f8f` (rdump + diff -rq + pyc header-strip, the
N53/N54/N56 method): entries old=11046 new=11047; **Only-in = exactly 1:
`etc/init.d/S40xo-mixer`**, byte-identical to the tree copy (`cmp` clean); **zero pyc
code-diffs**; the single non-pyc differ is `etc/shadow`, proven a pure re-salt
(usernames + all non-hash fields identical); boot partition cross-check: k618.xo1,
bzalt.xo1, k74.xo1, olpc.fth all **byte-identical** to c53efd97's (kernels untouched).
Evidence: smarty `/tmp/n57gate/rootfs-diff.txt` + gate stdout (09:23:58 UTC).

## Hardware proof on .118 (the N57 row's card leg)

The delta is one init script, so — as K36 did with the depth conf — the script was
copied onto the owner's card instead of re-writing it (lock `cron-0130` taken for the
window, released after; sha verified both ends, mode 755):

1. Clean boot (boot_id `97c56d3a-cbab-4285-b877-fa8355a077f9`): the mixer comes up
   **PCM on,on / 28,28 — Master Mono on / 17 — External Amplifier on**, Master 25,25
   (Sugar's restore on top), jarabe running. Nothing else sets PCM (K36 proved it stays
   off,off across clean boots), so this state IS the init script running at boot.
2. K37 acoustic loopback, twice, same stimulus as K37: tail RMS (t≥2 s) **1426 / 1425**
   — inside/at the edge of the K37 stock-value band (1428–1431), ~30× the silence floor
   (~46). The shipped fix makes sound through the card's own speaker, measured by its
   own microphone.
3. Card left WITH the script installed (it behaves exactly like the n57 image now —
   useful for the owner's own listen-if-wanted check); everything else unchanged;
   /tmp test files die with the next reboot; lock released, lock free.

Evidence: `workshop/reports/n57-evidence-2026-12-24/` (v1/v2 WAVs, boot mixer state).

## Release re-cut (N51 method) + rehearsal (A-235 §3, done early)

`~/n57recut.sh` (sha `640b9f03…`), log `build-logs/n57-recut-20261224T09*.log`:

| file | bytes | sha256 |
|---|---|---|
| `xweetx-v0.1-xo1-sd.img.xz` | 84,990,236 | `21f14ad9f317b043ded83249de3daee8add822ee8fd1d4e48e98bc0efd21def4` |
| `xweetx-v0.1-source.tar` | 1,981,480,960 | `50349fb65a525e6f9ac314eb2632efabd27b7186f60fc142f679462a05154f76` |
| `sbom.json` | 37,127 | `8825c2a63510f31d75159ddad2c21edfb471d8552a664e522dcb49571b2b28e5` |
| `SHA256SUMS` (unsigned, covers the three) | 257 | — |

Verification suite all green: `sha256sum -c` 3/3; **xz round-trip == `c3031f8f…`
byte-exact**; tar 2,589 entries, 0 exclusion leaks (workshop/reports/, workshop/history/ out), test
extract carries the repo scripts + the 0002 patch + the depth16 post-build + the staged
S40xo-mixer + manifest.csv + notes; `legal-info.sha256 -c` PASS from the extracted copy;
sbom 188 packages / 91 GPL rows / 0 null source hashes, identities correct.
`release-v0.1-n56/` marked SUPERSEDED (marker added, nothing deleted — A-107).

**Independent re-verify (the A-235 §3 rehearsal, run at cut time rather than in the
afternoon):** 01:32:54 PST on smarty — `sha256sum -c` 3/3 OK again; `xz -dc | sha256sum`
== `c3031f8f…` again. Upload list written: `workshop/reports/v0.1-upload-list.md`. **Nothing is
uploaded or posted by agents** (A-235 §3); the owner does the GitHub release repo +
uploads per A-220.

## Docs refreshed (identity lines + the sound story)

- `workshop/RELEASE-v0.1.md` (D79): Refreshed-N57 paragraph + §1 identity table → n57/c3031f8f.
- `workshop/RELEASE-NOTES-v0.1.md` (D87): Refreshed line + candidate identities + verify path.
- `docs/HANDTEST-v0.1.md`: card identity → n57; line 7a re-aimed (K37: n56 measured silent
  at boot; on n57 the boot script sets the stock values, so 7a passes by design).
- `workshop/OWNER-TODO.md` §1 + `workshop/STATUS.md`: the A-235 §2 **"For the owner"** block —
  final folder, img.xz sha256, the one dd line — and the morning-fallback ear test
  answered (not needed; K37 measured it objectively).
- `docs/release/v0.1-RELEASE-PAGE.md` + `v0.1-ANNOUNCEMENT.md` (A-235 §4): identities →
  n57; the sound claim unblocked (K37 passed) — one modest sentence each, owner trims at will.
- `workshop/TASKS.md`: N57 → done.

## Identities (one place)

- Release folder (smarty): `~/Build/Apps/buildroot/output/release-v0.1-n57/`
- Image: `beetx-v02chat-xo1.img` sha256 `c3031f8fa7d14eb82d5075e5e6e169a1d3025abd9106039fb3baa8977a52c8c9`
  (preserved `output/sdimage-v02chat-c3031f8f/`)
- Source commit: `46b310791fbf9a39ff0b2f613c5a2b9bb7fb3603` (main; pushed to origin)
- Kernels: UNCHANGED — 6.18.70-olpcmodern first-class + 7.4.0-olpcmodern-k74 alt, boot
  partition byte-identical to c53efd97's; FIRST_CLASS "618 74".
- Superseded, kept: `release-v0.1-n56/` (c53efd97), `release-v0.1-n54/` (60f43006), n53, v0.1/.

## Freeze note (A-235)

The image is FINAL as of 01:32 PST 2026-12-24, ~10.5 h before the 12:00 PST freeze. Any
later finding becomes a known-issue line in the release notes, not a respin. The
remaining scheduled steps are owner-side: create the public releases repo, upload the
four files (+ SHA256SUMS), write the hand-test card from `release-v0.1-n57/`, run the
hand test (line 7a now exercises the sound fix), post 12-25.