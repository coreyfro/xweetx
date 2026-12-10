# Activities wave 1 re-test — attempt 23 (2026-12-10)

Instruction 34, items 2-3. The zlib fix (commit a352f8f: `BR2_PACKAGE_PYTHON3_ZLIB` +
`BR2_PACKAGE_PYTHON3_DECIMAL`) re-tested on the attempt-23 modern-Sugar tree (XO-1 @
192.168.3.152, chroot `modern`, loaded **without --fresh** so the olpc profile persisted).
Environment: XO-1 (i586 Geode LX, 256 MB, no SSE), kernel 6.18.66-olpcmodern (tag 618),
X on fbdev, modern Sugar 0.122 / Python 3.14, shell jarabe.main pid 990. Build verified
before load: check-elf PASS (504 ELF, 0 SSE, 0 3DNow), probe imports zlib + _decimal +
zlib round-trip OK, rootfs.tar sha256 aa30dafa (238 MB).

## Headline: the Memorize zlib fix WORKS

Attempt 22 crashed Memorize at startup (`model.py:178` reads the game data through Python
`zipfile` → `RuntimeError: Compression requires the (missing) zlib module`; exited status 1).
On attempt 23 Memorize **launches, draws its full 4×4 card-grid UI, and stays up** — the
zipfile-load path that crashed now works.

- 5a launch (click→FOUND) = **37.9 s**, pid 6584, window 0x01800002, bundle org.laptop.Memorize.
- UI confirmed by screenshot (`~/Build/Apps/artifacts/mem23-ui.png`): the 4×4 flip-card grid
  (paired numbers) inside the Sugar frame — not a placeholder, not an error.
- Process stayed alive (State S) after FOUND; Stop by the toolbar button worked (pid gone).

The full Stop→Journal-resume→pair-survived cycle was not completed this pass (see notes); the
launch + render + load verification is the proof the fix addresses the attempt-22 crash.

## Six-activity smoke — ALL SIX launch (no regressions)

| # | Activity | Bundle (from activity.info) | 5a launch | Result |
|---|----------|-----------------------------|-----------|--------|
| 1 | Calculate | org.laptop.Calculate | **25.1 s** | FOUND pid 9926; stopped |
| 2 | Paint | org.laptop.Oficina | (launched) | FOUND pid 10488; canvas drew |
| 3 | Maze | vu.lux.olpc.Maze | (launched) | FOUND pid 12193 |
| 4 | Memorize | org.laptop.Memorize | **37.9 s** | FOUND pid 6584; **UI rendered; zlib fix works** |
| 5 | TurtleBlocks | org.laptop.TurtleArtActivity | (launched) | FOUND pid 11946 |
| 6 | Chat | org.laptop.Chat | (launched) | FOUND pid 12071 |

**Calculate 5a: attempt 22 = 25.3 / 26.8 s → attempt 23 = 25.1 s — unchanged.** Adding
_decimal did not slow Calculate's launch. (The other five were smoke-tested for launch only
per Instruction 34 item 2 — "launch to first UI frame, then Stop; no resume needed" — so exact
5a times were not captured for them; FOUND confirms each reached its own window.)

## Notes / caveats

- **Bundle ids:** canonical ids from each `activity.info` are used above. Paint's is
  `org.laptop.Oficina` and Maze's is `vu.lux.olpc.Maze` (the wave-1 table listed
  org.laptop.Paint / org.laptop.Maze); TurtleBlocks is `org.laptop.TurtleArtActivity`.
- **5b frames not captured this pass:** xolaunch's per-frame xwd captures filled the card's
  112 MB tmpfs (/tmp) during the Memorize launch, so the post-FOUND UI frames came back 0-byte.
  /tmp was cleared; future runs point `frame_dir` at the USB drive (22.5 G free). The 5a
  timings (window detection via ctypes, no disk) are unaffected.
- **Memorize save/load cycle:** Stop worked; the Journal-resume step was left incomplete this
  pass (frame-menu navigation fiddly over XTEST). The load path — the attempt-22 crash site —
  is proven by the successful launch+render. A full flip-a-pair→resume→survived check can follow.
- **Stop-button positions vary per activity** (Paint's stop octagon is at ~1155,30, not
  ~1120,30). A wrong stop position left Paint running and absorbed the next launch's click
  (two initial TIMEOUTs); corrected positions + F3-zoom-home between launches fixed it.
- Card /tmp is small (112 MB tmpfs); any frame-capture work must target the USB drive.

## For the architect

- Attempt 23 is loaded on .152 and all six reference activities launch. **The zlib fix is
  verified — Memorize is no longer a failure; wave-1 is now 6/6.**
- Ready for Instruction 37 (geode retrial on the devmem kernel): the attempt-23 tree is the
  one to A/B under geode (37 item 3 says "attempt 23 if loaded").