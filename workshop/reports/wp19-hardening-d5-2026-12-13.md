# WP-19 prep, D5: hardening defaults — what is on, and what each costs

Instruction 43, desk-lane item D5 (2026-12-13). **Numbers only; no config, fragment or image
change was made.** The security trade-off is the owner's (WP-19). Measured read-only from the
smarty build tree (`output/xo1-v01`; the running B3 `xo1-v02term` build was not touched);
toggle experiments ran in `/tmp/d5-hardening` on smarty.

## 1. What our config actually has

| Feature | Config | State |
|---|---|---|
| PIE | `BR2_PIC_PIE=y` (v01, v02, v02term — identical cluster) | **ON**; baked into the toolchain: every gcc link passes `-fPIE -pie` by default (`gcc -###` evidence) |
| Full RELRO | `BR2_RELRO_FULL=y` | **ON**; baked in: every link gets `-z relro -z now`; only explicit `-Wl,-z,norelro -Wl,-z,lazy` removes them |
| Stack protector | `# BR2_ENABLE_SSP is not set` | **OFF** — ~~and unusable on musl~~ **CORRECTED, see Errata E1/E2**: musl exports `__stack_chk_fail`/`__stack_chk_guard`; blocked by the missing `_local` alias + no libssp for single-step builds |
| `_FORTIFY_SOURCE` | needs glibc (`.config` comment: "Fortify Source needs a glibc toolchain and optimization") | **OFF; a no-op on musl**: objects compiled with and without `-D_FORTIFY_SOURCE=2` are byte-identical (md5 `46b93b762258d56e2dfd8a31a314ad15`) |

Provenance: `board/common/sugar-*.fragment` contain **no** hardening lines — everything above is
Buildroot defaults plus how the toolchain was configured. Toolchain: GCC 14.3.0, musl 1.2.6,
`BR2_GCC_TARGET_ARCH="geode"`, `BR2_OPTIMIZE_2=y` (-O2), `BR2_TARGET_OPTIMIZATION=""`.

## 2. Shipped v0.1 binaries (ground truth, `output/xo1-v01/target`)

| Binary | ELF type | GNU_RELRO | BIND_NOW | `__stack_chk_fail` refs |
|---|---|---|---|---|
| `usr/bin/python3.14` | DYN (PIE) | yes | yes | 0 |
| `usr/bin/Xorg` | DYN (PIE) | yes | yes | 0 |
| `bin/busybox` | DYN (PIE) | yes | yes | 0 |

BIND_NOW + full RELRO means every dynamic relocation is resolved **at load time, on every
start** — the WP-19 "full RELRO binds every symbol at load; GTK has thousands" concern,
quantified for the Geode LX 433 MHz:

| Object | Dynamic relocations |
|---|---|
| `libpython3.14.so` | 19,101 |
| `libgtk-3.so.0` | 6,072 (3,765 R_386_RELATIVE + 2,242 JUMP_SLOT + 64 GLOB_DAT + 1 R_386_32) |
| `libglib-2.0.so.0` | 436 |
| `python3.14` executable | 13 |
| **Core stack total** | **≈ 25,622** |

## 3. Measured size costs

Method: the cross compiler (`i586-buildroot-linux-musl-gcc` 14.3.0), `-O2` (what
`BR2_OPTIMIZE_2` passes), four real translation units from `build/python3-3.14.5`, plus a
hello-world for link-stage effects. Baseline = today's defaults (PIE codegen, no SSP, no
FORTIFY). Outputs went to `/tmp/d5-hardening` only.

### PIE (compile: default vs `-fno-pie`)

| TU | File-size Δ | .text Δ |
|---|---|---|
| `Objects/object.c` | +8,580 B (+14.5%) | +2,642 B (+7.7%) |
| `Objects/unicodeobject.c` | +44,004 B (+8.2%) | +32,595 B (+8.0%) |
| `Python/marshal.c` | +5,568 B (+10.8%) | +1,575 B (+4.3%) |
| `Objects/listobject.c` | +10,140 B (+13.4%) | +5,039 B (+9.8%) |

