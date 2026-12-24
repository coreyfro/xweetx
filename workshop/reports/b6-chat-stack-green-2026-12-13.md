# B6 — Chat collaboration stack: GREEN (2026-12-13)

Instruction 43 item B6: telepathy-glib, telepathy-gabble, telepathy-salut, mission-control with
introspection into v02. Delivered as the **v02chat** flavour (own output dir
`output/xo1-v02chat`; no SD image from this flavour until the stack is folded into v02 — A-33
pattern). Build machine: smarty, DEDICATED=1 (-j12, 24 GB scope). Completed by the cron-2130 run.

## Result

- `>>> telepathy-gabble 0.16.7` extracts, patches, configures, builds, installs: **GREEN**.
- One recipe (commit 954a59a): gabble 0.16.7 with its **bundled wocky submodule** built in-tree
  (era-exact pairing, no gitlab fetch); CONF_OPTS `--disable-fatal-criticals --disable-voip
  --disable-channel-type-call --disable-plugins ...` (Chat is text; see attempt 1).
- `gabble.manager` in the target: **116 lines, valid GKeyFile** — `[ConnectionManager]`,
  `BusName=org.freedesktop.Telepathy.ConnectionManager.gabble`. Generated at build time by the
  qemu-wrapped generator (below).
- `usr/libexec/telepathy-gabble`: 981,244 B (i586 musl PIE). D-Bus service file installed.
- Checks at the end of the green run (log lines 1748-1751): check-elf **PASS**, import probe
  **OK**, chat-stack probe **OK** (now including the manager-content check, f684e26), ssl probe
  **OK** (OpenSSL 3.6.2), kernel config check ok. MC5 / AccountManager / salut services present
  (probe-verified).
- Artifacts (smarty, `~/Build/Apps/buildroot/output/xo1-v02chat/images/`):
  - `rootfs.tar` sha256 `3305a8f8bccbd358e9fa2e8822d51e69a39cf0bd5beb53e98ee2e0d28891a9f0`
    (343,336,960 B)
  - `rootfs.ext2` sha256 `b6a47ed16bef5347785f9e1b31c207f77db4b699077f6725c966d5517076a817`
- **Size delta vs v02** (341,780,480 B, 2026-12-13 17:48): **+1,556,480 B (+1.48 MiB)** for the
  chat stack. The fold build (which also carries A-39's gst1-plugins-good, 0d07990) records its
  own delta against this baseline.

## Attempt table (Rule 7)

| # | What ran | Wall | Fix | Commit |
|---|----------|------|-----|--------|
| 1 | FRESH launch 19:45 (log `v02chat-build.log`) | configure 20:22: gabble hard-requires libnice when voip+file-transfer are both on (their default) | `--disable-voip` (supported opt-out; drops the Jingle-FT path and the NICE check together). libsoup-2.4 was NOT the wall | 11e7c88 |
| 2 | incremental resume (~20:30, configured 21:07) | build ~21:07: `write-mgr-file` — generated at build time by RUNNING the freshly built i586 musl target binary; cross host cannot exec it (no `/lib/ld-musl-i386.so.1`, no binfmt); the tool is noinst and never ships | POST_PATCH hook wraps the `data/Makefile.in` invocation in this build's own `qemu-i386` (`$(HOST_DIR)/bin`, in the graph since attempt 1) with `-L` at the built target root; form-change guard. Verified by hand before wiring: rc=0, 116-line GKeyFile | 1ef2f1a |
| 3 | incremental resume 21:38 (`v02chat-attempt2-resume.log`) | BUILD_EXIT=0 but **shipped an empty `gabble.manager`**: attempt 2's failed rule left a truncated-but-empty file (the `> $@` redirect creates it before the exec fails); make saw it newer than its `.c` prereqs and skipped regeneration; the existence-only probe passed it | Caught by post-build inspection (`wc -l` = 0, not by the probe). Remedy: `make telepathy-gabble-dirclean` + resume. Probe hardened: non-empty + first line `[ConnectionManager]`, remedy in the error | f684e26 |
| 4 | dirclean + resume 21:45:55 (`v02chat-attempt2b.log`) | — | **GREEN.** Fresh extract → hook ran for real (log lines 49-50: sed + verify grep) → build ran the wrapped generator (log line 1417) → install → all probes incl. the new content check | — |

Rule 7 accounting: each wall got one fix attempt; no wall consumed two. The recorded fallback
(system wocky @ `ff317a2783058e8e90fac21bd8ba18359c5401f9` + `--disable-submodules`, in the .mk
header) stayed unused.

## Notes

- The qemu wrapper is a build-time tool-execution workaround (the generator never ships in the
  image); taken under "methods/tools/scripts and their bugs". Flagged in the status for
  architect review if desired.
- `v02chat.fragment` does NOT carry A-39's gst1-plugins-good line (it predates 0d07990 and is
  maintained verbatim-plus-GABBLE). The audio fix rides the **fold** build, per 0d07990's own
  note. Fold is HELD per A-33 (gate: C7 passes on a card).
- tmux session on smarty ended with the build (no server running after); nothing left behind.