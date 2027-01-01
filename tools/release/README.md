# tools/release — the release-cutting scripts for v0.1

Committed per architect note A-242 / board task W2(a), 2026-12-24. These scripts
lived only in smarty's home (`~/n51-*.sh`, `~/n54-sbom.py`, `~/n57-*`); they cut
the v0.1 release bundles and gate the candidate image. Pulled from smarty
2026-12-24, **cleaned**: host-specific paths replaced by `XW_*` environment
variables (below); logic, order, checks and release identities unchanged — each
file's header records its as-run values. The originals in smarty's home are
untouched. Verified by `bash -n` / `py_compile` and diff review against the
originals (only path/identity-parameterisation lines differ).

## The lineage (what produced the shipped v0.1)

| era | image sha256 (16) | source commit | release dir | scripts |
|---|---|---|---|---|
| N51 first cut (2026-12-22, cron-1930) | `34a8f259cbe4…` | `66d3da3a…` | `output/release-v0.1/` | n51-compress, n51-sbom, n51-staging2, n51-sums, n51-verify |
| N54 (superseded candidate) | `60f43006dc0e…` | `8ab867b4…` | `output/release-v0.1-n54/` | n54-sbom.py (n51-sbom.py with ssed identities) |
| **N57 final — THE v0.1 (2026-12-24, A-234 §4 sound-at-boot respin)** | **`c3031f8fa7d1…`** | **`46b310791fbf…`** | `output/release-v0.1-n57/` (PRESERVED — never overwrite) | n57-gate (pre-cut gate) → n57recut (compress + sbom + notes + source tar + SHA256SUMS + verification suite 6a–6g + SUPERSEDED marker) |

On 2026-12-24 the history was rewritten to remove a personal email address, so every commit has a new id, and the ids in
these scripts were updated to match. The v0.1 image was built when `46b3107` was still called `1b5cb11`; the files are the
same except for that address. On 2026-12-30 it was rewritten once more (private addresses in two reports): v0.1 is now
`0ad8c4e`, v0.1.1 `00060bf`. On 2026-12-31 for the third time (a login name): v0.1 is now `b6c2c18`, v0.1.1
`06f3026`. The scripts keep the ids that are in the released files.

The sbom generator is a sed lineage: `n51-sbom.py` →(identities ssed)→
`n54-sbom.py` →(identities ssed by n57recut step 2)→ `n57-sbom.py`. All three
are committed: the n54 one is n57recut's template, the n57 one is the
as-generated record of what produced the shipped `sbom.json`.

## Files

| file | role |
|---|---|
| `n51-compress.sh` | preserved image dir → integrity check → copy as `xweetx-v0.1-xo1-sd.img` → `xz -9 -T0` → sha256 logs |
| `n51-sbom.py` | `sbom.json` from legal-info `manifest.csv` + `legal-info.sha256` (N51 identities) |
| `n51-staging2.sh` | `git archive <commit>` excluding `reports/` + `docs/history/` → leak check → + legal-info + notes → `xweetx-v0.1-source.tar` |
| `n51-sums.sh` | unsigned `SHA256SUMS` over the three release files (A-206/A-219: the owner has no signing key; publish as-is) |
| `n51-verify.sh` | 9-step verification suite (sums, xz round-trip, tar structure + leak scan, test extract, legal-info checksums, sbom parse, GPL rows) |
| `n54-sbom.py` | N54-identity sbom template (the sed source n57recut consumes) |
| `n57-gate.sh` | pre-cut gate: rootfs of a new preserved dir vs `sdimage-v02chat-c53efd97` must differ ONLY in `etc/init.d/S40xo-mixer` ADDED (byte-identical to tree copy); pyc diffs header-stripped; `etc/shadow` pure-re-salt proof; boot identities cross-checked. Usage: `sh n57-gate.sh <sdimage-v02chat-xxxxxxxx>` |
| `n57recut.sh` | THE final re-cut (runs only after n57-gate PASS): steps 0–7 as above. **Writes to `XW_REL_DIR` — point it at a scratch dir when rehearsing; the preserved `release-v0.1-n57/` must never be overwritten.** |
| `stage-publish.sh` | copies the frozen set to a new folder and adds the 7.4 kernel's and Buildroot's source archives, all hash-checked (A-252): what the owner uploads |
| `recut-source.sh` | remakes the source archive and `sbom.json` after the history rewrite of 2026-12-24 (A-254); every other file is copied unchanged |
| `clean-source-tar.py` | takes a login name out of a finished source archive and makes a new `SHA256SUMS`; everything else stays as it is, and it compares both archives file by file (2026-12-31) |
| `swap-source.py` | puts that source file and its `SHA256SUMS` on the published v0.1 page in place of the old ones, each only after GitHub reports the right checksum; changes nothing without `--go` (2026-12-31) |
| `n57-sbom.py` | as-generated record of the shipped sbom generator (N57 identities) |

