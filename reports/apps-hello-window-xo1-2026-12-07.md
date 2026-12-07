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

## M1/M2 resolved? — YES, both (2026-12-07 07:12 UTC, Instruction 8)

The architect's fixes landed in `2bbd853`: `BR2_PACKAGE_DEJAVU` in sugar-modern.fragment (M1) and
`patches/global/libffi/0002-x86-emit-endbr32-in-closure-trampolines-only-with-CET.patch` (M2).
The M2 diagnosis matches every piece of evidence above: libffi 3.4.8 writes `endbr32`
(`f3 0f 1e fb`) at the start of every dynamic i386 closure trampoline even without CET; the Geode
LX does not decode the `0F 1E` hint-NOP space → #UD on the first closure call; PyGObject routes
every Python callback through a closure; trampolines live in anonymous executable pages (the
file-less dmesg ips); the GTK fault ip's page offset `0x038` = the third 28-byte closure slot
(0, 0x1c, 0x38). Cairo/pango have no callbacks → probes A/B passed. qemu's pentium2 executes
endbr32 → the build-time checks never saw it.

### Build — attempt 9 (smarty, 06:54:23→~06:59 UTC, capped scope, JLEVEL=4)
- libffi rebuilt from the **patched** source: `build/libffi-3.4.8/src/x86/ffi.c` carries the
  `#ifdef ENDBR_PRESENT` / `0xfb1e0ff3` / `0x90909090` block; `.stamp_patched` present. The
  "Applying 0002" log line is NOT in the attempt-9 log: a first launch (06:53:02) had already
  built, patched and installed libffi (stamps 06:53 UTC) before I killed it — that kill was my
  own `pkill -f "make O=…"` pattern matching its own ssh shell (exit 255), and its log was lost
  to a relative tee path. The relaunch found libffi up-to-date and regenerated the image with
  DejaVu. Verified on the artifact instead of the log:
- Shipped `libffi.so.8.1.4` (38,164 B, md5 `f53d3bb137c285ee6e8f4cac6609eb32`): endbr32
  mnemonic count **0**; `0xfb1e0ff3`-in-disassembly count **0** — explained: the patched
  `ffi_prep_closure_loc` writes the dword `0x90909090` (four 1-byte NOPs, same size/layout)
  instead, which appears exactly once in the disassembly; raw `f3 0f 1e fb` byte scan of the
  file: **0**. Same md5 inside rootfs.tar and on the loaded card tree (card-side byte scan: 0).
- DejaVu: **21** font files in `target/usr/share/fonts/dejavu` (22 tar entries). Loaded tree
  shows them; my manual `truetype` workaround copy is gone (the reload emptied the tree —
  tar-fidelity restored).
- check-elf strict, correct invocation (`XO1_OUT=output/xo1-modern … check-elf.sh . xo1`):
  **scanned 461 ELF files; SSE problems: 0; half-float imports: 0; PASS**. (A first run today
  with a wrong argument shape scanned 0 files and printed a vacuous PASS — caught, rerun.)
- New `rootfs.tar`: **156,559,360 B**, sha256
  `e113e6fe53aae0b4a259eaefa4ff9be0ab8e83793577b6b8435a5faa82a1ece5` — identical smarty↔card.
  bzImage unchanged (Dec 6 18:55). Loaded tree: 151.1M, drive 26.3G free.

### Step 2 — P6-only byte scan (endbr32 / nopl / nopw in every ELF under target/)
**Zero nonzero files**: none of the 461 ELFs disassembles to a single `endbr32`, `nopl` or
`nopw`. Positive control proving the scan mechanism works: plain `nop` (0x90) hits in the
thousands — top files: NetworkManager 6380, libgtk-3 5426, libpython3.14 4171,
libgtk-x11-2.0 3528, libstdc++ 3492, libnm 2558. Conclusion: no further P6-only instruction
landmines in this build. (Extending check-elf itself = systems' WP-17; reported only.)

### On the XO-1 (lock apps TTL 45; identity i586 + xo-kernel + .152 ✓; bootid 86b9f89e-… before AND after)
- **ctypes closure proof, OLD tree (pre-reload):** `python3 -c "import ctypes; print(ctypes.CFUNCTYPE(ctypes.c_int)(lambda: 7)())"`
  → **exit 132 (SIGILL)**, nothing printed. dmesg: `traps: python3[11614] trap invalid opcode
  ip:b7705008 sp:bf88d49c error:0` — again no file suffix (anonymous trampoline page), a
  different ip from the GTK crash, same signature. Cause confirmed on hardware.
- Reload (tar sha256 both ends, load, tar removed), then:
- **ctypes closure, NEW tree:** prints **7**, exit 0.
- **probe-gtk.py** (the Instruction-7 SIGILL reproducer, re-staged after the reload wiped it):
  `DRAWN` + `C_DONE`, exit 0.
- **5 modern hello-window runs** (`DISPLAY=:0 GDK_GL=disable`, same protocol as Instruction 7):

```
toolkit=gtk3 python=3.14 first_draw_ms=5940 rss_kb=34404 gl_maps=0 GDK_GL=disable
toolkit=gtk3 python=3.14 first_draw_ms=6000 rss_kb=34444 gl_maps=0 GDK_GL=disable
toolkit=gtk3 python=3.14 first_draw_ms=5930 rss_kb=34180 gl_maps=0 GDK_GL=disable
toolkit=gtk3 python=3.14 first_draw_ms=5920 rss_kb=34500 gl_maps=0 GDK_GL=disable
toolkit=gtk3 python=3.14 first_draw_ms=5940 rss_kb=34508 gl_maps=0 GDK_GL=disable
```

  **Medians: first_draw_ms 5940 · rss_kb 34444 · gl_maps 0.** Beside classic (1270 / 22532 / 0):
  modern first draw ≈**4.68×** slower, RSS ≈**1.53×**, zero GL maps — with remarkably tight
  variance (draw spread 80 ms over all five runs; RSS spread 328 KB; the classic cold run was
  2870 vs warm 1270). The gate run before the batch: 5900 ms / 34184 KB — the first modern
  measurement line ever produced on the XO-1.

### Session log addendum (06:52–07:12 UTC)
- 06:52 Instruction 8 read; rsync; first launch 06:53:02 self-killed by my pkill pattern
  (exit 255, no state damage); relaunched clean 06:54:23 with absolute log path.
- 06:58 post-image reached; 07:00-07:05 checks above; 07:04 P6 scan; 07:05 control scan.
- 07:05:47 identity + lock + bootid; ctypes OLD tree → SIGILL 132, dmesg ip b7705008.
- 07:09 tar transfer (sha256 both ends) + reload + tree verify; hello-window.py recopied,
  sha256 `f953471ce4d212d0a291ffd8be02fb9f634eeb8eab82f80baec592e67e71098b` both ends.
- 07:10 ctypes NEW → 7; probe-gtk → DRAWN/C_DONE; gate run 5900 ms.
- 07:11 five runs complete, exit 0 each; bootid unchanged; no new traps; **lock released**.
- Card state now: trees classic + modern (modern = faithful attempt-9 tar, 151.1M, DejaVu from
  the image, patched libffi); hello-window.py + probe-gtk.py in modern tree's /tmp; lock free.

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