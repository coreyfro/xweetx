# N73 — stop shipping Buildroot's file lists (v0.2)

**Task** (N73, from N72 §5c; A-275): every activity folder in v0.1 carries
Buildroot's `.files-list*` bookkeeping, ~2 MB each. Stop shipping them in v0.2.
v0.1.1 stays as built.

## The fix

`package/olpc-install-activity.sh` — added `-o -name '.files-list*'` to the
prune/exclude list (and noted it in the header comment). The script installs an
activity by copying its source tree to the target; the exclusion keeps
Buildroot's bookkeeping files from riding along.

## Why they got in (root cause)

- Buildroot's `pkg_size_before` (`package/pkg-generic.mk:123-126`) writes
  `.files-list{,-host,-staging,-images}.before` — `find` listings of
  TARGET/STAGING/IMAGES/HOST — into the package's **build dir** `$(@D)` before the
  package installs.
- `package/olpc-sugar-activity.mk:17` installs the activity with
  `olpc-install-activity.sh $(@D) $(TARGET_DIR) $(HOST_DIR)` — i.e. it copies the
  build dir to the target. The `.files-list*.before` files are in that dir, so they
  were copied into every `….activity/` folder.
- `pkg_size_after` cleans the build dir afterwards, but the target copies stay.
  (The `.txt` manifests N72 §5c saw in the three reinstalled activities are the same
  machinery writing `.txt` into the build dir; the `.files-list*` exclusion covers
  both forms.)

These are dotfile manifests no Sugar code reads at runtime (N72 §5c).

## Measurements (d96vm, v0.1 rootfs, Dec 19 build)

| | |
|---|---|
| files | 36 (4 per activity × 9 activities) — **all** under `/usr/share/sugar/activities/`; **none elsewhere** in the root file system |
| per activity | `.files-list.before` ~2.97 MB, `.files-list-staging.before` ~3.25 MB, `.files-list-host.before` ~1.38 MB, `.files-list-images.before` 189 B |
| **unpacked** | **69,231,474 bytes ≈ 66.0 MiB** |
| **in the `.xz`** (`xz -9` of all 36) | **728,828 bytes ≈ 712 KiB** |

The `.xz` saving is small because the listings are **redundant**: the same `find`
snapshots repeated across all nine activities (the `-host.before` listing is
byte-identical between Calculate and Chat, md5 `73c21dbd…`), so `xz -9` dedupes the
nine copies. **The real win is the ~66 MiB of card space, not the archive size.**

v0.1.1 (N72) already turned three activities' big `.before` listings into small
`.txt` manifests (~23 MB off); the v0.2 edit removes the rest and keeps any
`.files-list*` from shipping at all going forward.

## Verification

- `sh -n package/olpc-install-activity.sh` — syntax OK.
- Isolated test of the script's `find` exclude against a fake tree: only the
  activity's files are copied; `.files-list*`, `po/`, `screenshots/`, `tests/` all
  excluded.
- Image-level confirmation (no `.files-list*` in `v02next`) comes with the next
  build, N60 — the edit is in `package/`, so any build picks it up.

## Scope

A flavour for v0.2 only. v0.1.1 stays as built (its `.files-list*` files untouched).