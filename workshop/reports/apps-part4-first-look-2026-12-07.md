# Instruction 9 Part 4 — first look at the attempt-10/11 image on the XO-1

Date: 2026-12-07 ~18:50 UTC. Lane: apps (Hermes). Owner: Corey McGuire. Architect: Claude.
Hardware: OLPC XO-1 (Geode LX, i586, no SSE), host 192.168.3.152, bootid
`86b9f89e-0ce3-4945-aecb-3790812f86a9` (unchanged all day; no reboots by me).

## Mission & outcome
Load the attempt-10 image as `modern`, start the shell, capture the F3 home view, report
`free -m` vs classic. **Outcome: the image cannot reach the home view.** Two startup
blockers found and diagnosed; the first is fixed (shipped), the second requires a config
change that is **Rule 6 territory (architect)** — reported, not applied.

## Timeline & evidence
1. **15:06** attempt-10 tar (200,294,400 B, sha256 `30b4a9e4…e98c`, streamed smarty→XO,
   sha verified both ends) loaded as `modern` (194.1 M). NOTE: `xo-sugar-chroot load` reads
   the tar **from stdin** (`cat tar | XO_SUGAR_TREE=modern xo-sugar-chroot load`) and
   **empties the target tree first** — a wrong invocation left the tree empty until reloaded.
2. **15:08** `start` → jarabe died: `ModuleNotFoundError: No module named 'decorator'`
   (jarabe/main.py:17 → sugar3/logger.py:29). Session processes gone; log kept the traceback.
3. **Fix (my lane, shipped)**: `package/sugar-toolkit-gtk3/Config.in` +=
   `select BR2_PACKAGE_PYTHON_DECORATOR` (buildroot package, 5.2.1, pure python).
   Commit `0c47cbe`, pushed. Explicit `make olddefconfig` was required (buildroot did NOT
   re-configure from the BR2_EXTERNAL Config.in change on its own — .config mtime proved it).
4. **16:18** attempt-11 rebuilt (incremental; tar 200,335,360 B, sha256 `50dbfb4d…cdc5c15`,
   verified both ends; +40,960 B = decorator). **17:33** classic session (systems'/owner's,
   started 16:33) ended; card quiet. **17:57** attempt-11 loaded (194.2 M, decorator.pyc in
   tree, olpc profile kept) and started.
5. Session ran ~100 s (processes stable, no log output), then **exited cleanly** (exit 1,
   **no dmesg trap**). Black screen: `workshop/reports/sugar-modern-homeview-2026-12-07.png`
   (1200x900, 3.2 KB, uniformly black — UI never rendered). Survivors after death:
   dbus-launch, dbus-daemon, avahi-daemon (killed; tool `stop` does not reap them).

## Diagnosis of the second blocker
- On-device bisection (`xo-sugar-chroot run … python3 -c "import X"`, rc captured):
  `dbus` → **rc=1**; `jarabe.main` → rc=1 (silent); `xapian`, `avahi`, `carquinyol`,
  `sugar3.logger`, `jarabe.config` → rc=0. **The decorator fix is verified on-device.**
- Verbose: `import dbus` → `dbus/_expat_introspect_parser.py:28` →
  **`ModuleNotFoundError: No module named 'xml'`**. Source (build tree, python3-dbus-1.4.0):
  `from xml.parsers.expat import ParserCreate` — dbus hard-requires **pyexpat**.
- Target stdlib is missing (vs build tree `Lib/`): **curses, idlelib, pydoc_data, sqlite3,
  test, tkinter, xml** (+`__pycache__`). `xmlrpc` IS present (.pyc). Build tree HAS
  `Lib/xml` (dom/etree/parsers/sax). python3.mk contains **no xml-specific logic**.
- Root cause chain: `.config` has **`# BR2_PACKAGE_PYTHON3_PYEXPAT is not set`** and
  **`# BR2_PACKAGE_PYTHON3_SQLITE is not set`** — while `BR2_PACKAGE_EXPAT=y` and
  `BR2_PACKAGE_SQLITE=y` (the C libraries ARE in the config). python3.mk adds the expat
  dependency + `--with-expat=system` **only under the PYEXPAT option** (lines 120-122).
  Result: **pyexpat.so and _sqlite3.so were never built** (find over the build tree:
  sources only, no .so). Most likely CPython's install then skipped `Lib/xml` (pure-python
  package whose C dependency is absent) — mechanism to confirm during the fix build; with
  PYEXPAT=y, xml should return together with pyexpat.
