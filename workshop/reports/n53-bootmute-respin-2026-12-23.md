# N53 — boot-mute respin, gate, and N51 re-cut (2026-12-23)

Run: cron-0000 (build + gate, 2026-12-23 ~00:00–01:20 PST) · cron-0200 (this report; re-cut
verified end-to-end, D79/D87 identity refresh applied). Sources: smarty
`~/Build/Apps/build-logs/n53recut-20261223.log`, `~/launch-n53.sh`, `~/launch-n53r.sh`,
`~/n53recut.sh`; `.152` card state; repo gate classification logs on smarty
(`/tmp/n53classify3.log`, `/tmp/n53diff34a/code-differs.txt`).

## 1. What and why

A-222 (owner daily card): every boot came up **muted** — Sugar restores volume but never the mute
switch, and nothing in-image restores ALSA state. Fix:
`patches/global/sugar3/0013-Restore-the-mute-switch-with-the-volume-so-the-XO-does-not-boot-silent.patch`
(native test `tools/qol/test-mute-restore.py`: 5/5 PASS, the original fails 3). N53 = fresh
dedicated build, the N37 way, from main at/after `3cc2cb1`.

## 2. Build (cron-0000)

- First respin `cc877618`: ALL postchecks green EXCEPT one — `N37-b LICENSES.txt missing/trivial`.
  Cause: `launch-n53.sh` omitted the A-205 legal-info chain (`make legal-info` →
  `mk-licenses-txt.sh`) that `launch-n37.sh` carries (lines 61–68). **Caught by the postcheck, as
  designed.**
- Fix-rerun `~/launch-n53r.sh` (image-step-only, N38b pattern; build tree untouched; no deletes):
  legal-info regenerated **from the N53 tree**, `LICENSES.txt` (16,468 B) staged into boot.vfat,
  ALL postchecks green.
- **Candidate preserved: `output/sdimage-v02chat-651d816f/`** —
  `beetx-v02chat-xo1.img`, sha256 `651d816f7a2f55f7b304f341bffba9f51db1ca95d4fed8180b737add0d4985ce`,
  2,017,460,224 B. Its rootfs is BYTE-IDENTICAL to `cc877618` (rdump + diff: 0 differ / 0 only-in);
  the only delta between the two candidates is the boot-partition LICENSES.txt.
- Mute postchecks (N53-a/a2/b) pass in both candidates.
- Provenance check (cron-0200): `output/xo1-v02chat/legal-info/manifest.csv` + `LICENSES.txt`
  both dated 2026-12-23 00:07 (the N53R run) — the re-cut's legal-info is the N53 tree's, confirmed.

## 3. Gate vs `34a8f259` (TASKS: "diff must be sound.py(c) + identity files only") — PASS

rdump both rootfs, `diff -rq` → **2,535 "Files differ", 0 "Only in"** (both trees 7,665 files).
Fully bucketed:

| Bucket | Count | Meaning |
|---|---|---|
| pyc differing in CODE | **4 — all `jarabe/model/sound.pyc`** (site-packages + `__pycache__` + lib32 mirror ×2) | **the 0013 mute fix — the intended change** |
| pyc header-only | 2,216 | embedded source mtime from the FRESH rebuild; code bodies verified identical by offset-17 sha |
| non-pyc | 315 | ~300 busybox applet symlinks (targets identical `-> busybox`; BusyBox v1.37.0 byte-different but functionally identical, same 750,792 B) + `etc/shadow` re-salt + regenerated glib/gtk/mime/icon caches + linuxrc |

Tree-diff `f397c54e..64796b92`: ZERO changes under `package/configs/board/external` — only the
sugar3 patches (0013 global; 0014 battery is v0.2-only and NOT in this image, consistent with
A-222). Kernels byte-identical to N37 (k618 `9673e7ca…`, bzalt==k74 `37e6244b…`).

**Verdict: the only code change in the release candidate is the A-222 boot-mute fix.**

VM grow proof: WAIVED per A-223 — the rootfs is identical apart from `sound.pyc`, so the N37
first-boot /home-grow proof (A-213 §4) stands for this image.

## 4. N51 re-cut (smarty `~/n53recut.sh`, log `n53recut-20261223.log`, RECUT_EXIT=0)