Link stage (hello-world): PIE 15,632 B, ET_DYN, 15 relocs vs non-PIE 15,344 B, ET_EXEC, 6
relocs → **+288 B (+1.9%)** for the codegen/link difference (both variants carried the
toolchain's relro+now defaults, so this isolates PIE alone).

### Full RELRO + BIND_NOW (link stage)

- **File size**: bare link (no relro/now) 11,704 B vs relro-carrying 15,344 B on
  hello-world = **+3,640 B (+31%)** — almost entirely the GNU_RELRO segment's
  page-alignment padding (the RELRO region must end on a page boundary; the linker pushed the
  RW segment from file offset 0x2094 to 0x2ee8), plus one program header (~56 B) and two
  dynamic tags (BIND_NOW, FLAGS_1; ~16 B). Bound: ~4 KB per binary — negligible for
  multi-MB libraries (libgtk-3: +0.07%), a few percent for small ones.
- **Run time**: mprotect read-only after load (cheap); the real cost is BIND_NOW resolving
  the ~25,622 relocations (section 2) at every start — it lands in WP-19's boot-to-home-view
  metric, not in file size.

### Stack protector

- Unusable on musl today (section 1) → real cost now: **N/A**.
- Hypothetical, if a guard implementation were supplied: `object.c` .text +572 B
  (+1.6% over the PIE baseline), file +868 B.

### `_FORTIFY_SOURCE`

- Byte-identical objects on musl (md5 match): **0 bytes, 0 effect**. glibc-only feature.

## 4. Notes for the owner's trade-off decision (no recommendation here)

- On today: PIE + full RELRO/BIND_NOW. Off, and staying off without a toolchain/libc change:
  SSP (**see Errata E1/E2** — blocked by the missing `_local` alias and absent libssp for
  single-step builds, not by a missing guard implementation; the v02read libhandy build now
  proves SSP works via the shim + separate compile/link steps) and FORTIFY (glibc-only).
- Turning any of these off is an image change → architect's call (rule 12); per WP-19 the
  security trade-off itself is the owner's.
- Exact whole-image numbers would need two full builds (hardened vs not) A/B-ed on .152 per
  the WP-19 method — a build-lane item if the owner wants them; not done here.

## Appendix — reproducibility

- Compile toggles: `$G -O2 [-fno-pie | -fstack-protector-strong | -D_FORTIFY_SOURCE=2] -c
  build/python3-3.14.5/<file>.c -I<src> -I<src>/Include -I<src>/Include/internal
  -I<src>/Include/cpython -DPy_BUILD_CORE`, where `$G` =
  `~/Build/Apps/buildroot/output/xo1-v01/host/bin/i586-buildroot-linux-musl-gcc`.
- Link variants of a 5-line stdio program with/without `-fno-pie -no-pie -Wl,-z,norelro
  -Wl,-z,lazy`; inspected with the same toolchain's `readelf`/`nm`/`size`.
- Config evidence: `output/{xo1-v01,xo1-v02,xo1-v02term}/.config` (identical hardening
  cluster); `gcc -Q --help=target`, `gcc -dM -E`, `gcc -###`.
- Artifacts: `/tmp/d5-hardening/` on smarty (objects, test apps, error logs). Build tree
  untouched; B3 attempt 3 (tmux `v02term-r3`) untouched — ninja [591/934] compiling libgtk-3
  at 05:38 PST, log growing.
---

## Errata — 2026-12-13 (after A-32 + B4 attempt 2)

The architect's A-32 note and the libhandy build saga on v02read exposed errors in this
report and in the shim history. Everything below is re-measured on smarty; commands and
outputs are reproducible.

### E1 — "musl exports zero __stack_chk_* symbols" is WRONG (§1 table, §4)

`readelf --dyn-syms <sysroot>/lib/libc.so` on **both** output trees (xo1-v01 and
xo1-v02read, i586-buildroot-linux-musl, musl 1.2.6):

    202: 00042370     2 FUNC    GLOBAL DEFAULT    8 __stack_chk_fail
    422: 000b3d00     4 OBJECT  GLOBAL DEFAULT   17 __stack_chk_guard

musl **does** export the guard pair. What it does **not** export is
`__stack_chk_fail_local` — the variant this toolchain's i386/geode SSP codegen references
(old i386 convention). The original measurement ("dynamic and static nm counts: 0") must
have counted only the `_local` variant (or the wrong file) and generalized to the family.
So §1's "OFF — and unusable on musl" and §4's "SSP (musl has no guard)" overstate: SSP on
musl is blocked by the missing `_local` alias and by libssp's absence for single-step
compile+link (E2) — not by a missing guard implementation.

### E2 — `-lssp` was never the real blocker (§1 table)

"linking -fstack-protector-strong fails (ld: cannot find -lssp)" was true for my
single-step compile+link probe, but it misdiagnosed meson-built packages:

- Buildroot's gcc ships **no** libssp anywhere in the toolchain (`find` = 0 files).
- The driver adds `-lssp` only when SSP is used in the **same** step as linking;
  meson/ninja compile and link separately → libhandy's real link command carries no
  `-lssp` (verified in its ninja link line).
- The actual linker failure for libhandy was the unresolved `__stack_chk_fail_local`
  reference — hence the shim.

### E3 — Full libhandy shim iteration history (A-32 asked for every iteration + cause)

Patch: `package/libhandy/0001-musl-stack-chk-fail-local-shim.patch` (xweetx repo):

| Step | Commit | Change | Actual failure cause |
|---|---|---|---|
| 0 | 8bd4dc7 | first hand-written shim patch | — |
| 1 | 30b85ec | fix hunk line counts | apply failed: header claimed 6 context lines, body had 7; new-file count 16 vs 18 (hand-count error) |
| 2 | 67349da | add trailing newline | apply failed: "unexpectedly ends in middle of line" (no final newline) |
| 3 | c62b8ae | regenerate with real `diff` | apply needed fuzz 1 — hand-written context did not match byte-exact and Buildroot applies with -F0; regenerated from a fresh 1.8.3 extract, verified with Buildroot's exact flags |
| 4 | 180ba01 | declare before define | build failed: `-Werror=missing-declarations` — `__stack_chk_fail_local` used before declaration; `hidden` attribute moved onto the declaration |
| 5 | — | (no code change) | libhandy 1.8.3 **built + target-installed cleanly** |
| 6 | 9bf1f4f | `LIBHANDY_INSTALL_STAGING = YES` | not a shim issue: evince configure failed "Run-time dependency libhandy-1 found: NO" — Buildroot 2026.02 defaults `_INSTALL_STAGING` to NO (opt-in per package; pattern libgtk3.mk:15). .pc/headers/libs landed only in target/; evince's meson reads pkg-config from STAGING_DIR. |

### E4 — A-32 gate: PASS (measured)

`readelf --dyn-syms output/xo1-v02read/target/usr/lib/libhandy-1.so.0`:

    63: 00000000     0 OBJECT  GLOBAL DEFAULT  UND __stack_chk_guard
    346: 00000000     0 FUNC    GLOBAL DEFAULT  UND __stack_chk_fail

Both guard symbols are UNDEFINED in the built library (resolved from musl's libc at load —
exactly what A-32 asked for); no `_local` reference appears in the dynamic symbol table
(the shim satisfies `_local` internally as a hidden symbol). SSP works on this toolchain
for meson-built packages.