- intentional vs accidental: `--disable-pydoc/--disable-test-modules/--disable-tk/
  --disable-idle3` explain pydoc_data/test/tkinter/idlelib (deliberate). **xml is not
  explained by any flag** → accidental (pyexpat-gated). sqlite3: option off; sugar3-datastore
  confirmed NOT to import sqlite3 (grep clean) → not a startup blocker. curses: option off
  (BR2_PACKAGE_PYTHON3_CURSES), probably unneeded.

## Image packaging facts (affect all future audits)
- **The image is .pyc-only**: `BR2_PACKAGE_PYTHON3_PYC_ONLY=y` (**buildroot's default** —
  not set by our fragment). python3.mk runs `compileall.py -b` then deletes every `.py`.
  Consequences: tracebacks cite `.py` paths for `.pyc` files (code-object filenames);
  `sed`/`grep` for a `.py` in the target finds nothing; **static .py audits scan nothing**
  (my first audit falsely reported "no missing imports"). Audit methods must use the
  build-tree sources or QEMU imports.
- site-packages is pyc-only too (dbus/*.pyc).

## dmesg forensics (pre-existing traps — NOT from my session)
- Boot anchor: `/proc/uptime` 89730 s at 18:28 UTC → boot **Dec 6 17:32:40 UTC**.
- `traps: python3[...] trap invalid opcode` at **[42812] = 05:26 UTC** and **[48784] =
  07:05 UTC** Dec 7 — **hours before my session (17:57)**, which left **no trap** (clean
  exit). These are SSE-instruction-on-Geode SIGILLs from earlier activity (pids long gone).
  Flagged for the architect: if they reappear once the image can fully start, suspect an
  extension .so compiled with build-host CPU detection; addr2line/maps pass needed then.
- Also visible: `telepathy-salut ... trap int3 ... libglib-2.0.so.0.8600.5` around 08:2x —
  matches systems' C.2 diagnosis territory (their lane; not acted on).

## Memory (free -m) — reported per instruction, with the caveat it deserves
- At snapshot (~17:59, post-failure, dbus/avahi survivors alive): **total 224 / used 32 /
  free 46 / buff-cache 147 / available 184 MB**; swap 3 MB used.
- Classic baseline (Dec 6, frozen classic, home view): used 38,220 KB (~37 MB),
  available 182,296 KB (~178 MB) — workshop/reports/sugar-first-session-working-2026-12-06.md.
- **Not comparable**: modern never rendered the home view (black screen; UI never started).
  The numbers describe a failed boot, not a running Sugar. Re-measure after the fix.

## Proposed fix — RULE 6 (fragment change): reported, NOT applied
`board/common/sugar-modern.fragment` += `BR2_PACKAGE_PYTHON3_PYEXPAT=y`
(consider also `BR2_PACKAGE_PYTHON3_SQLITE=y` — not needed for datastore per grep, but
cheap insurance; `BR2_PACKAGE_PYTHON3_CURSES=y` probably unnecessary). Then: rebuild
python3 (+ dependents), regenerate images, stream new tar, reload, restart, re-screenshot.
Estimated 20-30 min after approval. I will not touch the fragment, .config, scripts/,
patches/ or overlays (Rule 6) — **awaiting the architect's decision**.

## Card state at handoff (18:48 UTC)
- Lock: **free** (released via `xo-sugar-chroot stop`); 0 chroot-rooted processes;
  bootid unchanged; classic still mounted at /mnt/xosugar (systems' tree);
  **modern = attempt-11 tree left loaded** (decorator fix in; xml/pyexpat still missing).
- Both tars remain on the drive (26.1 G free): rootfs-modern-attempt10.tar,
  rootfs-modern-attempt11.tar.
- systems' BLOCKED note (b7faa3c) is stale: my three orphans were killed 15:31-15:37 and
  the card verified clean; it is free now — take it whenever (nothing of mine is pending
  on the card; my Part-4 completion waits on the Rule-6 fix above).

## Reproduction
```
ssh root@192.168.3.152
cat /mnt/xosugar-drive/rootfs-modern-attempt11.tar | XO_SUGAR_TREE=modern /usr/sbin/xo-sugar-chroot load
XO_SUGAR_TREE=modern /usr/sbin/xo-sugar-chroot start          # session exits ~100 s, black screen
XO_SUGAR_TREE=modern /usr/sbin/xo-sugar-chroot run env DISPLAY=:0 python3 -c "import dbus"   # ModuleNotFoundError: xml
tail /mnt/xosugar-drive/trees/modern/tmp/xo-sugar.log         # (empty on the clean exit)
```