New release dir **`output/release-v0.1-n53/`**; old `release-v0.1/` marked SUPERSEDED (marker
inside; kept — cron-mode deletes are walled). Nothing uploaded.

| Artifact | sha256 | Size |
|---|---|---|
| `xweetx-v0.1-xo1-sd.img.xz` | `aaa7ea368bcf29b97ba78a390bb392599362509da664271272fa1b53f42426d3` | 84,991,524 B |
| `xweetx-v0.1-source.tar` | `3f0856a6ad82f19f93132593111dc3daf730fe68605bb933ed29236bdb3db5cd` | 1,981,378,560 B |
| `sbom.json` | `39e3463a7b76fc179bfcb953fa372be69cba076347559b217d7bd19db2130f4c` | 37,127 B |
| `SHA256SUMS` | unsigned over the three (A-206/A-219: publish as is) | — |

Source bundle: repo nested at **`xweetx-64796b92/`** (release commit `64796b9299b58644899e0f43bddaaaf3fe4ae682`)
minus workshop/reports/ + workshop/history/, plus the N53-tree legal-info.

### Verification suite (all in the re-cut log; cron-0200 re-confirmed the inputs)

- **(§6a) `sha256sum -c SHA256SUMS`** → 3/3 OK.
- **(§6b) Round-trip**: `xz -dc xweetx-v0.1-xo1-sd.img.xz | sha256sum` ==
  `651d816f7a2f55f7b304f341bffba9f51db1ca95d4fed8180b737add0d4985ce` — **byte-exact**. This is
  what makes A-223 §3 work: the owner can write the hand-test card directly from the preserved
  image `sdimage-v02chat-651d816f/beetx-v02chat-xo1.img`; it is the same bytes the `.xz` yields.
- **(§6c/d/e) source.tar**: 2,581 entries, ZERO exclusion leaks (no workshop/reports/, no workshop/history/),
  test-extract passes, nested `legal-info.sha256 -c` PASS on all extracted files.
- **(§6f) sbom.json**: 188 packages, 0 null source hashes, identity fields correct; 91 GPL rows.
- GPL lines total: 91 (matches the first cut — package set unchanged, consistent with the gate).

## 5. D79/D87 identity refresh (cron-0200, applied this run)

- `workshop/RELEASE-v0.1.md` — refresh header paragraph, §1 identity table, write-source note
  (A-223 §3), §2 verify/write steps, §4 evidence table (N53 + re-cut rows; lineage rows updated).
- `workshop/RELEASE-NOTES-v0.1.md` — header comment, intro identity, release-file table, new
  "boots with sound" bullet (claims-discipline wording: native test + gate; fresh-boot listen is
  the hand test's job), write-step verify command.
- `docs/release/v0.1-RELEASE-PAGE.md` — draft-comment artifact hashes + dir.
- `docs/HANDTEST-v0.1.md` — line-30 image sha → `651d816f…`.
- `workshop/OWNER-TODO.md` — §1 hand-test bullet: respin landed, where the final hashes live, the
  A-223 §3 preserved-image write option.
- `docs/release/v0.1-ANNOUNCEMENT.md` — checked: carries no file hashes; nothing to change.

## 6. What is NOT claimed

- No fresh boot of `651d816f` has been listened to yet (the bench card still runs the pre-0013
  image; rewriting it would wipe the K31 harness state — not done, and not ordered). The mute fix
  rests on: native test 5/5 + the file-by-file gate (only code delta = sound.pyc). The owner's
  hand test is the hardware listen.
- The O14 hand test on a freshly written `651d816f` card is still **pending the owner**
  (planned 2026-12-23/24 per OWNER-TODO §1).
- Nothing uploaded anywhere; the owner signs/publishes on 12-24/25.

## 7. Open item found during K31 (separate report)

K31 leg-(f) found that TurtleBlocks cannot RUN any program on this image (`ast.Num` removed in
Python 3.12; image ships Python 3.14). Full evidence and options:
`workshop/reports/k31-legf-tb-crash-2026-12-23.md`. Ruling asked before any further action. It does not
affect the identities above (the re-cut is valid for whatever candidate ships), but if the ruling
is "fix + respin", a new candidate + re-cut + this doc's identity refresh follow.