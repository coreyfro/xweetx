# B5 GREEN — Write stack (AbiWord + Write activity) builds end-to-end — 2026-12-13

**Result: attempt 8 GREEN at 16:56 PST** (tmux `v02write-r8`, started 16:50, FRESH guard passed,
DEDICATED -j12/24G). The v02write experiment image carries the full Write stack with all gates
passing. Per A-37 ("then one v02 rebuild with these three fixes plus Write if B5 is green"), the
B5 delta is folded into `board/common/sugar-v02.fragment` (commit of this report) and the v02
rebuild is kicked off behind it.

## Evidence (log `~/Build/Apps/build-logs/v02write-attempt8-20261213.log` on smarty)

- All three approved abiword patches applied in order (log lines 50/53/56):
  1. `0001-goffice-bits-G_OBJECT-cast-for-glib-type-preserving-g_object_ref.patch`
  2. `0002-ut-jpeg-cast-the-fill-input-buffer-return-to-boolean.patch`
  3. `0003-xap-dialog-nul-init-the-window-name-buffer.patch`
- `sugar-activity-write v101` fetched (sha256 a4a50b15… matches the recipe), patched, built,
  installed to target (log lines 16019-16025).
- Target activities: Calculate, Chat, Maze, Memorize, Paint, TurtleBlocks, **Write** (7).
- Target abiword plugins: `loadbindings.so`, `opendocument.so`, `openxml.so` — exactly the
  requested minimal set; rsvg dropped (wall #7 fix, a6a1dfb).
- Gates, all PASS (log tail):
  - check-elf: 529 ELF files scanned; SSE problems 0; half-float imports 0; 3DNow! 0
  - import probe: OK
  - **write-stack probe: OK** (Abi-3.0 typelib loads under qemu-i386 pentium2)
  - ssl probe: OK (OpenSSL 3.6.2)
  - kernel config check ok (MSR, IOPL/IOPERM, DEVMEM, STRICT_DEVMEM on; IO_STRICT off)
  - rootfs.tar sha256 `5ddd670c60a441ddea1c56dbef64a975eebd309c317d52031ca83cd7111aac16`
  - rootfs.ext2 sha256 `dc856c150cb595ad1f305f0d6a5527b0cbc548f8be13c15b82e68e5101007392`
  - rootfs.tar size 317,347,840 bytes (~302.6 MiB)
- No SD image from this flavour (by design; the v02 rebuild produces the SD image).

## Attempt table (walls 1-8, per A-38's record request)

| # | Died on | Fix | Commit |
|---|---------|-----|--------|
| 1 | glib2 dependency token in gsf.mk/wv.mk | libglib2 token + explicit select | 64a5451 |
| 2 | abiword autoreconf (ACLOCAL_AMFLAGS) | align with AC_CONFIG_MACRO_DIRS | 602895d |
| 3 | boost missing (3rd unconditional dep) | BR2_PACKAGE_BOOST header-only | dd29f1d |
| 4 | goffice go-combo-box.c:176 (GCC 14 G_OBJECT cast) | 0001 patch, implicit upconvert | d19ab09 |
| 5 | ut_jpeg.cpp:105 boolean/enum (GCC 14) | 0002 patch, static_cast<boolean>(1) | 83d7717 |
| 6 | xap_Dialog.cpp window-name buffer | 0003 patch, NUL-init + --disable-default-plugins | cf0c5a9, 17980e2 |
| 7 | rsvg plugin (plugin.m4 blanks RSVG under gtk) | drop rsvg from --enable-plugins | a6a1dfb |
| 8 | — GREEN 16:56 — | — | — |

Record correction carried from the 16:52 status: cf0c5a9's earlier "fully rebuilt green" overclaimed
(the 16:21 stamps installed only opendocument.so + openxml.so); attempt 8 is the first run that built
the whole stack past every wall, so the table above rests on attempt 8's log alone.

## Notes

- Spell checking stays off by absence (no enchant in the tree) — unchanged by the fold.
- ~90 MB of unused boost headers land in target (header-only dep; BOOST_REMOVE_TARGET_LIBRARIES
  keeps libboost_* off). Trimming is a post-green size pass — architect's call, noted in the
  fragment comment; not done here (changing it now would need another rebuild cycle).
- SVG rendering goes through gdk-pixbuf/librsvg at runtime (loader registration to verify on the
  card), since the rsvg *plugin* is gone.
- The three A-37 fixes ride the v02 rebuild automatically: toolkit-gtk3 0006 (network.py) and
  sugar3 global 0005 (Journal title edit) are already proven applied in this same log (lines
  14910, 16740); terminal 0001 (environ guard) applies when the Terminal activity builds in v02.

## Next

- BUILD: `FRESH=1 DEDICATED=1 tools/build.sh v02` kicked off (this run) — the A-37 rebuild:
  Terminal + Read + Write + the three fixes, SD image via mk-v02-sdimage.sh. No card is written
  until that build is green; the owner writes it (A-37).