# XO-1 config drift — `xo1_defconfig` vs the Pi's built `.config`

**Date:** 2026-12-08 · **Task:** Instruction 14.2 · **Mode: READ-ONLY** — nothing was
rebuilt and nothing was modified. `savedefconfig` wrote only to `/tmp/xo1.saved`.

Compared the Buildroot source of truth (`~/Build/Personal/xweetx/configs/xo1_defconfig`,
73 options) against the config the Pi's classic build actually used
(`~/Build/Personal/buildroot/output/xo1/.config`, 3645 symbols).

**Method note.** The instructed command was
`make O=output/xo1 savedefconfig BR2_DEFCONFIG=/tmp/xo1.saved` +
`diff <(sort configs/xo1_defconfig) <(sort /tmp/xo1.saved)`. But `savedefconfig` prints
only symbols that are non-default **and not auto-selected**, so the naive diff is
misleading: because `BR2_PACKAGE_SUGAR=y` selects the whole telepathy/Sugar/NetworkManager
tree, none of those appear in `/tmp/xo1.saved` even though they are `=y` in `.config`.
Every difference below was therefore cross-checked against the **full** `.config`, which is
authoritative.

## Verdict

**The Pi's `output/xo1/.config` is stale.** It predates several `xo1_defconfig` updates and
is missing three options the defconfig sets. The defconfig is ahead; a rebuild from it would
bring `.config` in line. Two packages were hand-added to `.config` and are not in the
defconfig: `BR2_PACKAGE_SUGAR` (expected — the documented classic-Sugar step) and
`BR2_PACKAGE_XAPP_XWD` (undocumented — see (b)).

## (a) Ours, missing from `.config`

Set in the defconfig but **empty (`""`) in the built `.config`** — i.e. not in effect:

| Option | defconfig (want) | .config (have) | Impact |
|---|---|---|---|
| `BR2_ROOTFS_USERS_TABLES` | `…/board/common/users.table` | `""` | The `olpc` user (uid 1000) is not created by the image. Build-side twin of the card-side `/etc/passwd` fix; a fresh image from this defconfig would carry `olpc` natively. |
| `BR2_LINUX_KERNEL_PATCH` | `…/patches/linux-xo1` | `""` | The XO-1 kernel patch series — incl. the ADM8513 Pegasus rx fix — is not applied. |
| `BR2_ROOTFS_POST_IMAGE_SCRIPT` | `…/board/common/post-image.sh` | `""` | The XO-4 zImage-header / device-tree post-image step does not run. |

## (c) Changed values

| Option | defconfig (want) | .config (have) | Note |
|---|---|---|---|
| `BR2_LINUX_KERNEL_CUSTOM_VERSION_VALUE` | `"6.18.66"` | `"6.18.60"` | Defconfig was cut to 6.18.66 (commit `5005df2`, "Release kernel 6.18.66 with the XO-1 Pegasus fix", owner-approved 2026-12-06). The build still uses 6.18.60 — older than the 6.18.63 the Pegasus rx fix needs. |
| `BR2_TARGET_GENERIC_ISSUE` | `"BEETX"` | `"OLPC Modern"` | Defconfig was renamed to BEETX (commit `ed49036`); the build still carries the old name. |

## (b) Added locally (in `.config`, not in the defconfig)

- **`BR2_PACKAGE_SUGAR=y` — expected.** This is the documented classic-Sugar step:
  `docs/BUILDING.md:69` appends it after the first build
  (`echo BR2_PACKAGE_SUGAR=y >> output/xo1/.config && make olddefconfig`). It is deliberately
  not in the defconfig (the defconfig describes the base OS + Sugar's runtime deps). Enabling
  it also pulls in, via `package/sugar/Config.in` selections: `TELEPATHY_SALUT`,
  `TELEPATHY_MISSION_CONTROL`, `PYTHON2_TELEPATHY`, `SUGAR_TOOLKIT/DATASTORE/ARTWORK`,
  `HIPPO_CANVAS`, `METACITY_LEGACY`, `NETWORK_MANAGER`, `XAPP_XRDB/XSETROOT`, `DEJAVU*`.
  Those are **implied by SUGAR, not drift** — all confirmed `=y` in `.config`.
- **`BR2_PACKAGE_XAPP_XWD=y` — undocumented, needs a home.** Not selected by any package's
  `Config.in`, not in the defconfig, not in `docs/BUILDING.md`. It matches the
  `xwd -root -display :0` screenshot workflow used across the Sugar reports and
  `scripts/qemu-sugar-xo1.sh`, so it was almost certainly enabled by hand during Sugar
  bring-up. **Recommendation:** add `BR2_PACKAGE_XAPP_XWD=y` to `xo1_defconfig` (or to the
  BUILDING.md classic-Sugar step) so it survives a rebuild; otherwise a `xo1_defconfig`
  reload drops it and screenshots break.

## Why the naive diff looks small

`savedefconfig` prints only non-default, non-selected symbols. The defconfig already lists
`BR2_PACKAGE_DBUS/AVAHI/AVAHI_DAEMON/NETWORK_MANAGER`, and SUGAR selects the rest, so none
of those surface in `/tmp/xo1.saved`. The authoritative comparison is defconfig-vs-full
`.config`, which is what the tables above use.

## Recommended fix (NOT executed — read-only task)

Reload the defconfig and rebuild so `.config` matches the source of truth, then re-apply the
classic-Sugar step:

```
make O=output/xo1 xo1_defconfig
echo BR2_PACKAGE_SUGAR=y >> output/xo1/.config    # + BR2_PACKAGE_XAPP_XWD=y if not added to defconfig
make O=output/xo1 olddefconfig
make O=output/xo1
```

That would restore `users.table` (olpc user), the XO-1 kernel patch (Pegasus rx fix), kernel
6.18.66, the BEETX issue string, and `post-image.sh`. **No build was run for this report.**