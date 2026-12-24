# N2 run report — next v02chat build GREEN: CANDIDATE sha 7b31ad27… (Instruction 44 board)

**Run — 2026-12-14 ~20:30-20:55 PST (cron-2030).** N2 per workshop/TASKS.md = the next v02chat build
(dirclean set turtleart + network-manager + python3; A-58 addendum + A-60 checks). Launched by
cron-1930 at 19:40 PST (tmux `n2-v02chat` on smarty, `~/launch-n2-v02chat.sh`, FRESH=1 DEDICATED=1);
this run verified completion, re-ran the A-60 check independently, and closes the row.

## 1. Result

- **Image:** `~/Build/Apps/buildroot/output/sdimage-v02chat/beetx-v02chat-xo1.img` (403M on disk),
  written 2026-12-14 20:22-20:23 PST (smarty fs times).
- **NEW sha256 (CANDIDATE): `7b31ad2799fea6fb7b8168457d2f56c8ab3d91a713e2046a090d3fbbb366bc0c`**
  — re-hashed this run on smarty; matches `output/sdimage-v02chat/SHA256SUMS` in the same dir.
- rootfs.tar `bd37030939acf7ed9d5c66b341a943823cdd7e9ca28ffd6dd6b27f091952e769`,
  rootfs.ext2 `ae646eb38dbba99e2f9f99b368513a5126169b14c57a1bec639328f7208c56f6` (build log tail).
- **CANDIDATE only.** The owner's write line stays `43701aae…` (preserved at
  `output/sdimage-v02chat-43701aae/`, N1). This candidate waits for a card smoke test (O5 -> K11)
  before anything repoints at it.

## 2. What it carries (vs the 43701aae build)

- F2: TurtleBlocks GTK3 clipboard fix (A-58/A-59) — `package/sugar-activity-turtleart/0001-…patch`.
- A-60: python3 `0014-traceback-import-_colorize-lazily.patch` (lazy `_colorize`).
- A-58 addendum (cfad9a9): `nmcli` + `nmtui` (BR2_PACKAGE_NETWORK_MANAGER_CLI+TUI).
- FRESH=1 was required, not optional: cfad9a9 postdates the 43701aae build's recorded
  `.config.built`, so build.sh's config-drift guard exits 5 on incremental; FRESH makes the
  A-60 dirclean set (turtleart + network-manager + python3) implicit — all three rebuilt from
  patched source (launch script header records this).

## 3. Checks (all green)

From the build log (`~/Build/Apps/build-logs/v02chat-n2-candidate-20261215.log`, 249,669 lines):

- `xo1: scanned 568 ELF files; SSE problems: 0; half-float imports: 0; 3DNow! instructions: 0` -> **PASS**
- `import probe: OK`
- `chat-stack probe: OK (output/xo1-v02chat/target/usr/lib/telepathy/gabble-0)`
- `ssl probe: OK, OpenSSL 3.6.2 7 Apr 2026`
- `kernel config check ok …: MSR, IOPL/IOPERM, DEVMEM, STRICT_DEVMEM on; IO_STRICT off`
- sdimage step completed (boot.vfat + xo1-root + home partitions, MBR written, SHA256SUMS written).

**A-60 marshal check** — the launch script runs it AFTER build.sh (so its output went to the tmux
pane, not the tee'd log; the pane is gone with the finished session). Re-run independently this
run on smarty against the built target:

```
python3 - <<'EOF'  # smarty, Python 3.14.7
import sys, marshal
data = open("…/output/xo1-v02chat/target/usr/lib/python3.14/traceback.pyc","rb").read()
code = marshal.loads(data[16:])
assert "_colorize" not in code.co_names   # PASS: no module-level reference
EOF
```

-> **A-60 CHECK PASS: no module-level `_colorize` reference in traceback.pyc** (rc=0).
Source-level cross-check: in `output/xo1-v02chat/build/python3-3.14.5/Lib/traceback.py` every
`import _colorize` is function-local (lines 140, 187, 535, 1380 — all indented); none at module
level. The patch is in the compiled image.

## 4. Process notes

- Build ran 19:40 -> ~20:23 PST (~43 min, smarty -j12 dedicated scope, 24 GB MemoryMax). tmux
  session exited cleanly with the script; no build processes left on smarty at 20:33 probe.
- Log-error scan: the only `ERROR` strings in the log are Buildroot's own guard messages
  ("we shouldn't have a /etc/ld.so.conf file" — a check that PASSES by absence) and autoconf
  noise; no compile failures, no exit-5/6 guards tripped.
- Card lane untouched by this run except a read-only bootid probe (unchanged `4d5dc54e…`).
  Direct `ssh root@192.168.3.152` from the Pi is refused (agent key install is owner task O1);
  card probes go via the smarty hop, as before.

## 5. Next

N3 (board, P1 BUILD): the same set for xo4v02 — `FRESH=1 DEDICATED=1 tools/build-xo4.sh v02`
(config drift: cfad9a9 also postdates the 06491f01 build's recorded config), then
`scripts/mk-xo4-sdimage.sh ~/Build/Apps/buildroot xo4v02` (BUILDROOT_DIR first — the cron-1030
reversed-args pitfall), check-elf xo4 is in-script, A-60 check on the xo4 tree's traceback.pyc.
`output/sdimage-xo4` (40355d84…, the first-boot image) is NEVER touched. New sha = CANDIDATE too.