# D22 — WP-17: 3DNow! inventory of the shipped v02chat packages

**Task:** D22 (TASKS.md, A-87): inventory the shipped packages with their own 3DNow! code paths
(configure options, runtime detection) from the v02chat build tree; for each, what enabling it
would take; enable nothing.
**Run:** cron-1730, 2026-12-17 ~18:00 PST. Instruction 44. Read-only: no config changed, no build run.
**Tree of record:** smarty `~/Build/Apps/buildroot/output/xo1-v02chat` — the N26 build tree
(intact: 22 G, 312 package dirs), which produced the current v0.1 candidate
`sdimage-v02chat-edcc9629` (sha256 `edcc9629…`, SHA256SUMS OK, VERDICT PASS).
**Build log of record:** smarty `~/Build/Apps/build-logs/n26-v02chat-2026-12-17.log`
(launch 20:40:31Z line 1; `build.sh exit 0` line 250350; `VERDICT: PASS` line 250367).

## 1. Bottom line

**Nothing in the v02chat image carries a 3DNow! instruction, and no shipped package has an
enableable 3DNow! path worth taking.** The owner's WP-17 preference ("XO-1 keeps 3DNow! if it
gives real gains") currently has no target in the package set: the one genuine 3DNow! code path
found anywhere in the tree (GStreamer tvtime deinterlace) belongs to a plugin that is not in the
image, and the compiler is already allowed to emit 3DNow! (it just never gets a reason to).
Recommendation: take nothing for v0.1; revisit under WP-19 (performance pass) only if a measured
workload ever needs it — per WP-17, any enabling needs a gain measured on .152 first (owner/architect call).

## 2. Method

1. **Ground truth (what ships):** `scripts/check-elf.sh` ran inside the N26 build
   (post-image probe). Log line 250315:
   `xo1: scanned 568 ELF files; SSE problems: 0; half-float imports: 0; 3DNow! instructions: 0`.
   Detection (check-elf.sh, from tools/scan-3dnow-draft.sh): objdump-disassembly pattern for
   `pf*` / `pi2f*` / `femms` mnemonics in every executable/`.so`/`.ko` under `target/`.
2. **Source audit (what could):** recursive case-insensitive grep across all 312 dirs of
   `output/xo1-v02chat/build/` for (a) the word `3dnow`, (b) 3DNow! asm mnemonics
   (`femms|pi2fw|pf2iw|pfnacc|pfncvt|pfi2f|pfavg|pfbadd`), (c) runtime CPU-detection markers
   (`X86_FEATURE_3DNOW|cpu_has_3dnow|0x80000001`). Hits classified real-path vs artifact;
   shipped (present under `target/`) vs build-only/toolchain.
3. **Configure-flag audit:** the full N26 log for `--enable-3dnow` / `-m3dnow` / `--with-3dnow`
   passed to any package: the only 4 matches are GCC's own header-install lists
   (`mm3dnow.h` is a standard i386 header, installed unconditionally — log lines 20784/21535/
   33263/37577). **No package was given a 3DNow! option.**
4. **Toolchain capability:** `i586-buildroot-linux-musl-gcc -Q --help=target` on the N26 tree:
   defaults `-march=geode -mtune=pentium`; under geode, `-m3dnow [enabled]`, `-m3dnowa [enabled]`,
   `-msse [disabled]`. 3DNow! codegen is allowed by default; SSE is not (Geode LX has neither SSE;
   it has 3dnow/3dnowext — check-elf.sh header).

## 3. Inventory — every 3DNow!-relevant hit in the tree, classified

| Package (version) | Shipped? | Classification | Detail |
|---|---|---|---|
| gst1-plugins-good 1.24.13 | yes (19 plugins in `target/usr/lib/gstreamer-1.0/`) | **REAL path, but its plugin is NOT shipped** | `gst/deinterlace/tvtime/greedyh.c:686-694` defines `IS_3DNOW` + SIMD variants, `:976-978` runtime `cpu`-feature dispatch — a genuine runtime-detected 3DNow! path. The deinterlace/tvtime plugin itself is not among the 19 shipped `.so`s (checked: no deinterlace/tvtime/greedy lib in target/). |
| gmp 6.3.0 | yes (`libgmp.so.10.5.0`) | asm backend, **no 3DNow! kernel selected; nothing to enable** | Has 3DNow!-era asm dirs (`mpn/x86/k6`, `k7` + READMEs discussing 3DNow hardware) and `femms_available_p` emms-cleanup machinery (`mpn/x86/x86-defs.m4:486,516`). But configure for this target picked `path= x86/pentium x86 generic` (config.log) — the MMX/generic paths, not k6/k7. There is no `--enable-3dnow` to flip; k6/k7 are AMD-K6/K7-tuned, not Geode. Ships 0 3DNow! (check-elf). |
| pixman 0.46.4 | yes | artifact | Single hit is a comment: `pixman/pixman-mmx.c:295` ("… 3DNow!, and unavailable at the time of …"). Pixman's SIMD is MMX/SSE; no 3DNow! path. |
| metacity-gtk3 3.58.0, libidn2 2.3.8, libunistring 1.4.2 | yes | artifact | gnulib `host-cpu-c-abi.m4:44` boilerplate (CPU-name lists in configure macros). |
| util-linux 2.41.4 | yes | artifact | `tests/expected/lscpu/*` fixtures (lscpu prints a "3DNow!" flag name in its expected output). |
| olpc-dcon 1.0 | yes (kernel module) | artifact | Hits are inside `.o.cmd` saved-command build artifacts, not source. |
| libopenssl 3.6.2, xlib_libX11 1.8.12, pcre2 10.47 | yes | artifact | Generic `0x80000001` extended-CPUID reads (feature-word parsing); none of them USE 3DNow!. |
| libpsl 0.21.5 | yes | artifact | Same gnulib/m4 class (1 hit). |
| linux 6.18.66 / linux-headers | kernel (not a target/ ELF) | out of scope, noted | Kernel hits (1583 + cpuid) are ISA-support code: CPUID feature bits, FPU/XSTATE context handling for 3DNow! state. Not a tunable package code path; check-elf's scope is `target/` ELFs by design. |
| gcc-final / host-gcc-* / binutils / qemu / gmp-host | toolchain | excluded | The ISA tables, intrin headers (`mm3dnow.h`) and emulators that legitimately know the ISA. |

