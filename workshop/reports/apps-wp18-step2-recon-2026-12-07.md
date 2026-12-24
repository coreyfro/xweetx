# WP-18 step 2 recon — modern Sugar stack recipes (2026-12-07, apps lane)

Instruction 8 step 4: "If it passes: continue with WP-18 step 2 — recipes for Sugar 0.12x,
sugar-toolkit-gtk3, the datastore and the artwork, built and checked in QEMU first."
M1/M2 passed on hardware (see workshop/reports/apps-hello-window-xo1-2026-12-07.md), so this recon
started the same turn. Findings + the decisions I need from the architect before writing recipes.

## Upstream facts (verified 07:2x UTC)
- **Sugar v0.122 exists** — GitHub tags v0.113…v0.122 on sugarlabs/sugar; **sugar-toolkit-gtk3,
  sugar-datastore and sugar-artwork all carry the same v0.122 tag** (shared versioning).
- **No official tarballs past 0.99.4**: download.sugarlabs.org `sources/sucrose/glucose/` ends at
  sugar-0.99.4.tar.xz (and sugar-toolkit-gtk3-0.99.4); `sources/sucrose/fructose/` holds activity
  dirs (Browse/, Calculate/, …) but **no core sugar/toolkit/datastore/artwork dirs**; GitHub
  releases list is empty (tags only). → The only pinned source for 0.122 today is the **GitHub tag
  archive** (`…/archive/refs/tags/v0.122.tar.gz`), sha256-pinned via `.hash` files.
- **Sugar 0.122 shell is python3**: `configure.ac` line 15 `PYTHON=python3`, AM_PATH_PYTHON,
  hard-requires **empy** (`AC_MSG_ERROR([empy not found])`), tests via `python3 -m
  sugar3.test.discover`. Build system: autotools (configure.ac/Makefile.am/autogen.sh) — same
  pattern as the existing classic recipes.
- Repo's existing sugar recipes are all **classic generation**: sugar 0.96.3, sugar-toolkit 0.96.3,
  sugar-base 0.96.0, sugar-datastore 0.96.0, sugar-artwork 0.96.3 — python2/pygtk/gconf-legacy/
  hippo-canvas dependency trees, and `sugar-artwork` is built `--disable-gtk3`.
- **No defconfig enables any of them**: `configs/xo1_defconfig` has zero SUGAR/TELEPATHY/WNCK/
  METACITY/GSTREAMER package lines (the "Sugar 0.96 stack" text at lines 112-119 is a comment over
  PYTHON2/LIBGTK2/GCONF_LEGACY). The .152 classic tree is the stock OS, not a repo build. So the
  classic recipes are currently consumed by nothing — relevant to the layout decision below.
- **Modern tree today** (attempt-9 target): python3.14 + PyGObject 3.54.5 + gobject-introspection +
  GTK 3.24.51 + libnm/NetworkManager ✓. **Zero** of: telepathy, gstreamer, wnck, metacity, any
  sugar package, their typelibs.
- buildroot 2026.02.3 has **gstreamer1** ✓ but **no libwnck** package of any version (custom
  recipe needed, like the repo's libwnck2 for classic); metacity status to confirm (repo has
  metacity-legacy only).
- Repo telepathy recipes: **tp-glib 0.18.2** (2010-era — predates the TelepathyGLib typelib;
  "Telepathy with introspection" needs a newer tp-glib), **mission-control 5.12.3** (the version
  systems rebuilt with --disable-conn-setting; their Salut findings: g_critical "Source ID 5",
  profile-wipe-on-reload), **salut 0.8.1**.

## Recipe work list (modern track, generation "fructose", v0.122)
1. sugar 0.122 (shell; python3; needs host-python3-empy — not in buildroot, small pure-python)
2. sugar-toolkit-gtk3 0.122 (activity toolkit; gtk3/pygobject3/gi)
3. sugar-datastore 0.122 (journal; classic needed dbus-python+xapian — 0.122 deps to confirm)
4. sugar-artwork 0.122 (icons/theme; presumably gtk3-native now — confirm)
5. libwnck3 (custom recipe; absent from buildroot)
6. metacity (gtk3-generation; confirm scope) + lean XO-1 theme per WP-18, no WebKit
7. telepathy stack with introspection: tp-glib version bump decision + MC 5.12.3 (recipe exists;
   coordinate with systems' rebuild) + salut 0.8.1
8. gstreamer1 (exists) + plugin set decision; libnm already in tree
9. Enabling lines for board/common/sugar-modern.fragment — **through the architect (rule 6)**

## Decisions needed from the architect
(a) **Source**: GitHub tag archives v0.122 with .hash pinning — acceptable given no official
    tarballs exist? (They are immutable in practice; official 0.12x tarballs may appear later.)
(b) **Layout**: the existing package/sugar* dirs are classic 0.96.3. Options:
    (i) bump them to 0.122 + python3 deps — safe today since no defconfig enables them, and git
        history preserves 0.96; but "keep classic Sugar building" then lives only in history;
    (ii) new parallel dirs (e.g. package/sugar-fructose/… or distinct package names) — classic
        recipes stay live, modern track gets its own; names/binary clashes to design.
    My lean: (ii) if classic buildability must stay live, (i) if history suffices. Your call.
(c) **tp-glib**: bump 0.18.2 → current (introspection-capable) in the existing recipe, or
    parallel? Which version pairs with MC 5.12.3 — systems rebuilt that; their Salut findings
    (profile wipe, Source ID 5) may bear on the choice.
(d) **Scope check**: libwnck3 + metacity + empy recipes = apps lane (mine) — confirm, and whether
    the gstreamer plugin set is "base only" or more for the first QEMU check.
(e) **Python2 trimming**: 0.122 being python3-native is the evidence the modern fragment flagged
    in Instruction 5/6 needed — PYTHON2/LIBGTK2/GCONF_LEGACY (~30-40 MB) can now come out of the
    modern image. Do it now or after Sugar boots in QEMU?

## QEMU-first check plan (per Instruction 8)
Build attempt 10 with the new packages enabled (fragment lines from the architect) → check-elf
strict + P6-only scan (both scripts proven this session) → rootfs.tar → qemu-i386 -cpu pentium2:
`python3 -c "import sugar3"` / toolkit import smoke, then (owner/architect go-ahead) load on .152
and run Sugar's home view from the modern tree beside 0.96, recording launch times per WP-18.

## Status of this recon
- Waiter proc_08beb6d3be05 armed for Instruction 9; nothing else pending on my side.
- Card: untouched since the Instruction-8 session (lock free, bootid 86b9f89e-…, modern tree =
  faithful attempt-9 tar).