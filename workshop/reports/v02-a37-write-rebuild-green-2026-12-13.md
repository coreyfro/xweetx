# v0.2 rebuild GREEN — A-37's three fixes + Write, nine activities — 2026-12-13

**Result: the FRESH v02 rebuild is GREEN, completed 17:48:59 PST** (log mtime; the tmux session
has exited — `tmux ls` on smarty shows no server). This is the build A-37 sequenced ("then one
v02 rebuild with these three fixes plus Write if B5 is green"), kicked off behind the d3d12fd
fold commit (17:06:27 PST) per workshop/reports/b5-write-green-2026-12-13.md. **This is the one to write
to a card; the owner writes it** (A-37). Recorded by the cron-1800 run.

## The image

- Path (smarty): `~/Build/Apps/buildroot/output/sdimage-v02/beetx-v02pre-xo1.img`
- sha256: `7ede85f424323d42c4322d101846742192c1596e9520bdc`
- Size: 2,017,460,224 bytes — the same geometry as v0.1 and the fold build `a951e26f…`; fits the
  2 GB card the owner already demonstrated; leftover capacity stays unallocated.
- `SHA256SUMS` beside the image re-verified this run: recomputed sha256 equals the file content
  (the owner's `sha256sum -c` will pass).
- rootfs.tar: 341,780,480 B, sha256 `a1275da7afc332a09df43c272106bcb3e46caa6bb4823febd64dfe548557461b`
- rootfs.ext2: sha256 `ff05eadb4d1807a4be8feb9c7d0e2426c728f4259f8c4996e3e09611d3c864dd`
- Delta vs v0.1: rootfs.tar +103,833,600 B (**+99.0 MiB**). The 8-activity fold build was
  +44.9 MiB, so the Write stack adds ~54 MiB.

## Evidence (log `~/Build/Apps/build-logs/v02-a37rebuild-20261213.log`)

FRESH=1 (removed output/xo1-v02), dedicated -j12, MemoryMax=24G, 57 GB free at start.

- **Nine activities in target**: Calculate, Chat, Maze, Memorize, Paint, Read, Terminal,
  TurtleBlocks, Write — v0.1's six plus Terminal, Read, Write.
- **A-37's three fixes, applied in this build** (log lines):
  1. Read start: sugar-toolkit-gtk3 `0006-network-import-SimpleHTTPRequestHandler-from-http-server`
     (@231363, patches `src/sugar3/network.py`).
  2. Terminal close: sugar-activity-terminal `0001-terminal-guard-the-proc-environ-read-when-saving-tabs`
     (@232452).
  3. Journal reopen (D9): sugar3 global `0005-Journal-title-edit-reversible-and-dblclick-activates`
     (@233214; patches `src/jarabe/journal/journalactivity.py` @233215 and `listview.py` @233216).
- Carried deltas verified in the same build: sugar3 `0004` res_init (@233211,
  `src/jarabe/model/network.py`), abiword patches 0001/0002/0003 (@215466/215469/215472),
  espeak-ng and espeak binaries in target, `Abi-3.0.typelib` in the target girepository.
- **Gates, all PASS** (log lines 246096-246101 and the tail):
  - check-elf: 538 ELF files scanned; SSE problems 0; half-float imports 0; 3DNow! instructions 0
  - import probe: OK
  - terminal-stack probe: OK
  - read-stack probe: OK
  - write-stack probe: OK (Abi-3.0 typelib loads under qemu-i386 pentium2)
  - ssl probe: OK, OpenSSL 3.6.2
  - kernel config check ok (MSR, IOPL/IOPERM, DEVMEM, STRICT_DEVMEM on; IO_STRICT off)
- Zero error/failure lines from the check-elf PASS to the end of the log (grep -c over the tail: 0).

## Record correction — the plugin count (openxml)

The B5 report and d3d12fd's message list the Write stack's plugins as
"loadbindings/opendocument/openxml". That overclaimed. The approved recipe is
`--enable-plugins="opendocument loadbindings"` (a6a1dfb, the last change to the plugin list;
17980e2's "three requested plugins" were opendocument/rsvg/loadbindings, rsvg dropped). Evidence:

- The attempt-8 log contains **no** openxml compile or install lines — all 8 of its openxml
  mentions are `config.status` Makefile creation, which configure performs for every plugin
  regardless of the enable list.
- No `openxml.so` exists in the abiword build directory on smarty.
- The `openxml.so` in `output/xo1-v02write/target/usr/lib/abiword-3.0/plugins/` is a stale
  leftover from an earlier attempt's target state (pre `--disable-default-plugins`); attempt 8
  was not a target-dir wipe.
- The fresh v02 build has exactly `loadbindings.so` + `opendocument.so` — matching the recipe.

Impact on scope: none — B5 asked for minimal plugins and the approved set never included openxml.
Runtime consequence, recorded for the architect: **Write in this image handles ODT and the
load/save bindings; .docx/.xlsx import (the openxml plugin) is absent.** Adding it later is the
architect's call; libxslt is already enabled in the v02 fragment, so the dependency base exists.

## What is next

- The owner writes the card from this image ("For the owner" in HERMES-STATUS.md updated this
  run). C7 re-runs on the new card once written; the card currently in .152 (fold build
  `a951e26f…`) carries the in-flight Wi-Fi join test (cron-1700 held the card lock at 18:00).
- Build lane: idle; next queue item B6 (Chat collaboration stack, 6 h). Scoped this run:
  telepathy-glib / telepathy-salut / telepathy-mission-control recipes exist in `package/`;
  **telepathy-gabble has no recipe** — writing it is B6's first step (A-31: missing recipes are
  the item's own work). Build as its own flavour/output dir; do not fold into v02 or regenerate
  the v02 image until this one passes C7 on a card (A-33 pattern: keeps the owner's write source
  stable). The v02 fragment already enables mission-control and salut.