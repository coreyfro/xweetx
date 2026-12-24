# K36 — the release image on a fresh XO-1 (.118): DONE, left on depth 16

Date: 2026-12-23 ~17:30–19:20 PST (2026-12-24 01:30–03:20 UTC).
Card: 192.168.3.118, the owner's v0.1 card (A-230), alias `xo1-118c` (own known_hosts
file; the stock-OS `xo1-82` entry untouched). Image lineage: v0.1-n56 candidate
`c53efd97` (N56, 16-bit per A-231); boot identity i586 / Geode / kernel
6.18.70-olpcmodern, os-release single-wrapped BEETX.
Runners: live chat did the @24 leg (identity, access, first-boot facts, K12 @24);
cron-1830 did the conf write, reboot, depth-16 verification and the full @16 smoke
(incl. the TurtleBlocks leg, completed here — see Finding B). Lock: `cron-1830`
(taken 02:38 UTC, released at close). All evidence: `workshop/reports/k36-evidence-2026-12-23/`.

## 1. Result

Every K36 item is done with evidence beside it (§2–§6). .118 is left **running at
depth 16** (A-231 §3: skip "leave it on 24"), shipping state otherwise, no TB or
test process running, `xo-lock` free again.

## 2. Identity + access (items 1–2)

- i586 / Geode LX, kernel `6.18.70-olpcmodern` (unchanged across the reboot),
  `/etc/os-release`: `NAME="BEETX"`, `PRETTY_NAME="BEETX (Buildroot 2026.02.3)"`
  — single wrap (the PRE-N56-d guard's shape). No mismatch; gate passed.
- Agent public key in place: every probe this run used BatchMode key auth as root
  (`ssh -o BatchMode=yes xo1-118c …` — works end to end).
- Host key under alias `xo1-118c` with `UserKnownHostsFile ~/.ssh/known_hosts_xo1_118c`;
  `xo1-82`'s entry never touched.

## 3. First-boot facts (item 3)

Live chat verified at first boot (@24); no separate file was saved from that pass —
noted, not re-derivable now. cron-1830 re-verified the durable ones after the d16
reboot (`facts-post-reboot-d16.txt`):

- `df -h /home`: 25.6G (card resized ✓), clock synced (card UTC exact vs Pi).
- `amixer`: Master 25/31 [81%] **[on]** — not muted. `VolumeAlsa` probe (Sugar's
  control surface, Master element per D91 §2): **volume=81 muted=False** — the N53
  mute-restore behaves on this card's clean boots.
- Observation, flagged for the architect: the **PCM** playback switch reads 0%
  **[off]** after a clean boot. Sugar's VolumeAlsa controls Master only (D91 §2),
  so N53's restore does not touch PCM; espeak-ng/aplay still exit 0 (§5). If real
  audible output on hardware ever requires the PCM channel open, that is outside
  the current fix's scope — reported, not acted on.
- Xorg depth: 24 at first boot (live chat); 16 after the conf (§4).

## 4. The N56 conf + reboot (the A-231 delta on real hardware)

- `/etc/X11/xorg.conf.d/30-depth16.conf` written by ssh pipe, **byte-exact** from
  `board/common/post-build.sh`'s heredoc (lines extracted programmatically, not
  retyped): sha256 `ec28f17e62b928dd20b107727d077a0081151918b0ba6660a54450c4af888f52`
  identical on Pi and card; mode 644 like the image's other confs. (The companion
  `10-fbdev.conf.inactive` comment-line change was NOT applied — the task names the
  conf file; the fbdev note is an inactive-file comment with no runtime effect.)
- Reboot 02:38 UTC; card back in ~30 s, new boot_id `a1879679-081e-427c-ba2a-da176d8254f8`.
- `xorg-d16-excerpt.log` — the proof lines:
  - `(II) GEODE(0): Creating default Display subsection … "Screen0" for depth/fbbpp 16/16`
  - `(**) GEODE(0): Depth 16, (--) framebuffer bpp 16`
  - `(==) GEODE(0): RGB weight 565`
- Benign geode init noise present (`EE V_BIOS address 0x4000 out of range`,
  `Unable to initialize 1NT10 support`): the session reaches Home and runs the full
  smoke at both depths, so this is platform noise, not depth-related. No action.

## 5. Smoke @16 (item 4, second half)

**K12 instrument** (`k36-d16`, script sha `e6af1010…` byte-identical to the repo's
`tools/d67-k12-guest.sh`, knobs as the d24 run): **nine/nine activities HIT on
attempt 1**, tracebacks=0, FAIL=0 (`k12-k36-d16-20261224T024148Z.csv`).
Launches 13.76–14.59 s (d24: 12.80–18.30 s cold-boot); imports 6.51–6.65 s vs d24's
12.89–13.69 s — the import gap is page-cache warmth (d24 ran right after boot), not
a depth effect. K35 owns the real CPU comparison.

**TurtleBlocks spiral** (K31 runner, gallery method — see Findings A/B): run 6,
`000-k31.tb` (`repeat 360 [forward 5 right 1]`) loaded attempt 1 (fb diff 174,258 —
the .152-proven signature), Run clicked t=1541.04, **wall_s=9.58**, fbwatch stable
(thresh 0.5, K=3; n_changed=1 — the circle completed between two 1-s samples),
**zero tracebacks** in the launch log, final frame **vision-verified: a red
near-full circle on the canvas, small seam gap at ~9 o'clock** (`tb-g-final-6.png` /
`.raw`; matches N54's "full circle drawn" proof description on the patched code the
N56 image ships). Teardown clean (no TB process left).

