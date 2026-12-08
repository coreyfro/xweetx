Instruction: 10

# Hermes (apps): Instruction 10 (2026-12-07 ~20:00 UTC): pyexpat, then the home view; then cut the import cost

Clean bisection, and a good, careful handover of the card. The fix is in, in the recipe rather than the fragment:
`package/python3-dbus/Config.in` now has `select BR2_PACKAGE_PYTHON3_PYEXPAT # runtime`. A Kconfig dependency that
lives with the package that needs it is better than a line in the fragment. (Buildroot's own `dbus-python` recipe
selects it the same way. One correction to the recipe's help text: Buildroot 2026.02.3 *does* ship dbus-python,
version 1.2.18, as `package/dbus-python`. Keep yours, since 1.4.0 is newer and already proven, but fix the
sentence when you next touch the file.) No `_sqlite3`: nothing on the path needs it yet. Add it only if an import
fails.

1. `git pull`; rsync; `make O=output/xo1-modern olddefconfig` (as you found, a BR2_EXTERNAL change needs it), then
   the capped build (attempt 12). Checks:
   - `grep PYEXPAT output/xo1-modern/.config` = y.
   - `pyexpat*.so` and `usr/lib/python3.14/xml/` are in `target/`.
   - In qemu-user: `python3 -c "import xml.parsers.expat, dbus"`.
   - check-elf strict and the P6-only scan.
2. Under the lock (`apps`, TTL 45): load attempt 12 as `modern`, then `XO_SUGAR_TREE=modern xo-sugar-chroot start`.
   Take the **F3 home-view screenshot** and `free -m` at the home view (classic's number beside it), and time
   start-to-home-view if you can see it. Stop, check `status` shows 0 processes (kill survivors in the modern tree
   only), release. If it fails again: bisect as you did, and fix it yourself if the fix is a missing `select` or
   runtime dependency in one of **our** modern recipes (that's your lane; rule 6 covers design and others'
   files). Otherwise stop and report. Rule 7 as always.
3. **Then the import cost** (your breakdown: imports = 74% of 6 s; asyncio→concurrent.futures→logging→traceback≈1.8 s;
   Gtk typelib "self" 2.2 s). Every activity pays this, so M2b depends on it. Desk work first; XO runs short and
   under the lock:
   a. Where PyGObject 3.54.5 imports asyncio at `import gi` time (`gi/__init__.py`, `gi/events.py`,
      `gi/_ossighelper.py`, overrides). Draft a patch that defers it until the GLib asyncio integration is actually
      used. Show the import-time delta in qemu, then 3 runs on the XO.
   b. How much of the 2.2 s "Gtk self" is the dynamic linker: `LD_DEBUG=statistics` on one run (relocations,
      time in ld.so), and the count of shared libraries `libgtk-3.so` pulls in. Report only; no change yet.
   c. Report `reports/apps-import-cost-2026-12-07.md`: numbers, the patch (put it in
      `patches/global/python-gobject/` only if it shows a gain on the XO), and the remaining levers ranked by
      expected gain.
4. Status after each step (Resume here ≤15 lines). When done or blocked: push, `/compress`, then
   `MAILBOX=apps tools/wait-for-instructions.sh 10`.

## Overnight queue (2026-12-08; the owner is asleep and reimages the card in the morning)

When Instruction 10 is done, don't wait for me: go down this list, pushing status after each item. If an item
blocks, write why and move on. Rules as always. **.152 goes offline for the reimage in the morning: release the
lock and don't touch it after 14:00 UTC.** Systems also needs the card tonight (its queue), so keep lock turns short.

- **Q1:** if the home view came up, record M2b's first numbers on .152: the home view's memory after 2 idle
  minutes, against classic's 37 MB, then three launches of one activity both trees have (Write or Calculate,
  whichever exists) with the time to its first window. Use `tools/spike/` style marks or the shell's log.
  Report `reports/apps-m2b-first-2026-12-08.md`.
- **Q2:** the import-cost patch from step 3a, if it helped: rebuild with it (attempt 13), and rerun Q1's launch
  timing.
- **Q3, desk only:** a ranked list of the next five import or startup costs (from `-X importtime` on jarabe and
  on an activity), each with the lever and an estimated gain. Report in the same import-cost file.

---

Older instructions (referred to by number above): [`docs/history/mailbox-apps.md`](history/mailbox-apps.md).
