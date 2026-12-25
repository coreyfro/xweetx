# N66 first batch — liveness proof before the owner (A-267 §5)

Run: CRON-0300, Fri 2026-12-25 ~03:00–03:30 PST. READ-ONLY: nothing deleted, nothing moved, nothing written on smarty.
Scope (A-267 §5 first batch, 48 GB): `~/d72` (13G) `~/d71-vm` (5.1G) `~/n33` (4.3G) `~/n42` (4.0G) `~/n35` (3.7G)
`~/n41` (3.0G) + the eight n51/n53/n54 staging/testextract dirs (8 × 1.9G) = **48.3 G, all 14 present**.
Kept per A-267 §5: `qemu-d35-src`, `~/d62`. Not in the batch, untouched: n38, n56/n57 staging+testextract,
qemu-n43-src, d71-work, n33-vm, d64-vm, d74*, vxo*, n50-vm2, n58-vm-a/b.

## Method (three checks on smarty, script grep on both machines)

1. **Script/config grep** — every batch name, word-boundary, across all of `~` on smarty (script+config file
   types only; build trees/data excluded) and across the Pi's repo tools/scripts, home scripts, dotfiles and
   crontab.
2. **Symlinks** — every symlink under `~` (depth ≤ 5, smarty) whose target resolves into a batch dir.
3. **Open handles** — one `lsof -n -P` pass grepped for batch paths; every process cwd via /proc; tmux pane
   cwds; qemu process list.

## Results

| check | result |
|---|---|
| open files in a batch dir (lsof) | **none** |
| process cwd in a batch dir | **none** |
| tmux pane cwds | all 5 panes (n37/n38b/n40/n50/n58s) at `~` — none inside a batch dir |
| qemu processes | **none** (no VM disk can be in use) |
| symlinks from OUTSIDE into a batch dir | **none** — the only symlinks found are *inside* the batch dirs (kernel-tree internal links: `Documentation/Changes`, `kernel-doc`, `build-*/source → src/linux-*`); they vanish with their dir |
| crontab / dotfiles / environment.d (both machines) | **no hits** (one `.bashrc` hit is `run_Qwen35()` — the owner's function, the "n35" is inside "Qwen35"; false positive) |
| Pi repo scripts | only `tools/d72-*.sh` / `tools/d71-vm-harness.sh` (see below) + docs |

## Script references found — all closed rows, comments, or false positives

Every real reference is a script **of the closed row that made the directory** (row status done — verified on
the board), a comment, or third-party test data:

| dir | referencing scripts | row | verdict |
|---|---|---|---|
| d72 | `tools/d72-{build-kernels,fsprobe,run-x86-leg,suite}.sh` (×3 checkouts: Personal, Apps, xweetx-n36 wt) | D72 done | its own build scripts; the dir is their OUTPUT |
| d71-vm | `tools/d71-vm-harness.sh` (WORK=), `tools/d72-*.sh` (S01growhome-v6, artifacts/f) | D71/D72 done | done-row harnesses; re-running them after delete would fail — noted, rows are closed |
| n33 | `~/n33/{build-74,vm-kernel,seed}.sh`, `~/n35/build-n35.sh` (comment "precedent"), `~/launch-k74-rebuild.sh` (comment: tree CANNOT be reused) | N33 done | self-references + comments |
| n42 | — (only networkx/pyenv test fixtures with literal "n42"/"\n42" strings in the owner's venvs — false positives) | N42 done | nothing references it |
| n35 | `~/n35/build-n35.sh` (self) | N35 done | self-reference |
| n41 | `~/launch-n41.sh`, `~/n41-fixup.sh`, `~/n41-vm.sh`, `~/launch-n42.sh` (comment) | N41 done | done-row scripts |
| n51/n53/n54 staging+testextract (8) | `~/n5{1,3,4}{,2,3}-*.sh`, `tools/release/n5{1}-*.sh` (comments + self) | N51/N53/N54 done | done-row release scripts |

No open row's script, no live harness (n58-vmharness.sh, d74-vm-harness.sh, the K42 tools), no build script and
no docs/ procedure names any batch dir. Docs hits (TASKS.md, V01-NOTES.md, HERMES-STATUS + archives, evidence
logs) are the record itself, expected. Hermes cron output files name some dirs (run records) — not live usage.

## Verdict

**Nothing live uses any of the 14 batch directories.** No process has them open, no cwd sits in one, no VM
exists, no external symlink points in, nothing schedules them. The only code that would break on deletion is
the closed rows' own scripts (D71/D72/N33/N35/N41/N51/N53/N54 — all done, listed above).

**Delete nothing yet** (A-267 §5). The batch is ready for the architect's go-ahead to the owner; the exact
commands are NOT written here and NOT in OWNER-TODO (A-266 §1: the architect reviews every delete command).

Raw scan output: Pi `~/.hermes/cache/scratch/n66-batch1-smarty-output.txt` ( smarty run, 312 lines) —
regenerate with `ssh smarty 'bash -s' < tools/…` if the architect wants the full hit lists; the script is
kept at the scratch path and will be committed alongside this report if asked. (This report is the durable record.)

## Gap check (A-268 §6; still open per A-269 §6) — CRON-0800, Fri 2026-12-25 ~08:05 PST

The liveness proof above scanned symlinks at depth ≤ 5; the architect flagged the depth-6 gap
(`output/release-*` trees). Re-scanned at ANY depth, read-only, nothing deleted or changed:

- `find ~/Build/Apps/buildroot/output ~/Build/Apps/artifacts -type l` (any depth), every target matched
  against all 14 batch dirs: **7 hits — all under `output/alt-kernels/build-xo1-*/source`**:
  - `build-xo1-61870/source` → `~/n35/linux-6.18.70`
  - `build-xo1-7310/source` → `~/n35/linux-7.3.10`
  - `build-xo1-618opt/source` → `~/n41/src-6.18.70`
  - `build-xo1-7310g/source` → `~/n42/linux-7.3.10`
  - `build-xo1-7310v/source` → `~/n42/v/linux-7.3.10`
  - `build-xo1-74-pre-mcast-20261223T024704Z/source` → `~/n33/linux-7.4`
  - `build-xo1-74/source` → `~/n33/linux-7.4-rebuild-20261223T024957Z`
- `output/release-*` (the depth-6 trees the note named): **clean** — no symlink into any batch dir.
- `git worktree list`: 13 worktrees on the Apps checkout (the n36–n57 rows) + the Personal checkout;
  none located inside, and none referencing, a batch dir.

Reading: the gap is real but narrow. The alt-kernels build trees (always-KEEP, A-266) carry provenance
symlinks into four batch dirs (n33/n35/n41/n42). Deleting the batch would leave those seven symlinks
dangling inside the kept alt-kernels trees; the built kernel artifacts (the tarballs) do not depend on
them — alt-kernel launches consume the tarballs, and no open row or harness reads those symlinks
(every script hit in the table above is a closed row's own). **Report only** — whether the batch
go-ahead should carry a note (or the symlinks be re-pointed first) is the architect's call.
