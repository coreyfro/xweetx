# W2 — Rebuildability of the frozen v0.1 from the repo alone (A-242)

Run: cron-0700, 2026-12-24 07:00–09:xx PST. Worker: Hermes (sole worker per
A-18; `.hermes-live` stale at check). Order per A-246 §3: N48 invitation
(closed earlier this run) → **W2 (this report)** → N58. W2 keeps its distance
from N58: nothing here touches the preserved `c3031f8f` set or
`release-v0.1-n57/` (both verified untouched at the end of the run).

## (a) Release-cutting scripts → `tools/release/` — DONE, commit e6b136b

The scripts that cut the v0.1 release lived only in smarty's home. Committed,
cleaned (host paths → required `XW_*` env vars, full contract + as-run values
in `tools/release/README.md`):

| file | role | era identity |
|---|---|---|
| `n51-compress.sh` | preserved image → copy → `xz -9 -T0` → sha logs | N51: `34a8f259…` / `66d3da3a…` |
| `n51-sbom.py` | sbom.json from legal-info manifest (template of the sed lineage) | N51 |
| `n51-staging2.sh` | git archive (excl. `reports/`, `docs/history/`) + leak check + legal-info + notes → source tar | N51 |
| `n51-sums.sh` | unsigned SHA256SUMS over the three release files (A-206/A-219) | N51 |
| `n51-verify.sh` | 9-step verification suite | N51 |
| `n54-sbom.py` | N54-identity template — the sed source n57recut consumes | N54: `60f43006…` / `8ab867b4…` |
| `n57-gate.sh` | pre-cut gate: rootfs delta vs `sdimage-v02chat-c53efd97` must be exactly `S40xo-mixer` ADDED | N57 |
| `n57recut.sh` | **THE final v0.1 re-cut** (steps 0–7) | N57-final: `c3031f8f…` / `46b3107…` |
| `n57-sbom.py` | as-generated record of the shipped sbom generator | N57-final |
| `README.md` | lineage table, env contract, rehearsal instructions, warnings | — |