**Audio (audible-path, no ears needed)** (`espeak-upower-d16.log`): espeak-ng 1.52.0
present; speak as session user rc=*** wav render (46,208 B) + `aplay -q` rc=***
amixer runs clean; VolumeAlsa 81/False (§3).

**Power**: `upower -d` — battery BYD present, **fully-charged**, 17.654 Wh, AC
online (`facts-post-reboot-d16.txt`).

## 6. What was left behind / what changed on the card

- `30-depth16.conf` in place (the shipped state of the n56 image — this makes .118's
  xorg.conf.d match the release rootfs for this file).
- Newly staged harness files (ported from .152, sha256 verified both ends):
  `/root/k31/k31-tb-gallery-run.sh` v8 (`446405eb…`), `/root/k31/k31-xlist.py`
  (`401f88bf…`), `/root/k31/k31-fbcount.py` (`194ce84c…`),
  `/home/olpc/k31-tools/k31-atspi-dump.py` (`ffb6c0fb…`),
  `/home/olpc/k31-tools/find_node.py` (`0a665757…`),
  `…TurtleBlocks.activity/samples/000-k31.tb` (`4978fc5e…`),
  `…samples/thumbnails/000-k31.png` (`d9abbb74…`).
- `/home/olpc/k31-tools/session.env` regenerated post-reboot (root-owned; see
  Finding C) — stale otherwise.
- Lock released; depth stays 16 (A-231 §3). Back to 24 any time:
  `rm /etc/X11/xorg.conf.d/30-depth16.conf` + reboot (the conf's own header says so).

## Findings (harness record — matters for K35 and the next card session)

**A. The staged `k31-act-run.sh` "type a fixed program" TB approach is invalid.**
K31's own leg-(f) report (`workshop/reports/k31-legf-tb-crash-2026-12-23.md`, 12-23) already
established: this TB generation has no text command line; the working procedure is
load `samples/000-k31.tb` from the built-in gallery + click Run
(`k31-tb-gallery-run.sh` v8, proven on .152). The copy staged on .118 still used the
obsolete typed method. Consequences this run:
- run 3 (@16): crashed mid-init — `AttributeError … '_stop_buttons'` after
  `DBus.Error.FileNotFound: /tmp/dbus-kSTBJWSPr1` — because `session.env` was a
  static file from the pre-reboot session (Finding C). Nothing drew; fbwatch capped.
- run 4 (@16, env fixed): typing went nowhere (no command line exists); one small
  incidental fb event (diff 4.26) then stable; final frame shows an **empty canvas**
  (`tb-final-4.png`). Not a spiral.

**B. Correction to the @24 record: run 2 was NOT a drawn spiral.** The live chat's
run 2 read "stable, n_changed=1 (diff 22.5)" as the spiral drawing. Re-decoding
their own `tb-final-2.raw` as RGB565 (1200×900) shows an **empty canvas** with only
the start block (`tb-final-2-reddecode.png`; their `tb-final-2.png` was mis-decoded —
dark/hue-shifted, canvas empty either way). The 22.5 event was an incidental UI
change. The K36 spiral leg was therefore genuinely unfinished at 18:00 and was
completed here by cron-1830 with the v8 gallery method (run 6, §5). The d24 K12 row
(9/9 HIT, tracebacks=0) stands as reported.

**C. Static `session.env` + reboot = dead dbus socket.** `/home/olpc/k31-tools/session.env`
is root-owned and holds `DBUS_SESSION_BUS_ADDRESS=unix:path=/tmp/dbus-XXXX`, which
does not survive a reboot. Any harness using it must regenerate after a reboot:
`su -s /bin/sh olpc -c "python3 /home/olpc/k31-tools/session_env.py /tmp/x.env"` then
install over it as root (644). (`d67-k12-guest.sh` is immune — it regenerates its
own env each run.) K35 on .152: do this after any .152 reboot before TB runs.

**D. Run 5 INVALID was a missing dependency, not a card issue**: `gallery-icons-missing (0)`
because `k31-atspi-dump.py` had not been ported to .118 yet (the gallery itself was
provably open — fb diffs 111,750→267,525). After the port, run 6 saw 119 icon nodes,
cell 1 = `000-k31` (sort key `000381000312`), viewport (300,369) 600×450 — the v8
design working as documented.

**E. PCM switch [off] at boot** — see §3; flagged, not acted on (exit-status check
passes per K36 spec; Sugar's surface is Master, which restores correctly).

## Evidence index (`workshop/reports/k36-evidence-2026-12-23/`)

- d24 leg (live chat): `k12-k36-d24-20261224T014638Z.csv`, `meta.txt`, `S0.txt`,
  `run.log` (d24 section), `tb-run1/2.log`, `tb-launch-1.log` (the pre-fix schema
  crash), `tb-fb-2.csv`, `tb-final-2.raw/.png`, `tb-final-2-reddecode.png` (Finding B).
- d16 leg (cron-1830): `facts-post-reboot-d16.txt`, `xorg-d16-excerpt.log`,
  `k12-k36-d16-20261224T024148Z.csv`, `meta-d16.txt`, `espeak-upower-d16.log`,
  `tb-run3.log`/`tb-launch-3.log` (stale-env crash), `tb-run4.log`/`tb-launch-4.log`/
  `tb-fb-4.csv`/`tb-final-4.raw/.png` (typed method, empty canvas),
  `tb-g6-console.log`, `tb-g-launch-6.log` (0 tracebacks), `tb-g-dump-6.txt`
  (119 icons), `tb-g-fb-6.csv`, `tb-results.csv` (rows 5 INVALID / 6 OK 9.58),
  `tb-g-final-6.raw/.png` (the drawn circle).
- Harness source copies (shas in §6): Pi scratch during the run; the card copies are
  the durable ones.