## Environment variables (all `XW_*`; export before running)

| var | meaning | as-run value on smarty (2026-12-24) |
|---|---|---|
| `XW_BUILDROOT_OUT` | buildroot `output/` root | `$HOME/Build/Apps/buildroot/output` |
| `XW_REPO` | xweetx git mirror (smarty cannot reach GitHub; bundle-synced per workshop/SMARTY.md) | `$HOME/Build/Apps/xweetx` |
| `XW_BLOGS` | build-logs dir for `.sha256` side-files | `$HOME/Build/Apps/build-logs` |
| `XW_SRC_DIR` | preserved sdimage dir the release is cut FROM | `$XW_BUILDROOT_OUT/sdimage-v02chat-c3031f8f` (N57) |
| `XW_REL_DIR` | release dir to WRITE into | `$XW_BUILDROOT_OUT/release-v0.1-n57` (N57, as-run; scratch when rehearsing) |
| `XW_OLDREL_DIR` | (optional, n57recut step 7) old release dir to mark SUPERSEDED | `$XW_BUILDROOT_OUT/release-v0.1-n56` |
| `XW_STAGE` / `XW_XTR` | one-shot staging / test-extract dirs | `~/n57-staging-20261224` / `~/n57-testextract-20261224` |
| `XW_LEGAL_INFO` | legal-info dir of the build tree | `$XW_BUILDROOT_OUT/xo1-v02chat/legal-info` |
| `XW_NOTES` | (n51-staging2) RELEASE-SOURCE-NOTES.md source file | `~/n51-release-notes.md` |
| `XW_GATE_OLD` | (n57-gate, optional) reference preserved dir name | `sdimage-v02chat-c53efd97` (default) |
| `XW_GATE_WT` | (n57-gate) repo worktree holding the tree copy of S40xo-mixer | `$HOME/Build/Apps/xweetx-n57` |
| `XW_GATE_TMP` | (n57-gate, optional) scratch dump dir | `~/scratch/n57gate` (default) |
| `XW_GATE_BLD` | (n57-gate, optional) build-tree flavor dir for debugfs | `xo1-v02chat` (default) |

## Deliberately NOT committed (still in smarty's home, referenced here for the record)

`n51-staging.sh` (superseded by n51-staging2.sh), `n54-gate.sh` / `n56-gate.sh`
(predecessor gates of the same method), `launch-n57.sh` (the N57 build
launcher), `n57-recheck.sh` (one-off postcheck re-run; depends on
`/tmp/n57-logname`), `n57-release-notes.md` (content now lives inside
n57recut.sh's step-3 heredoc).

## Re-running (rehearsal)

Never point `XW_REL_DIR` at the preserved set. To rehearse a cut from the
preserved image into a scratch dir:

```sh
export XW_BUILDROOT_OUT=$HOME/Build/Apps/buildroot/output
export XW_REPO=$HOME/Build/Apps/xweetx
export XW_BLOGS=$HOME/Build/Apps/build-logs
export XW_SRC_DIR=$XW_BUILDROOT_OUT/sdimage-v02chat-c3031f8f
export XW_REL_DIR=$XW_BUILDROOT_OUT/release-rehearsal-$(date +%Y%m%d)
export XW_STAGE=$XW_REL_DIR/staging XW_XTR=$XW_REL_DIR/testextract
export XW_LEGAL_INFO=$XW_BUILDROOT_OUT/xo1-v02chat/legal-info
sh n57recut.sh   # steps 0–6 (step 7 skipped unless XW_OLDREL_DIR is set)
```

Note: rehearsing proves the SCRIPT CHAIN, not the image — the image itself is
rebuilt per docs/BUILDING.md (task W2(b)).