Cleaning discipline: logic, order, checks, identities and the step-3 release
notes text unchanged; diff-reviewed against the smarty originals (only path /
template-location / provenance-header lines differ). Verified: `bash -n` +
`sh -n` all six shell scripts, `py_compile` all three Python files,
`n51-sums.sh` smoke-tested with dummy inputs under both shells, missing-env
fails loud with a message. One real quirk found en route: **an apostrophe
inside a `${VAR:?message}` word breaks bash parsing** (`unexpected EOF while
looking for matching '`), which dash tolerates — messages rephrased; worth
remembering for any future script work. Not committed (deliberately, listed in
the README): `n51-staging.sh` (superseded), `n54-gate.sh`/`n56-gate.sh`
(predecessor gates), `launch-n57.sh`, `n57-recheck.sh` (depends on
`/tmp/n57-logname`), `n57-release-notes.md` (its content now lives inside
n57recut.sh's heredoc). The originals in smarty's home are untouched.

## (b) Literal BUILDING.md §1–3 re-run on smarty — STARTED, build running

### §1 setup (08:1x–08:24 PST), scratch layout `~/xo` per the doc

What the doc says vs what happened:

1. `git clone https://github.com/coreyfro/xweetx.git` — **deviation forced by
   reality**: smarty cannot reach GitHub (established; workshop/SMARTY.md).
   Mirrored via `git bundle` (96 MB, full history) + scp + clone →
   `~/xo/xweetx` @ `e6b136b` (main HEAD). The doc's URL stays correct for
   general readers; no doc change warranted.
2. `git clone --depth 1 --branch 2026.02.3 https://gitlab.com/buildroot.org/buildroot.git`
   — works as documented (gitlab.com reachable). Landed detached HEAD at tag
   `2026.02.3`; one cosmetic git warning ("refs/tags/2026.02.3 … is not a
   commit!" — shallow-clone annotated-tag noise).
3. `git apply ../xweetx/patches/buildroot/*.patch` — **all six patches apply
   cleanly** to pristine 2026.02.3 (0001 pj4-mmp3 thumb2/neon, 0002
   python-gobject pycairo, 0003–0005 vte musl/vala, 0006 python3 LTO).
   build.sh later re-verifies independently: "OK: the tree carries the full
   XWEETX patch set".
4. `wget https://cdn.kernel.org/pub/linux/kernel/v7.x/linux-7.4.tar.xz` —
   URL live (HTTP 200), downloaded, extracted: `~/xo/linux-7.4` (1.8 GB,
   Makefile confirms VERSION 7 / PATCHLEVEL 4 / SUBLEVEL 0).
5. Optional `linux-6.18` clone (QEMU test kernel) — **skipped for now**; the
   doc marks it optional. Whether §3's `tools/vxo.sh` boot check needs it is a
   next-run decision (recorded there).

### Equivalence: release commit `46b3107` vs the HEAD being built (`e6b136b`)

`git diff --name-only 46b3107..HEAD` shows build-affecting files changed only
by **a214a0a (the A-241 move)** — and every hunk is a comment-only
`reports/` → `workshop/reports/` path rewrite (Config.in, the fragments,
post-build.sh, package `.mk`s, tools/build.sh, and the two shipped overlay
scripts S01growhome / xweetx-session — comments only). ⇒ a build from main
HEAD is functionally identical to a build from the release commit. Byte-identity
with the preserved v0.1 image was never expected anyway (per-build shadow
re-salt + timestamps; N56/N57 gate method classifies those).

Hygiene finding (not acted on): a stray `tools/__pycache__/xo_serial_broker.cpython-313.pyc`
is committed in the repo (pre-existing). Deletes are walled in cron mode —
left for the architect's call.

### §2 step 1 launch (08:24:29 PST) — RUNNING

- Command (from `~/xo/xweetx`): `FRESH=1 DEDICATED=1 tools/build.sh v02chat ../buildroot`
  under tmux session **`w2b`** on smarty, launcher `~/xo/w2-launch.sh`
  (guards: refuses the preserved `Build/Apps` tree by name; logs to
  `~/Build/Apps/build-logs/w2-rehearsal-v02chat-20261224T162429Z.log`, path
  also in `/tmp/w2b-logname`).
- `DEDICATED=1` per SMARTY.md "Dedicated mode" (smarty has run without a model
  server since 12-17; build.sh independently refuses under 30 GB free, so the
  guard is double). Log header confirms: `mode: dedicated, -j12, MemoryMax=24G,
  52 GB available`.
- Output goes to the SCRATCH tree `~/xo/buildroot/output/xo1-v02chat`; the
  preserved 27 GB build tree at `~/Build/Apps/buildroot` is never referenced.
- Health checks at +7 min: 22.9k log lines, host GCC cross-compiling (the long
  phase), 7 error-pattern grep hits all benign (e2fsprogs doc substeps marked
  "(ignored)", zlib's `zError` symbol), make processes alive. No real errors.

### Doc discrepancy found and fixed (W2 mandate: "fix the doc to match")

**Step-1 end-exit trap.** BUILDING.md §2 orders step 1 (build.sh) → step 2
(alt kernel) → step 3 (sdimage), and says build.sh "runs this step itself at
the end of step 1 when the 7.4 kernel is already built". On a fresh tree the
alt-kernel tarball cannot exist yet, so build.sh's final v02chat substep
(`mk-v02-sdimage.sh … v02chat`) fails closed — `no alt-kernel tarball …` exit 1
— and under `set -eu` that kills build.sh before its trailing rootfs-sha lines,
even though the system+kernel build completed. Added an explicit paragraph to
BUILDING.md §2 step 1 saying exactly this (committed with this report). The
next run must not misread the expected EXIT=1.

### Next-run procedure (handoff — the build outlives this cron run)

1. Poll smarty: `LOG=$(cat /tmp/w2b-logname)`; wait for the
   `=== W2b build.sh EXIT=` line (hours out; `-j12` dedicated). Expected:
   EXIT=1 at the sdimage substep (trap above) — FIRST confirm the success
   markers: `kernel config check ok (...)` present, no make failure above it.
   Any other failure → diagnose from the log; rule 7 applies (two failed
   attempts at the same problem = stop and report).
2. §2 step 2, literal: `cd ~/xo/xweetx && ALT_KERNEL_HOST_DIR=../buildroot/output/xo1-v02chat/host scripts/build-alt-kernel.sh xo1 ../linux-7.4 74 ../buildroot`
3. §2 step 3, literal: `scripts/mk-v02-sdimage.sh ../buildroot ../buildroot/output/xo1-v02chat v02chat`
   → `output/sdimage-v02chat/beetx-v02chat-xo1.img` + SHA256SUMS. Watch for
   the no-keys check passing inside it.
4. §3 checks: `XO1_OUT=output/xo1-v02chat scripts/check-elf.sh ../buildroot xo1`
   (no-SSE); decide the optional `vxo.sh` QEMU boot check (needs the optional
   linux-6.18 test kernel per §1 — clone it if doing so; record the call).
5. Identity comparison vs the preserved v0.1 candidate
   (`~/Build/Apps/buildroot/output/sdimage-v02chat-c3031f8f`): boot-partition
   files (k618/bzalt/k74/olpc.fth) expected IDENTICAL (N57 gate cross-check
   said they were stable across candidates); rootfs expected to differ only in
   the known noise buckets (shadow re-salt, timestamps, the comment-only
   overlay drift from a214a0a) — classify per the N56/N57 gate method. READ
   the preserved dirs only; write nothing into them.
6. Finish this report (results + any further doc fixes), STATUS block, push.

## State left behind

- tmux `w2b` on smarty running the rehearsal build (log above). Old tmux
  sessions n37/n38b/n40 (Dec 21–22) untouched.
- `~/xo/` on smarty: xweetx @ e6b136b (bundle mirror), buildroot @ 2026.02.3
  (patched), linux-7.4 extracted. Scratch output dir inside buildroot/output.
- Preserved artifacts untouched: `release-v0.1-n57/`, `sdimage-v02chat-c3031f8f`,
  the 27 GB `~/Build/Apps/buildroot` tree, both N48 VM guests (left as the
  earlier block describes), real XOs (.152/.118/.93) untouched per A-246 §4.
- This run's commits: 8e45bfd (N48 close-out), e6b136b (W2(a) scripts),
  + the report/STATUS/doc-fix commit (below).
## (c) Post-recovery redo after the power cut (cron-1300, 2026-12-24 ~13:25 PST)

A-249 §3: the owner's power went out after the 09:25 push; the Pi rebooted
(~13:07) but **smarty did not** (up 4d23h) — so the W2(b) work survived. The
pre-cut state was better than the note assumed: cron-0900 had already re-run
step 2 (run 3, after the a5a1aee toolchain-path fix) to a sha-verified tarball
and completed step 3 (`beetx-v02chat-xo1.img` sha `8fb7613d…`, check-no-keys
PASS) before the cut; only the reporting died with the Pi. Per A-249 the
partial build dir was moved aside (prefix `precut-20261224T132553Z`, deletes
walled) and steps 2–3 were redone clean from a FRESH linux-7.4 extraction
(the old tree carried run-1 patch residue; pristine check: `hgpk_init` count
0). Log: smarty `~/Build/Apps/build-logs/w2-redo-postcut-20261224.log`.

Results — all green, scratch tree only:

- Step 2: all four kernel patches applied clean (buildroot -F0 flags),
  `built 7.4.0-olpcmodern-k74`, kernel 5,566,976 B → `\boot\k74.xo1`,
  13 modules + olpc_dcon, tar sha256 `92fefd4f…` OK (sidecar).
- Step 3: `kernel-xo1-74.tar: OK`, alt-kernel-slot-check OK (k74, FIRST_CLASS
  "618 74"), module tree injected via debugfs, **check-no-keys ALL PASS**,
  image `beetx-v02chat-xo1.img` sha256 `67dd037e…` + SHA256SUMS verify OK;
  `input/boot/` carries bzimage/bzalt/k618/k74 .xo1 + olpc.fth.
- §3 checks: `check-elf.sh xo1` PASS (634 ELF, 0 SSE, 0 half-float imports).
- Identity vs the preserved `sdimage-v02chat-c3031f8f` (read-only):
  olpc.fth SAME; rootfs `etc/init.d/S40xo-mixer` (1105 B) SAME;
  `etc/xo-kernel.conf` SAME; `/usr/lib/os-release` SAME; `etc/shadow`
  DIFF = the known pure re-salt bucket; kernel `.config` (resolved,
  104,865 B) **byte-identical both trees** (`642bab5d…`); kernel version
  banners match (6.18.70-olpcmodern / 7.4.0-olpcmodern-k74). The .xo1 files
  themselves differ (fresh build ⇒ fresh build-id/timestamps) — expected, the
  config identity is the functional proof.
- vxo.sh QEMU boot check: NOT run this pass — it needs the optional linux-6.18
  test-kernel clone (§1 item 5, still deferred); the image's own boot chain is
  covered by the slot check + FIRST_CLASS + the identical k618/k74 identities.
  Recorded as a deliberate deferral, not an oversight.

Provenance note for the record: `~/xo/linux-7.4.tar.xz` and its extraction
date from **Dec 20** (pre-W2), i.e. cron-0700 reused an existing kernel source
tree rather than downloading per §1 item 4 — harmless (the tarball is the
official kernel.org 7.4, Makefile VERSION 7/PATCHLEVEL 4 confirmed, and the
redo re-extracted fresh from it), but the §1 narrative above overstates what
happened; noted here so the doc-fidelity claim stays honest.

**W2 status: (a) done+pushed (e6b136b), (b) rehearsal COMPLETE through steps
1–3 + §3 checks. Remaining W2 tail (not done here): the A-247 §4 build.sh
exit-0 fix + BUILDING.md paragraph shortening, queued next per A-247's order.**

**Closing block (cron-1430, 2026-12-24): W2 CLOSED.** The tail named above
landed as 96ea0eb (cron-1300): `tools/build.sh` gains `alt_kernel_guard` — on
a tarball-less tree the SD-image substeps (v02/v02chat/v02cy/v02zy) print
"now build the 7.4 kernel, step 2" and build.sh exits 0; `mk-v02-sdimage.sh`
untouched (step 3 run directly still fails closed); the guard never masks a
present tarball / explicit `ALT_KERNEL_TAR` / slot-check error (4/4 logic
cases + `bash -n` pass); BUILDING.md paragraph shortened 6→3 lines. The
post-cut redo of steps 2–3 (A-249 §3) is documented in the section above and
in smarty's `~/Build/Apps/build-logs/w2-redo-postcut-20261224.log`. TASKS.md
W2 row set to `done` by cron-1430 (the row was stale). Nothing else remains
on W2.
