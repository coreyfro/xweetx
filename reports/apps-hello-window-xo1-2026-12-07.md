# hello-window measurements on XO-1 (.152) — 2026-12-07

Instruction 7 step 5. Lock: apps, TTL 45+20 min, taken/released cleanly; bootid
`86b9f89e-0ce3-4945-aecb-3790812f86a9` identical before and after every session — no reboots.
Identity check per rule 8 (interim): i586 ✓, /usr/sbin/xo-kernel ✓, IP 192.168.3.152 ✓.

## Classic tree (python2 / GTK2 / PyGTK) — 5/5 runs, COMPLETE

```
toolkit=gtk2 python=2.7 first_draw_ms=1270 rss_kb=22472 gl_maps=0 GDK_GL=-
toolkit=gtk2 python=2.7 first_draw_ms=1270 rss_kb=22608 gl_maps=0 GDK_GL=-
toolkit=gtk2 python=2.7 first_draw_ms=1270 rss_kb=22532 gl_maps=0 GDK_GL=-
toolkit=gtk2 python=2.7 first_draw_ms=1260 rss_kb=22576 gl_maps=0 GDK_GL=-
toolkit=gtk2 python=2.7 first_draw_ms=1260 rss_kb=22480 gl_maps=0 GDK_GL=-
```

**Medians: first_draw_ms = 1270 · rss_kb = 22532 · gl_maps = 0.**
(Cold first run was 2870 ms; the five batched runs settled at 1260-1270.)
gl_maps = 0 as expected for GTK2 without GL. The classic stack draws a real window on the
card's fbdev X server in ~1.3 s from process start, using ~22 MB RSS.

## Modern tree (python3 / GTK3 / PyGObject) — 0/5 runs, BLOCKED by two findings

The modern tree could not produce measurement lines today. Two distinct issues, in order of
discovery:

### Finding M1 — the image ships no fontconfig fonts (build gap)
As loaded from rootfs.tar (sha256 667293dd…e227e), `trees/modern/usr/share/fonts` contains
**0 TrueType/OpenType fonts** (only the X11 bitmap dir + fontconfig conf). The classic tree has
21 (DejaVu). Consequence with zero fonts: GTK3 label metrics degenerate → GDK requests a window
wider/taller than 32767 px (`Gdk-WARNING: Native Windows wider or taller than 32767 pixels are
not supported`, twice) → the X server rejects the configure → the window never maps → the `draw`
signal never fires → hello-window.py's `Gtk.main()` spins forever (first smoke run hung until my
300 s ssh timeout; I killed the orphaned pid 10666).
**Fix belongs in the build**: add a font package (e.g. DejaVu) to the modern fragment/defconfig so
the image can render text at all. Until then any GTK3 app with labels is unusable on this image.

### Finding M2 — SIGILL in the GTK3/GDK draw path even with fonts present (hardware blocker)
Workaround applied for diagnosis only (documented, reversible): copied the classic tree's 21
DejaVu TTFs into `trees/modern/usr/share/fonts/truetype/` (drive-local, non-destructive; the tree
now differs from its tar by exactly those files — `rm -rf …/truetype` restores it). fc-list then
worked inside the chroot. With fonts present, the run progressed further and died:

```
Illegal instruction            (exit 132 = SIGILL)
dmesg: traps: python3[10970] trap invalid opcode ip:b51ed038 sp:bf8bf44c error:0
```

faulthandler frame (both hello-window and the minimal reproducer):
```
Fatal Python error: Illegal instruction
  File "/usr/lib/python3.14/site-packages/gi/overrides/Gtk.py", line 1867 in main
  File "/tmp/hello-window.py", line 54 in <module>        (= Gtk.main())
Extension modules: gi._gi, cairo._cairo, gi._gi_cairo (total: 3)
```

**Isolation probes (all under lock, scripts left in trees/modern/tmp/ for reuse):**
| Probe | What it exercises | Result |
|---|---|---|
| A: `probe-cairo.py` | cairo ImageSurface + select_font_face("DejaVu Sans") + show_text — freetype/fontconfig/cairo-ft, **no X, no GTK, no pango** | **PASS** (`CAIRO_TEXT_OK`) |
| B: `probe-pango.py` | gi → Pango.Layout + FontDescription + PangoCairo.show_layout — **pango + harfbuzz shaping**, no GTK widgets, no X | **PASS** (`PANGO_OK 79 17`) |
| C: `probe-gtk.py` | minimal GTK3 Window + Box + Label, show_all(), draw-signal print, 2.5 s quit timer — **the full window/draw path on the card's X** | **SIGILL**, same frame (`Gtk.main()`) |

**What this rules in/out:**
- NOT an SSE instruction in any shipped ELF: check-elf PASSed the tree strictly (461 ELFs, 0 SSE),
  and I verified coverage independently — every ELF-magic file in target is one of the 461 scanned
  (filter gap: none).
- NOT cairo/freetype/fontconfig (probe A clean), NOT pango/harfbuzz (probe B clean).
- The fault ip (`b51ed038`) carries **no "in <file>.so[...]" suffix** in dmesg — unlike the
  classic tree's glib int3 traps which do resolve to libglib — i.e. the faulting address is in an
  **anonymous (non-file-backed) mapping**. Combined with #UD (page was executable, opcode invalid),
  the leading hypothesis is a **wild jump / memory corruption landing in an executable anonymous
  page** (READ_IMPLIES_EXEC-style heap/stack exec), inside the GTK3/GDK/XCB draw path — not a
  missing-ISA instruction. This is a hypothesis, not a proven diagnosis; confirming it needs
  core-dump capture (card core_pattern + ulimit) or gdb-level work — beyond Instruction 7's scope,
  filed for the architect.
- Probe C is a ~20-line minimal reproducer the architect can iterate on without hello-window.py.

## Session log (all times UTC, 2026-12-07)
- 05:13 identity OK, lock taken (apps, ttl 45), bootid recorded, chroot idle (0 procs), X up (pid 176).
- 05:14-05:15 rootfs.tar streamed smarty→drive, sha256 both ends identical (667293dd…e227e);
  `XO_SUGAR_TREE=modern xo-sugar-chroot load` → trees: classic modern; tar removed from drive.
- 05:15 hello-window.py copied to both trees' /tmp (classic copy initially 0 bytes — missing stdin
  redirect on my side; recopied, sha256 f953471c…98b verified both ends).
- 05:18 smoke 1 (modern, no fonts): Gdk >32767 warnings, then hang → killed orphan pid 10666.
- 05:25 fonts copied (M1 workaround); fc-list OK inside chroot.
- 05:26 smoke 2 (modern, with fonts): SIGILL exit 132; dmesg trap captured.
- 05:27 faulthandler run: frame = Gtk.main(); classic smoke: WORKS (2870 ms cold).
- 05:29 check-elf coverage verified on smarty (461/461, no filter gap).
- 05:32 **5 classic runs: complete** (lines above); probe A pass; lock released; bootid unchanged.
- 05:33-05:34 lock retaken (ttl 20): probes B (pass) and C (SIGILL, minimal reproducer); released.
- Card state left: both trees loaded, classic mounted at /mnt/xosugar, 0 chroot processes,
  lock free, probe scripts + hello-window.py in both trees' /tmp, 21 DejaVu fonts in modern tree
  (M1 workaround — remove to restore tar-fidelity).