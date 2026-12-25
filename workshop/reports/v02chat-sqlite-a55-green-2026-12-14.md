# v02chat + sqlite3 FRESH rebuild — GREEN (A-55 tree)

Run: cron-0730, 2026-12-14. Build window 07:08 → 07:49:54 PST (41 min), tmux `v02chat-sqlite`
(session ended/cleaned after completion). Log: smarty `~/Build/Apps/build-logs/v02chat-sqlite-a55-fresh-20261214.log`
(248,077 lines). Tree: 1a88fda (A-55, P1 double-click fix) — the mirror was bundle-synced to it
before launch; `~/launch-v02chat-sqlite.sh` carries the flavour + a stale-tree guard.

## Product

- `~/Build/Apps/buildroot/output/sdimage-v02chat/beetx-v02chat-xo1.img`
- 2,017,460,224 B (~1.88 GiB — same geometry as the card in hand, so the same card takes it)
- sha256 **`43701aae311d0b7a2f321a91248ff133f1da57004e18dc06b080cef84d523087`**
- `SHA256SUMS` beside it matches; an independent `sha256sum` on smarty matches too.
- `BOOTFILES.sha256` present (olpc.fth + zimage/zalt/k618.xo1).
- Supersedes: c89aaf11… (card currently in .152 stays in service until written), a9400292…
  (sdimage-v02 xo1-v02), and the killed 06:42 attempt.

## GREEN criteria — all met

1. **Flavour + stack probes in the log:** `output/xo1-v02chat/.config.built` has SQLITE=y,
   GABBLE=y, ESPEAK_NG=y (GABBLE is the v02chat discriminator per ad271d9 — SQLITE no longer
   discriminates flavours). Post-image probe block (log ~248074+): ELF scan 544 files, SSE
   problems 0, half-float imports 0, 3DNow! 0 → PASS; import probe OK (cairo/gtk/journal);
   chat-stack probe OK (gabble-0 + salut-0 in target/usr/lib/telepathy, telepathy-glib
   typelib); ssl probe OK (openssl/libssl/libcrypto in target); kernel config check ok
   (`/boot/config-6.6.112-rc1-olpc-xo1-1.7`). Note: the probe lines carry the machine prefix
   `xo1:` — there are no literal `v02chat:`-prefixed lines in this build.sh version (the
   smarty-build-ops skill wording is outdated on this point; corrected in the skill).
2. **sugar3 0005 applied cleanly:** log 233647 `patching file src/jarabe/view/listview.py`,
   233649 `patching file src/jarabe/view/listviewstore.py`; the 0005-prefixed copy under
   package/ applies cleanly too. No fuzz, no rejects (grep for REJECT/fuzz/Hunk = 0).
3. **P1 fix end-to-end in the image (A-55's requirement):**
   - build source `output/build/sugar3-0.122/src/jarabe/view/listview.py:853` →
     `'gtk-double-click-time'` (the fixed call); `get_double_click_time` does not exist.
   - target (what gets packed into the img): `output/target/usr/lib/python3.11/site-packages/
     sugar/jarabe/view/listview.pyc` — `strings` shows the fixed string `gtk-double-click-time`
     ×1 and `get_double_click_time` ×0. pyc mtime 07:49:24, same build.
   - Remaining verification = the in-UI double-click Journal-resume test, which needs the
     owner to write the new card (the old card still has the broken sugar3).
4. **No collateral:** sdimage-xo4v02 / sdimage-xo4 / sdimage-v02 outputs untouched (mtimes
   unchanged since their builds); the killed 06:42 attempt's log kept
   (v02chat-sqlite-fresh-20261214.log).

## Process notes (worth keeping)

- sftp/scp direct Pi→smarty fails (`sh: /usr/libexec/sftp-server: not found` on the smarty
  side) — use plain `ssh smarty 'cat > file'` heredoc-style for file pushes to smarty.
- The 41-min runtime is normal once the toolchain is warm; the 06:42 kill was deliberate
  (predated A-55), not a build problem.
- tmux session was killed after GREEN so a future poll can't mistake a dead session for a
  running build.

Card lane this run (C3+ save-side tests on the OLD card): see
`workshop/reports/c3plus-acceptance-table-2026-12-14.md` (Write/Paint/Maze save side COMPLETE;
Terminal `[!]` inconclusive ×2; evidence `workshop/reports/evidence/cron0730-*`). Card returned
as-found, lock released.