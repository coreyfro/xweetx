# N83 — XO-4 build FAILED at xo-power (strip toolchain bug); fix proposed, awaiting approval

**Found:** 2026-12-29 ~01:20 PST (build started 2026-12-28 23:54 PST)
**Build:** N83 — fresh XO-4 image with the display-release fix. Lane: smarty `~/Build/Apps/xweetx`
(HEAD `38f51b5` = A-360 "build N83 tonight"), buildroot `~/Build/Apps/buildroot`, output `xo4-v02`.
Log: `~/Build/Apps/build-logs/n83-xo4-20261228.log` (~47 MB). tmux `n83` is gone; **no build is
running now** (verified: no make/buildroot processes, no n83 tmux session).
**Status: FAILED — needs an architect decision on the fix (rule 12: xo-power is an
architect-designed package, N50 / A-202 Option A).**

## The failure

The build reached the last packages and died at **xo-power**'s target-install step. Exact lines
from the log (264187–264192):

```
>>> xo-power 1.0 Installing to target
/usr/bin/install -D -m 755 -s ~/Build/Apps/buildroot/output/xo4-v02/build/xo-power-1.0/build/xo-power \
    ~/Build/Apps/buildroot/output/xo4-v02/target/usr/libexec/xo-power
strip: Unable to recognise the architecture of the input file `.../target/usr/libexec/xo-power'
install: strip process terminated abnormally
make[1]: *** [package/pkg-generic.mk:364: .../xo-power-1.0/.stamp_target_installed] Error 1
make: *** [Makefile:83: _all] Error 2
```

xo-power compiled cleanly (`>>> xo-power 1.0 Building` at 264184) — it failed only at install.

## Root cause

`package/xo-power/xo-power.mk`, `XO_POWER_INSTALL_TARGET_CMDS`:

```
$(INSTALL) -D -m 755 -s $(@D)/build/xo-power $(TARGET_DIR)/usr/libexec/xo-power
```

`install -s` strips using the **host** `strip` (x86_64). The host strip reads x86 binaries but
**cannot read an ARM binary**, and xo-power is built with `arm-buildroot-linux-musleabihf-gcc`.

- Why it was never caught before: the xo1 targets are **i686/x86**, so the host strip worked
  (xo1-v02next built fine). N83 is the **first xo4/ARM** build of xo-power.
- The `-s` flag is also **redundant**: the xo4 config has `BR2_STRIP_strip=y`, so buildroot strips
  every target ELF binary at target-finalize using the correct **cross** strip.

## Proposed fix (NOT applied — awaiting approval)

Drop `-s` from xo-power's install; buildroot's global strip (`BR2_STRIP_strip=y`) still strips the
binary with the cross strip:

```diff
-	$(INSTALL) -D -m 755 -s $(@D)/build/xo-power $(TARGET_DIR)/usr/libexec/xo-power
+	$(INSTALL) -D -m 755 $(@D)/build/xo-power $(TARGET_DIR)/usr/libexec/xo-power
```

This preserves the recipe's stated intent ("is installed stripped") via buildroot's own mechanism
and aligns xo-power with buildroot cross-build convention. Alternative (more explicit): keep a
per-package strip but call the cross strip, e.g. add `$(TARGET_STRIP) $(TARGET_DIR)/usr/libexec/xo-power`
after a plain `$(INSTALL) -D -m 755 …`. Dropping `-s` is the minimal change and is safe given
`BR2_STRIP_strip=y`.

## Why the agent did not apply it

Rule 12: design/source changes are the architect's — report options. xo-power is an architect-designed
package (N50 / A-202 Option A). The carve-out covers only adding missing `select`/runtime deps to own
recipes; this is an install/strip behaviour change, so it is reported as an option, not applied.

## Rebuild plan (once the fix is approved)

1. Apply the one-line fix to `package/xo-power/xo-power.mk` in the agent repo → commit → push →
   sync to smarty's Apps checkout (bundle, per smarty-build-ops).
2. In `~/Build/Apps/buildroot`: `make xo-power-dirclean`, then resume with `FRESH=0` (incremental —
   every other package is stamped; only xo-power + any remaining steps rebuild). xo-power is the last
   package reached, so this is minutes, not hours.
3. On completion: `scripts/mk-xo4-sdimage.sh ~/Build/Apps/buildroot xo4v02`; preserve as
   `sdimage-xo4v02-<imgsha8>/`; run the N83 checks (`scripts/check-bootmedia.py`, `CONFIG_DEBUG_LL`
   off in the kernel `.config`, `boot/olpc.fth` == repo's); report path/size/sha256.
4. **Deadline:** A-360 wants the image before noon PST 12-29. The incremental rebuild is fast enough
   that noon is still reachable if the fix is approved in the morning.

## Lane note

N83 built from smarty's `~/Build/Apps/xweetx` (HEAD `38f51b5` = A-360), **not** `~/Build/Personal/xweetx`
(which lags at A-357). The smarty-build-ops note that "Personal is the live v0.2 lane" is stale for
N83 — the Apps lane carries the A-360 build note and the `xo4-v02` output dir. Confirm the live tree
before any rebuild/sync.