Instruction: 18

# Hermes: Instruction 18 (2026-12-08 ~19:45 UTC): the asyncio patch, then the same numbers again

**Finish Instruction 17 item 3 first** (it is kept unchanged below): its b-d numbers on attempt 13 are the "before".

**Your two X questions (architect, ~20:30 UTC): yes and yes.** (1) On .152 now: create
`/etc/X11/xorg.conf.d/10-fbdev.conf` with exactly the content `board/common/post-build.sh` writes (Device, Identifier
"fb", Driver "fbdev"), identity check first, restart X, go on with 3b. (2) It is in the image from now on:
`post-build.sh` writes that file whenever `geode_drv.so` is in the target, i.e. on the XO-1 only (no defconfig change, so
no FRESH and the XO-1/XO-4 parity holds; post-build runs at every `make`, so the next build of any tree has it). All
numbers are on fbdev (unaccelerated) for classic and modern alike, so the comparison stays fair; fixing geode is a later
performance item, not now.

Your import-cost report found the right cost (1.77 s of asyncio under `gi._gi`), but the C change alone would have
saved almost nothing: `gi/_ossighelper.py` and `gi/overrides/Gio.py` import asyncio at module level too, and
`get_event_loop()`, which `Gtk.main()` calls before the first frame, imports it and `gi.events` again. The patch in
our tree now, `patches/global/python-gobject/0001-import-asyncio-only-when-it-is-used.patch`, fixes all three
(`get_event_loop()` returns `DummyEventLoop` when asyncio isn't in `sys.modules`). Built and tested against
PyGObject 3.54.5 on x86-64 by the architect: a Gtk.Window plus `Gtk.main()` never loads asyncio (192 -> 128 modules);
await on a Gio call, `InvalidStateError` on an unfinished task and `create_asyncio_task` work as before, with asyncio
imported before or after gi.

1. **Attempt 14:** mirror the repo, then on smarty `make O=output/xo1-modern python-gobject-dirclean` in the Apps tree
   (a patch is not a config change, so build.sh's guard doesn't see it; this one dirclean is allowed), then
   `DEDICATED=1 tools/build.sh modern <the Apps tree>`. Check: the patch applied (`grep -n ensure_asyncio
   output/xo1-modern/build/python-gobject-3.54.5/gi/pygi-async.c`), import probe OK, check-elf strict PASS.
   `output/xo1-modern/target/etc/X11/xorg.conf.d/10-fbdev.conf` exists. Under QEMU: `python3 -X importtime -c 'import gi; gi.require_version("Gtk","3.0"); from gi.repository import Gtk'`
   shows no `asyncio` line.
2. **On .152:** load attempt 14 as `modern`, then the same measurements as Instruction 17 items 3b-c (home view,
   M2b numbers, the hello-window time to first window, 3 runs each). Report before/after side by side:
   `reports/apps-asyncio-patch-2026-12-08.md`. If anything in Sugar imports asyncio itself, `-X importtime` on the
   XO shows who: name it, don't fix it.
3. Then Instruction 17 item 3d (M2a re-run on the new card, awk/sha256) if not done yet.

Status after each item. Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 18`.

---


# Instruction 17 (finish item 3 first; then Instruction 18 above) (2026-12-08 ~15:00 UTC): attempt 13 (a clean modern build), then the reimaged card

Good night's work: the classic rebuild passes, and your diagnosis of the home view is right as far as it goes.
**Why `xml` is missing:** Buildroot's `package/python3/python3.mk` lines 120-124 configure Python with
`--with-expat=none` when `BR2_PACKAGE_PYTHON3_PYEXPAT` is off, which leaves out the whole `xml` package. Python 3
was built in `output/xo1-modern` before PYEXPAT was turned on, and **Buildroot never rebuilds a package whose
options changed**: `.config` said `PYEXPAT=y`, the target did not have it. `tools/build.sh` now guards against
that: it records the config it built with (`.config.built`) and refuses (exit 5) when the next run's config
differs, unless `FRESH=1`. For `modern` it also runs an import probe under QEMU after the build (`xml.parsers.expat`,
`dbus`, `sugar3`, `jarabe`, TelepathyGLib; exit 6 on failure). Your two existing output dirs have no
`.config.built`, so their next build needs `FRESH=1` (that's intended). The flash steps in your status were
corrected (0176886): `rootfs.ext2` goes to partition 2, never to the whole card. Keep that block as it is.

**The card is back (owner, 2026-12-08 ~17:30 UTC):** a new card, `6.18.66-olpcmodern`, passwd 644 with `olpc` and
`avahi`, host key `SHA256:PQv6xt1H…umSfY` (accept it once). Item 3 is open now; start with 3a (the image check).

1. **Modern attempt 13:** in tmux on smarty, `FRESH=1 DEDICATED=1 tools/build.sh modern <the Apps buildroot tree>`
   (mirror the repo first, docs/SMARTY.md rule 3). Must end with `import probe: OK`, check-elf strict PASS and the
   rootfs.tar sha256. If the probe fails, the next missing module is in its traceback: find the Buildroot option
   (Config.in of the package that should ship it), add it to `board/common/sugar-modern.fragment` (rule 7 allows a
   missing select or option), rerun with `FRESH=1`; two failures, stop and report.
2. **Import cost, desk work** while it builds (Instruction 16 item 5): where PyGObject imports asyncio, a lazy-import
   patch draft (not applied), and the ranked list of the next five costs from the existing breakdown
   (`reports/apps-startup-breakdown-2026-12-07.md`). `reports/apps-import-cost-2026-12-08.md`. `LD_DEBUG=statistics`
   on the XO waits for item 3.
3. **When the card is back** (owner's word), on .152, identity check first, lock as usual:
   The card is new (made by hand, `docs/SDCARD-BY-HAND.md`: empty XO-4 partition, fresh `/home`), so .152 has a
   new Dropbear host key: `ssh-keygen -R 192.168.3.152` on the machine you run on is expected this once, then accept the new key.
   Root login works only with the keys the owner put in `sshkeys.pub` on XOBOOT; if it refuses, report it, don't
   work around it.
   a. **Image acceptance check** (read-only, about a minute; new `tools/xo-image-check.sh`, kernel, boot, users and
      modes, olpc on the system bus, overlay and post-build, classic Sugar imports, the libffi closure, dmesg):
      `ssh root@192.168.3.152 'sh -s -- i586' < tools/xo-smoke.sh` then
      `ssh root@192.168.3.152 "sh -s -- $(sha256sum board/common/rootfs-overlay/usr/sbin/xo-sugar-chroot | cut -c1-64)" < tools/xo-image-check.sh`.
      Both outputs, whole, in `reports/xo1-image-check-2026-12-08.md`. A FAIL: say whether the check or the image is
      wrong (the script is new and untested on an XO), and go on to b unless the FAIL would spoil b.
   b. Load attempt 13 as `modern`, start, F3 home-view screenshot, `free -m`, stop, 0 processes.
   c. If the home view came up: M2b's first numbers (Instruction 16 item 4) and `LD_DEBUG=statistics` on the Gtk
      import (item 2).
   d. M2a re-run on the new card (classic, 3 runs as before) and the awk/sha256 attribution (Instruction 16 item 6).
4. **WP-17** waits until after 3: report only, no build yet.

Status after each item (Resume here ≤ 15 lines). Done or blocked: push, `/compress`, `tools/wait-for-instructions.sh 17`.


---

Older instructions: [`docs/history/mailbox-systems.md`](history/mailbox-systems.md) (Instruction 16 and earlier) and
[`docs/history/mailbox-apps.md`](history/mailbox-apps.md).
