# A-53 item 1 — the smarty buildroot tree's local changes, made durable (2026-12-14, cron-0500)

**Result: PROVEN.** A fresh Buildroot 2026.02.3 clone plus `patches/buildroot/*.patch` reproduces
smarty's live Apps tree byte-for-byte, and both build tools now refuse to build a tree that is not
in that state. The v0.1 blocker A-53 names is removed.

## Triage of the live tree (read-only, while B12b ran)

`~/Build/Apps/buildroot` on smarty: tag `2026.02.3`, HEAD `679b9ead` (depth-1 clone), with:

* **6 tracked changes.** Five files are exactly the union of the five checked-in patches:
  `arch/Config.in.arm` (pj4 THUMB2/NEON selects — 0001), `package/python-gobject/python-gobject.mk`
  + `package/python-pycairo/python-pycairo.mk` (pycairo integration — 0002), `package/vte/Config.in`
  (musl/GL dependency drop — 0003), `package/vte/vte.mk` (W_EXITCODE shim — 0004; Vala bindings off
  — 0005). The sixth was the **root `COPYING` deleted** — accidental drift, not a fix (the file is
  upstream Buildroot's own license notice; builds have passed for a week without it, which is how it
  went unnoticed). **Restored** with `git checkout -- COPYING`; not turned into a patch, because a
  release tree should carry its COPYING.
* **3 untracked dirs** — `libwnck-43.0/`, `metacity-3.58.0/`, `xapian-bindings-1.4.30/` — each
  containing only that package's `COPYING` (LGPL/GPL texts, tarball mtimes Sep 2022–Nov 2025), all
  dated Dec 7 01:22. A license-scan leftover (three packages that ARE in the xo4v02 config:
  LIBWNCK3, METACITY_GTK3, PYTHON3_XAPIAN). **Not used by any build** (nothing references a
  `<pkg>-<ver>/COPYING` at the tree root; the dl cache and output dirs are elsewhere). Left in place
  during the run; cleanup candidates whenever convenient — they are invisible to `git diff`.
* **The five patches already matched the tree byte-for-byte**: `git apply --reverse --check` passed
  for all five (i.e. the tree is exactly tag + patches). Each carries a From/Subject/why header
  (0003–0005 document the B3 attempts: Kconfig deps → W_EXITCODE shim → Vala bindings off, A-31).
  They were therefore **kept as-is** — they are the "each change turned into a numbered patch with a
  why-line" deliverable already; what was missing was the wiring and the proof.

## What changed in the repo (commit 6cd52a4)

* **`tools/apply-buildroot-patches.sh`** (new, executable): for each patch in order — already
  applied → skip; applies cleanly → apply; neither → `DRIFT` and exit 1 (reconcile by hand).
  `--check-only` reports without changing anything.
* **`tools/build.sh` + `tools/build-xo4.sh`**: run the script right after resolving `BUILDROOT_DIR`,
  before the first `make` (the defconfig step parses the Kconfig the patches touch). A fresh clone is
  build-complete in one step; a drifted tree never builds.
* **`workshop/HERMES-START.md` §1 + `workshop/SMARTY.md`** setup lines now point at the script instead of a
  raw `git apply` (which would fail confusingly on an already-patched tree).
* **Pi tree dry-run** (`~/Build/Personal/buildroot`, legacy classic-lane tree): 0002–0005 were
  missing, 0001 present; script applied the four; resulting `git diff --stat` identical to smarty's
  live tree (5 files, +46/−18).

## The proof (A-53's wording, on smarty)

1. Fresh `git clone --depth 1 --branch 2026.02.3` into `~/Build/Apps/a53-proof/buildroot`
   (HEAD `679b9ead`, same as live). Script + patches copied there directly (the xweetx mirror was
   NOT rsynced — B12b was mid-build).
2. `./tools/apply-buildroot-patches.sh buildroot` → all five "applied (was missing)", exit 0.
3. `make BR2_EXTERNAL=~/Build/Apps/xweetx O=output/proof xo1_defconfig` + the
   `board/common/sugar-v02chat.fragment` append + `make O=output/proof olddefconfig` — all clean.
   Key symbols in the proof `.config`: `BR2_TOOLCHAIN_USES_MUSL=y`, `BR2_PACKAGE_VTE=y` (0003's
   dependency drop works — VTE is selectable at all on musl), `BR2_PACKAGE_PYTHON3_SQLITE=y` +
   `BR2_PACKAGE_SQLITE=y` (f04bb39's fragment lines survive olddefconfig),
   `BR2_PACKAGE_TELEPATHY_GABBLE=y`.
4. **`diff <(git -C a53-proof/buildroot diff) <(git -C buildroot diff)` → IDENTICAL.** Both trees:
   5 files changed, 46 insertions(+), 18 deletions(-). No full build needed, per A-53.
5. Proof dir **kept** at `~/Build/Apps/a53-proof/` for inspection (the cron safety wrapper blocks
   recursive deletes; 81 MB, harmless next to 55 GB free). Delete when convenient:
   `rm -rf ~/Build/Apps/a53-proof` — the proof is one command to redo.

## Known wart (not on v0.1's path)

The **Personal-lane tree** (`~/Build/Personal/buildroot`, classic, dormant): 0001 applied, but 0002
is **drifted** (its `python-gobject.mk` hunk differs from the checked-in patch; `python-pycairo.mk`
untouched). Nothing builds from it today. The apply script will flag it on next use; reconcile when
the classic lane wakes. Recorded here so the drift is not mistaken for new damage.

## Sequencing note

B12b (xo4v02 attempt 2) was running throughout; every smarty command above was read-only on the
live tree or wrote only inside `a53-proof/`. The `COPYING` restore touches a file no build reads.
The new build-tool wiring reaches smarty with the next pre-build rsync (after B12b finishes) — the
running build is unaffected (its tree already carries the patches, and its script copy predates the
hook by design).