## 4. What enabling it would take (for the record — nothing was enabled)

1. **gst tvtime deinterlace (the only real path):** (a) get the deinterlace plugin set into the
   image (buildroot package/config change — rule 12, architect's call); (b) compile with the
   `IS_3DNOW` branch (source-level guard, no configure knob found); (c) the runtime CPU dispatch
   would then select it on the Geode LX. Value: video deinterlace only — off the v0.1 critical
   path (shell + reference activities). Per WP-17, enabling requires a measured gain on .152.
   **Recommendation: skip for v0.1; park under WP-19.**
2. **gmp:** nothing to enable — the selected `x86/pentium + generic` paths are the right ones for
   an i586-class target; the k6/k7 dirs are AMD-family-tuned and were correctly not selected.
3. **Compiler level:** already permissive (`-m3dnow`/`-m3dnowa` enabled under `-march=geode`).
   Any future 3DNow! win would come from code that uses the ISA (a library kernel or hand-written
   asm), not from a flag change. Note: WP-17's premise "the XO-1 build already uses -march=geode"
   holds at the toolchain level (`.config.built`: `BR2_x86_geode=y`, `BR2_GCC_TARGET_ARCH="geode"`;
   gcc configured `--with-arch="geode"`). The `-march=i486` strings in the build log (1423×) are
   **musl-internal only** — musl's configure probe ("checking whether linker accepts -march=i486",
   log line 23541) and its CRT build commands, all inside the musl section (lines 23541–25093);
   they are not image-wide flags.

## 5. Environment notes recorded this run (not D22 blockers)

- **The v02chat build tree is PRESENT on smarty** (`output/xo1-v02chat`, 22 G, 312 dirs) — this
  corrects cron-1630's "output trees WIPED" note (its directory listing was truncated before the
  `xo1-*` entries). N19's build hook is therefore not tree-blocked; smarty `/home` is still 98 %
  full (25 G free) — cleanup remains the architect's call.
- Stash `pre-pull-20261217-2020` (D29 WIP + GlideSensor-inert edits) reviewed: both touched files
  (`board/common/post-build.sh`, `boot/olpc.fth`) are comment-only deltas whose functional content
  is already committed (ca17724, 9d0515e); HEAD carries the final committed wording. Superseded —
  safe to drop at leisure (stash-drop is blocked from cron runs; left in place, harmless).

## 6. Evidence index (commands → key outputs)

- check-elf line: `sed -n 250315p <N26 log>` → `xo1: scanned 568 ELF files; SSE problems: 0; half-float imports: 0; 3DNow! instructions: 0`
- tree: `du -sh output/xo1-v02chat/build` → 22 G; `ls output/xo1-v02chat/build | wc -l` → 312
- audit greps: `grep -rilI 3dnow build/` (word), `grep -rilIE 'femms|pi2fw|pf2iw|pfnacc|pfncvt|pfi2f|pfavg|pfbadd' build/`, `grep -rilIE 'X86_FEATURE_3DNOW|cpu_has_3dnow|0x80000001' build/` → per-package counts in §3
- shipped gst plugins: `ls target/usr/lib/gstreamer-1.0/*.so | wc -l` → 19; no deinterlace/tvtime/greedy among them
- gmp path: `grep 'path=' build/gmp-6.3.0/config.log` → `path= x86/pentium x86 generic`
- toolchain: `i586-buildroot-linux-musl-gcc -Q --help=target` → `-march=geode -mtune=pentium`; `-m3dnow [enabled]`, `-m3dnowa [enabled]`, `-msse [disabled]`
- log flag audit: `grep -ciE 'enable-3dnow|m3dnow|with-3dnow' <N26 log>` → 4, all gcc header-install lists (lines 20784/21535/33263/37577)
- musl attribution: `grep -n -- '-march=i486' <N26 log>` → first 23541 / last 25093, between `>>> musl 1.2.6 Configuring` (23513) and `>>> musl 1.2.6 Installing to staging directory` (25096)