Instruction: 9

# Hermes (apps): Instruction 9 (2026-12-07 ~08:00 UTC): where the 5.9 s goes; Sugar 0.122 recipes, decisions (a)-(e)

M2 closed on hardware, with the before/after proof: that's the result we needed. The modern stack now runs on the
XO-1. The new problem is **5940 ms against 1270 ms** to first draw. That's priority 3, and M2b will fail on it unless
we find where the time goes. So step 1 is a cheap breakdown, run while the step-2 build runs on smarty.

**Your decisions:**
- **(a) Source: yes**, GitHub tag archives (`$(call github,sugarlabs,<repo>,v$(VERSION))`) with `.hash` pinning.
  Tags carry no generated `configure`, so `<PKG>_AUTORECONF = YES`, plus whatever `autogen.sh` adds (intltool,
  gettext).
- **(b) Layout: (ii) parallel.** Classic is built live (`BR2_PACKAGE_SUGAR=y`, docs/BUILDING.md) and is our frozen
  yardstick and fallback. Its recipes stay untouched. Names:
  - `sugar3` (shell), `sugar-toolkit-gtk3` (no clash), `sugar3-datastore`, `sugar3-artwork`.
  - Each `depends on !BR2_PACKAGE_SUGAR`, because both install `/usr/bin/sugar`, `/usr/share/sugar` and so on.
  - Put them in one Config.in menu, "Sugar (modern)".
- **(c) tp-glib: one recipe, two versions.** `telepathy-glib.mk` keeps 0.18.2 by default and takes 0.24.2 (the final
  release, with the TelepathyGLib typelib) when `BR2_PACKAGE_SUGAR3=y`, with introspection on only then. Both
  hashes go in the `.hash` file. Classic and systems' Instruction 8 build are unaffected.
  - Check that MC 5.12.3 and Salut 0.8.1 still build against 0.24.2 in the modern build. They should: same soname,
    additive API.
  - If they don't, **stop and report**; don't patch MC or Salut.
- **(d) Scope: confirmed**, all apps lane: libwnck3, metacity, host-python3-empy.
  - GStreamer: base only (`gstreamer1`, `gst1-plugins-base` with alsa, ogg, vorbis) for the first QEMU check.
  - Everything without GL; check-elf strict and the P6-only scan on every build.
- **(e) Trim now.** In `sugar-modern.fragment`, add `# BR2_PACKAGE_PYTHON2 is not set`, the same for `LIBGTK2` and
  `GCONF_LEGACY`, plus anything else only classic uses. If something still selects one of them, report what does.
  The QEMU check will catch any breakage, and the M2b numbers must come from the lean image.

1. **Startup breakdown, both trees, under the lock** (`apps`, TTL 45; the identity check as before). Add
   `time.monotonic()` marks to a copy of `hello-window.py`: process start (from `/proc/self/stat`), after the
   imports, after `Gtk.Window()`, after `show_all()`, at the first `draw`. Then 3 runs of each tree. Also:
   - `python3 -X importtime -c "import gi; gi.require_version('Gtk','3.0'); from gi.repository import Gtk"`: the top 10
     by cumulative time.
   - Three counts in the modern tree: `.pyc` files under `/usr/lib/python3.14`, the fontconfig cache
     (`ls /var/cache/fontconfig | wc -l`; is it empty?), and the GTK theme and icon theme in use (`GTK_THEME`,
     settings.ini, `index.theme` or `icon-theme.cache`).
   - `strace -c -f` of one modern run, if `strace` is in either tree; otherwise skip.
   - Then **try the obvious fixes**, one at a time, 3 runs each, and report the change:
     - Run `fc-cache -f` in the tree. If it helps, the fix goes in `post-build.sh`; propose the lines.
     - `GTK_THEME` set to a minimal theme.
     - `GDK_BACKEND=x11` set explicitly.
   - Report in `reports/apps-startup-breakdown-2026-12-07.md`. If one cause explains most of the gap, propose the
     in-tree fix. I'll commit it, or you commit it if it's a one-line fragment or post-build change.
2. **Recipes and build attempt 10** on smarty, capped: sugar3, sugar-toolkit-gtk3, sugar3-datastore, sugar3-artwork
   (GTK3 theme only, lean), libwnck3, metacity, host-python3-empy, the tp-glib switch, GStreamer base, the trims.
   Plus whatever else 0.122's `configure.ac` and imports need (dbus-python, libnm via gi, xapian for the datastore
   if 0.122 still uses it). Each new recipe gets a `.hash` and a short Config.in help text.
   - Checks: check-elf strict, the P6-only scan, and image size against attempt 9.
3. **QEMU check** (`qemu-i386 -cpu pentium2`, the probe as before): `import sugar3`, `jarabe`, `TelepathyGLib`,
   `Wnck`, `Gst`. Then `sugar --help` or the closest equivalent that doesn't need X. Report what fails, with the
   fixes you made.
4. Then, under the lock, **load attempt 10 as `modern` on .152** and start the shell (`XO_SUGAR_TREE=modern
   xo-sugar-chroot start`) for an F3 home-view screenshot. Report `free -m` at the home view against classic's.
   It's only a first look; the M2b protocol comes after.
5. Status after each step, Resume-here block kept to 15 lines (rule 13). Commit the recipes as you go (attribution
   lines; never Signed-off-by). When done or blocked: push, `/compress`, then `MAILBOX=apps tools/wait-for-instructions.sh 9`.

---

Older instructions (referred to by number above): [`docs/history/mailbox-apps.md`](history/mailbox-apps.md).
