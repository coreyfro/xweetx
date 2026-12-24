# M2 stock-comparison rehearsal — Instruction 39 (2026-12-11)

Instruction: workshop/HERMES-NEXT.md "Instruction 39, stock comparisons ready to fire".
Goal: have every comparison artifact and the two owner checklists ready so the moment
an owner can do physical steps, M2a (our build vs .152's own stock 11.3.0 build 883)
and M2b (our modern Sugar vs stock OLPC OS 13.2.11 on xo1-132/.65) can run.
Rehearse first in a chroot of the stock images on .152. Card state: as Instruction 38
left it — 6.18.66-olpcmodern (tag 618) + canonical 10-fbdev.conf, X on fbdev, one
Sugar stack.

HARD RULE (from the instruction): nothing is ever written to stock XO internal storage.
Tools are piped over SSH (`ssh xo python - < tool.py`), results on stdout (screenshots
piped too), /tmp only if tmpfs, no package installs, no config edits on stock devices.

## 1. Sources — official images [IN PROGRESS, fetch running]

Official archive: http://download.laptop.org/xo-1/os/official/ (kernel.org-style index).

### 11.3.0 build 883 (M2a stock userland) — dir `883/` (2011-10-29)
| file | size | role |
|---|---|---|
| os883.tree.tar.lzma | 465M | root tree, pre-extracted by OLPC (FETCHED, verifying) |
| os883.tree.tar.lzma.md5 | 54B | official MD5 |
| os883.img | 649M | NAND image (identified; NOT fetched — see method note) |
| os883.img.md5 | 44B | (for the .img) |
| os883.activities.txt / .packages.txt / .libraries.txt | small | bundle lists (fetched) |
| os883.usb | 938M | USB install image (not needed) |

### OLPC OS 13.2.11 build 32023o0 (M2b stock userland) — dir `13.2.11-23/` (2020-01-29)
| file | size | role |
|---|---|---|
| 32023o0.tree.tar.lzma | 485M | root tree, pre-extracted (FETCHING) |
| 32023o0.tree.tar.lzma.md5 | 56B | official MD5 |
| 32023o0.img | 751M | NAND image (identified; NOT fetched — see method note) |
| 32023o0.img.md5 | 46B | (for the .img) |
| 32023o0.activities.txt / .packages.txt / .libraries.txt | small | bundle lists |
| 32023o0.usb | 1.2G | USB install image (not needed) |
| 32023o0.zd (+.md5, .zsp) | 606M+ | alternate deploy format (not needed) |

**MD5 verification — BOTH OK (2026-12-11 ~19:15 UTC):**
- os883.tree.tar.lzma = `709302a01107d6767abfe20073647a7b` — matches server os883.tree.tar.lzma.md5 ✓
- 32023o0.tree.tar.lzma = `fde862a7be1b53a649119a2775226490` — matches server 32023o0.tree.tar.lzma.md5 ✓
- Both archives pass `xz -t` (xz container format, not lzma-alone). Server .md5 format is `<hash>  <filename>`.
- Card-side copies re-verified by md5sum after scp (logged in §3 when transferred).

**Method decision (yours-to-decide item, per HERMES-START §3):** the official release
dirs publish OLPC-pre-extracted root trees (`*.tree.tar.lzma`) with their own official
MD5s. Using those instead of downloading the 649M/751M NAND `.img` files and
JFFS2-extracting with jefferson: same content from the same official source, official
checksums either way, and it removes an error-prone userspace extraction step. The
`.img` + `.img.md5` files are recorded above and can be fetched later if the architect
wants the raw NAND images for any reason. (jefferson venv therefore not needed.)

Local store: `~/Build/Apps/artifacts/m2-stock/` (Pi, 49G free). Fetch script:
`fetch-m2.sh` there (wget -c resumable; background job proc_173cc70cb048, notify on
`=DONE=`).

### xo1-132 (.65) reachability probe — read-only
- TCP 22 OPEN; host key accepted into known_hosts (ECDSA, first contact TOFU).
- SSH auth DENIED for root and olpc (publickey/password) — the Pi's key is not yet
  authorized on .65. Owner action needed (this is exactly M2b checklist step: add the
  Pi's key via ssh-copy-id, run by owner). Until then .65 stays "reachable, not
  usable" — noted, not blocking anything else.

## 2. Stock bundle metadata (fetched with the trees)

### os883 (11.3.0) activities:
Abacus-24, Browse-129.1, **Calculate-37**, Chat-71, Clock-6, Distance-28, Etoys-113,
FotoToon-10, HelloWorld-3, Help-13, ImageViewer-18, Implode-10, Jukebox-23, **Log-26**,
Maze-14, Measure-34, Memorize-36, Moon-13, **Paint-37**, Pippy-40, Portfolio-11, Read-92,
Record-93, Ruler-13, Scratch-20, Speak-33, TamTamEdit-60, TamTamJam-60, TamTamMini-60,
TamTamSynthLab-60, **Terminal-35**, TurtleArt-114, Write-77.
libraries: Biology-10, ICDL-8, JamendoMusic-5, NatureImages-8, TranslationDictionary-8,
Wikibooks-8, WikisliceChemistry-en-8, WorldDigitalLibrary-5, WorldFactbookMaps-6.

### 32023o0 (13.2.11) activities:
Browse-157.5, **Calculate-45.1**, Chat-85.1, Clock-21, Distance-36, **GetBooks-19**,
Help-20.1, ImageViewer-64.1, Implode-19.1, Jukebox-34, **Log-40.1**, Maze-28.2,
Measure-53.1, Memorize-55.1, Moon-18.1, **MusicKeyboard-8.10**, **Paint-69**, Pippy-72.3,
Read-118.2, Record-104, Scratch-25, Speak-52.1, **StopWatch-20.2**, TamTamEdit-68,
TamTamJam-68, TamTamMini-68, TamTamSynthLab-68, **Terminal-46.2**, **TurtleBlocks-218**,
Write-100.
libraries: Biology-9, ICDL-8, JamendoMusic-5, NatureImages-8, TranslationDictionary-8,
Wikibooks-8, WikisliceChemistry-en-8, WorldDigitalLibrary-6, WorldFactbookMaps-6.

Differences 883 → 32023o0 worth noting for M2b: no Abacus/Etoys/FotoToon/HelloWorld/
Portfolio/Ruler; adds GetBooks/MusicKeyboard/StopWatch/TurtleBlocks; Write-77→Write-100.

Measurement-relevant stock bundle ids (from official metadata; confirm against tree
contents in item 3): **883: Calculate-37, Paint-37**, Terminal-35, Log-26 ·
**32023o0: Calculate-45.1, Paint-69**, Terminal-46.2, Log-40.1.

## 3. Unpack + transfer to the card's USB drive [DONE ~20:05 UTC]

Transfer: tar-over-ssh pipe (scp died — see Log; card sshd likely lacks the SFTP
subsystem). Both lzma → /mnt/xosugar-drive/m2-stock/ (drive: 28.2G, 18.1G free;
mounted via the i38_boot idiom — busybox blkid ignores -L/-t, parse plain output).
The transfer job md5-verifies card-side after the pipe (slow on the card CPU —
minutes, not seconds; do NOT run competing md5sums while it transfers).

**Layout discovery — the official tree tarballs are NAND layouts, NOT flat rootfs:**
- os883: real rootfs under `versions/pristine/883/` (contains usr/bin/sugar,
  sugar-launch, sugar-xos, sugar-install-bundle ✓; bin/sh to confirm post-extract).
- 32023o0: real rootfs under `versions/run/23/` (peek showed run/, security/, sys/,
  usr/ inside it; top level also has skeleton security/, sys/, proc/, lost+found/).

**Plan (reuse campaign tooling, no hand-rolled mounts):**
1. ~~Stage-extract on the card~~ — **FAILED 19:28 UTC, root-caused:** the card's
   `xz`/`unxz`/`lzma` are all BusyBox v1.37.0 multicall stubs (`/usr/bin/xz ->
   ../../bin/busybox`) that silently emit NOTHING on real .xz streams (pipe test:
   0 bytes, 0 errors, `tar: short read` rc=1 on both archives). Not OOM (MemAvailable
   180 MB, no oom lines in dmesg); card python is 2.7.18 (no lzma module). The
   earlier "card has xz/unxz" note was wrong — they exist but are inert.
   **Fix v2 (20:0x UTC): extract on the Pi AS ROOT (sudo NOPASSWD — noted per SOP),
   stream the INNER rootfs tar into `xo-sugar-chroot load` on the card.** Two prior
   failures root-caused: (1) card-side extract — inert BusyBox xz stubs above;
   (2) unprivileged Pi-side extract — `tar: Cannot mknod: Operation not permitted`
   on the tree's device nodes (dev/zero, udev/devices/loop*, …) as skorpin. Root
   extraction keeps full fidelity (uid/gid/mode/setuid/devices); the card-side root
   tar inside `load` restores it all from the headers. Inner-tree choice: **883 →
   `versions/pristine/883/`** (factory-canonical stock 11.3.0-883; the tarball also
   carries `versions/run/883/` — the deployed copy — sizes recorded when extracted);
   **13.2.11 → `versions/run/23/`** (its only version dir). Pi staging cleaned with
   sudo before re-extract (the partial 1.3G skorpin-owned staging could not be
   rm'd as the user — sudo rm handles it). Wire stays uncompressed (~2.3 MB/s) →
   ~11-15 min/tree. Runner: Pi-side `m2-load-trees.sh` v2 (tracked job;
   =LOAD-DONE=/=FAIL markers; results read via process_manage — completion
   notifications do NOT arrive in this TUI session).
2. Verify inner rootfs (now on the Pi before streaming): `<inner>/bin/sh` executable
   (load dies without it), `<inner>/usr/bin/sugar`, du -sh.
3. Placement via the campaign loader (per tree):
   `(cd <inner> && tar -cf - .) | ssh card 'XO_SUGAR_TREE=stock113|stock1311 xo-sugar-chroot load'`
   The tool empties /mnt/xosugar-drive/trees/NAME, unpacks, bind-mounts
   proc/sys/dev/dev/pts/run/dbus/tmp/.X11-unix onto /mnt/xosugar-NAME, validates
   /bin/sh, and on `start` handles olpc user, video group, machine-id, session dbus,
   avahi policy — all previously debugged edge cases. Tree names satisfy its
   [a-z0-9] rule. Stock trees carry their OWN /home/olpc profile from the image
   (no keep/ dir yet) — stock fidelity preserved.
4. Sanity per tree (post-load, via `xo-sugar-chroot run`): etc/os-release PRETTY_NAME,
   python version (usr/bin/python*), activities dir (Calculate/Paint ids vs metadata
   §2), libX11.so.6 + libXtst.so.6 present, xwd binary present?, usr/bin/sugar*.

**Single-Sugar-stack procedure for the stock-Sugar attempt (item 3b).** The card's
resting sugar is NOT init-spawned directly: `/etc/init.d/S90xweetx-session` runs
`/usr/bin/xweetx-session` (a restart loop: session exits → relaunched after 2 s,
failover xweetx↔desktop, gives up after 3 consecutive fails) → `dbus-launch sugar`
as user olpc → sugar-session → metacity, all on X :0. To pause the card stack for a
stock-Sugar run: **kill the xweetx-session pid FIRST**, then the sugar chain
(sugar-session/metacity); killing only sugar gets it relaunched in ~2 s. To restore
afterwards: `/etc/init.d/S90xweetx-session start` (or `nohup /bin/sh
/usr/bin/xweetx-session &` as root) — verified procedure, exact pids recorded at run
time. The tools check (item 3a) does NOT need the card sugar stopped (xwdump/waitgone
just observe :0).

**Tool dependencies found by full read (for items 3-4):**
- xwdump.py: libX11.so.6 only; pure observation; i386 struct layout fixed per
  architect note e7b25d4 (sizeof=92) — matches an i586 chroot.
- i38_waitgone.py: imports i38_measure (both files must sit together in the chroot);
  exit 0 GONE / 1 STILL-PRESENT / 2 X-error.
- i38_measure.py: needs libX11.so.6 + **libXtst.so.6** (XTEST clicks) + **xwd**
  binary (shot step; degrades gracefully — prints `SHOT rc=…` and still prints
  RESULT 5A/5B). Clicks at given icon coords — so its full run belongs to the
  stock-Sugar phase (clicking while the card frame is up would poke the card stack);
  the tools-check phase validates its import/X-connect/bundle_windows scan via a
  `python -c` driver instead.
- **For item 4 (real stock-XO runs):** if a stock device lacks xwd, capture must not
  rely on an in-tree xwd — plan a small ctypes XGetImage capture piped over ssh into
  m2_stock_run.sh (note carried forward).

## 4. Chroot rehearsal on .152 [PENDING]

Approach: bind /proc,/sys,/dev,/tmp/.X11-unix into each stock tree on the card (6.18
kernel, fbdev X, single Sugar stack — card as 38 left it), then run our tools with the
stock tree's OWN python + libX11 (piped, stdout-only — same discipline as the hard
rule). Tools: xwdump.py, i38_measure.py, i38_waitgone.py + capture commands.
Python-2 compatibility audit of the tools: PENDING (result recorded below before
running anything).
Then attempt each stock Sugar session against our X (:0): if home view is reached →
screenshot (xwd, piped), record stock bundle ids for Calculate/Paint, icon positions
in the ring, Stop button position. If a stock Sugar won't start after two attempts
(rule 7), write up why and move on — the tools check still counts.
**Rehearsal finding (~20:25 UTC): both stock trees ship a FACTORY-EMPTY home/ (no
olpc dir; mtime Nov 2 2007).** xo-sugar-chroot start creates the user/home, so each
stock sugar will likely present its OWN first-run wizard before any frame — same
family as the resting stack's wizard (see the Instruction-38 report correction).
Handling: attempt wizard completion via XTEST clicks with a screenshot per step;
if blocked (e.g. nickname keyboard input) after two attempts, write it up per rule 7
(the tools check still counts). The frame-vs-wizard pre-check (b59c55f) applies to
the stock attempt itself: capture first, verify what's on screen before recording
positions.

### 4a. Tools check — DONE ~20:55 UTC, PASS on both trees (item 3, first clause)

Factory-home merge completed first: home/olpc 287.2M / 33 activities into
stock113, 296.4M / 30 into stock1311 (Activities + Library). Previously-missing
files verified present post-merge (Record/collab.py, Maze *.eml ×2,
Library/Biology/library.info). Two merge gotchas logged: (1) Pi-side staging is
root-owned (sudo extract) → an unprivileged tar silently skipped 15
restrictive-mode files, and the pipeline masked tar's failure exit (pipeline rc =
the ssh side's) — fixed with sudo-tar-to-staging-file + stdin redirect;
(2) the trees' `root` entries were DANGLING SYMLINKS from the image (busybox
`mkdir -p` reports that as ENOENT — the earlier "drive vanished" scare was this,
not a mount problem); replaced with real dirs, tools staged at <tree>/root/*.py
via cat-pipe (dropbear has no SFTP).

Results (full transcript in session log):
- **stock113**: `/usr/bin/python -V` → **Python 2.7** · xwdump.py → 14-line window
  dump of live :0, rc=0 (root 1200x900; metacity pid 1440; sugar frame 0x00800003
  1200x900 viewable pid 1430) · i38_waitgone.py org.laptop.Calculate 5 →
  **"GONE after 0.0 s (org.laptop.Calculate)" rc=0** · i38_measure.py (no args)
  reached main()→argv — and since x11/xtst CDLLs are MODULE-LEVEL (lines 10/34),
  that proves **libX11.so.6 + libXtst.so.6 load under the stock tree's own
  python** (waitgone's success re-proves it via its runtime import of
  i38_measure).
- **stock1311**: identical — **Python 2.7.3** · xwdump rc=0 (same 14 lines) ·
  waitgone **GONE rc=0** · measure module-init proven.
- **xwd availability differs** as flagged in §2: stock113 has NO xwd binary;
  stock1311 HAS /usr/bin/xwd → M2a capture needs the piped fallback (ctypes
  XGetImage over ssh) or card-side xwd; M2b can use the tree's xwd.

i38_measure's full XTEST click path gets exercised in 4b (stock Sugar running).

### 4b. Stock Sugar attempts — stock113 DONE ~21:35 UTC: HOME VIEW REACHED, all artifacts recorded

Single-stack procedure executed as documented (report §3): killed xweetx-session
first (pid 1418), then the sugar chain (1430/1433/1440), residue 0 → started
`XO_SUGAR_TREE=stock113 xo-sugar-chroot start` (tool took the lock as apps,
240 min; created olpc user/home handling; stack came up complete: sugar-session
2139 + metacity 2151 + gconfd-2 2154 + datastore-service 2161, later
mission-control-5 2469 + gnome-keyring-daemon 2471). Xorg log clean.

**First-run wizard (as predicted — factory-empty profile):** start ~75 s to first
paint; wizard = **Name step** (field ~(620,432), caret-focused; **Next ~(1143,858)**
disabled until non-empty) → **color step** ("Click to change color:" + yellow
figure ~(600,430); Back ~(60,858); **Done ~(1140,858)**) → **home view reached**.
Typed nick "xo39" via XTEST keys (type.py: XKeysymToKeycode + FakeKeyEvent —
works; note: piped py2 scripts must be pure ASCII or carry a coding line —
em-dash in my header comments broke the first pipe, fixed).

**Keyring storm (behavioral finding):** after Done, gnome-keyring-daemon began
repeatedly prompting "New Keyring Password … create a new keyring called
'Default'". Cancel-click, Esc, and killing the prompt process did NOT stick —
a fresh gnome-keyring-prompt spawns each time (daemon re-requests). It only
covers the canvas CENTER (dialog window 448x241 @ (380,348)) — **ring icons,
toolbars and the top bar stay clickable**, so it does not block measurements.
Left in place for the run. (M2a checklist: owner may set any password once to
stop it, or ignore.)

**Home view (t6/t13):** dark top bar (search pill left ~(50-225,30); circle-dot
button ~(1062,27); hamburger ~(1120,27)); ~26 gray line-art icons in a RING on
off-white canvas. **Paint icon renders ORANGE after use** (used-activity
highlight). Ring positions (1200x900, stock-883 geometry — DIFFERENT from the
modern campaign ring):
- **Calculate ≈ (750,735)** — CLICK-VERIFIED: launched `calculate.Calculate -s
  -b org.laptop.Calculate` (pid 2983), window `bun=org.laptop.Calculate name=
  "Calculate Activity"` viewable 1200x900.
- **Paint ≈ (350,290)** — CLICK-VERIFIED: launched `OficinaActivity.OficinaActivity
  -b org.laptop.Oficina` (pid 2820), window `bun=org.laptop.Oficina name=
  "Paint Activity"` viewable.
- Decoys distinguished by full-res region-crop vision: **Abacus ≈ (915,355)**
  (beads glyph — earlier passes mislabeled it "Calculate"), 3×3 grid ≈ (930,500)
  (likely Memorize), turtle ≈ (870,290), snake ≈ (820,235), edit-doc ≈ (935,430),
  globe ≈ (820,695), waveform ≈ (680,760), clock ≈ (610,160).

**Stop-button flow (stock-883-specific!):** Stop = white octagon top-right of
the dark activity toolbar (y 0-55) at **(1118,30) for BOTH Calculate and Paint**
(modern campaign: Calc 1120,30 / Paint 1155,30 — different geometry). BUT stock
883 stop ≠ instant close: **Stop → Journal "Name this entry" view** (header bar
y~60-110: notebook icon, title prefilled "Paint Activity"/"Calculate Activity",
**checkmark/save button ~(1120,85)**) → checkmark → activity process exits,
frame/ring returns (verified: pids 2820/2983 gone, frame window viewable again,
t13/t15 ring restored ~67 KB). The M2a runner MUST handle this extra step (and
the save-to-journal side effect: two journal entries now exist in the rehearsal
tree's datastore — harmless, on USB).

**Frame-hides-during-activity:** with an activity running, the ring is not
drawn (t10 "empty canvas" was the normal transition, not a crash) — captures
must target the activity state, and waitgone semantics apply to the activity
window, not the frame.

**Log noise (all benign, consistent with the architect's note):** "Cannot
unfreeze the DCON" appears in the STOCK tree's own shell.log too (expected on
6.13+ regardless of userland); telepathy `GetStatus` UnknownMethod warnings
(mission-control version mismatch); `No gtk.AccelGroup` warnings; ohm
ServiceUnknown absent here (stock stack doesn't call ohm).

**i38 tool compatibility proven end-to-end on stock userland:** the scan
pattern (`_SUGAR_BUNDLE_ID` via xwdump) found both activity windows exactly as
on modern; waitgone/measure plumbing unchanged. stock113 has NO xwd binary →
M2a screenshots must use card-side xwd (as done here: `DISPLAY=:0 xwd -root
-silent` on the card, piped to the Pi) or a ctypes capture fallback.

Artifacts: /tmp/m2-stock113-t{1..15}.xwd on the card + /tmp/m2-stock113-t*.png
on the Pi (t6 home view, t11 Paint, t13 ring+orange-Paint, t14 Calculate,
t15 ring restored); wizard clicks via artifacts/m2-stock/{click,type}.py.

**stock1311 attempt: next** (its wizard may differ — python2 jarabe 0.10x-era
first-run flow; rule 7 applies if it won't reach home view in two attempts).

### 4c. stock1311 (13.2.11) — wizard walked via XTEST, ~21:55 UTC

Started after `XO_SUGAR_TREE=stock113 xo-sugar-chroot stop` (clean) +
`XO_SUGAR_TREE=stock1311 xo-sugar-chroot start` (lock retaken as apps, 240 min).
Stack: `python2 -m jarabe.main` (3379) + dbus + **dconf-service** (this
generation ships dconf — unlike the modern tree that needs the
GSETTINGS_BACKEND=keyfile workaround) + at-spi; NO metacity in the initial
process list (jarabe.main manages its own compositing path — to confirm).
First paint ~80 s (slower than 883's ~75 s cold). shell.log: only benign
GTK theme-parse warnings (gtk-widgets.css pseudo-classes), no errors.

**Wizard (differs from 883 — 4 steps, Next-style nav):**
1. **Name** — field ~(600,437) caret-focused; typed "xo39" via type.py ✓;
   **Next ~(1143,857)**.
2. **Color** — figure ~(600,430); Back ~(60,857); **Next ~(1143,857)**
   (NEXT, not Done — unlike 883's Done here).
3. **Gender** — "Select gender:" ~(600,381); female glyph ~(525,435)
   (rendered larger/default), neutral dot ~(600,435), male ~(675,435);
   Back ~(60,857) + Next ~(1142,857); advanced without clicking a glyph.
4. **Grade (final)** — "Select grade:" ~(600,381); 11 stick figures
   Preschool(148,430) → Adult(1050,430), 4th Grade pre-enlarged ~(600,425);
   Back ~(60,857) + **Done ~(1145,857)**. **Done is DISABLED until a grade is
   picked**: first Done click was a no-op (t7 stats == t6); clicked 4th Grade
   (600,425) → Done → wizard completed (t8 = blank transition, same signature
   as 883's post-Done frame-rebuild).

Artifacts: /tmp/m2-stock1311-t{1..8}.xwd (card) + .png (Pi).

**Home view (t9+, ~22:10 UTC):** frame = top bar y0-55 (search pill ~(135,28),
view-switch ~(1063,28), hamburger ~(1120,28)), light field, radial ring of
**15 icons** around the green figure (~(600,465)) + notebook (~(600,525)).
Bottom taskbar appears with an activity open (friend icon ~(25,875) + "xo39").

Ring inventory (pixel-level scans, normal contrast — two passes agreed):
StopWatch (325,343) · face/Speak? (307,427) · cat/Record? (308,511) ·
ImageViewer (335,595) · S-curve/? (377,670) · **PAINT (445,722) —
CLICK-VERIFIED: bun=org.laptop.Oficina, window "Paint Activity", proc
`python2 /usr/bin/sugar-activity OficinaActivity.OficinaActivity` (pid 3948)** ·
piano/MusicKeyboard (521,760) · Moon (605,770) · **MEMORIZE (686,760) —
CLICK-VERIFIED: bun=org.laptop.Memorize (pid 3676)** · waveform/Measure? (770,722) ·
Maze/Labyrinth (835,670) · blocks/TurtleBlocks? (880,597) · Help "?" (910,515) ·
book+globe/Read? (900,423) · hand+waves/Clock? (882,342). (? = glyph not
matched to an activity with confidence.)

**Calculate: NOT on the default ring.** Installed in the tree
(Calculate.activity present) but the chroot profile's favorites.store is
EMPTY — my favorites/keyfile copies went to the card's real /home/olpc (which
only the resting old stack reads), so this ring is 13.2.11's DEFAULT set,
which differs from 883's. Frame search ("Search in Home" pill): typing
"Calculate" + Return (keycode 36 via keysym 0xFF0D) produced NO results
dropdown and no launch (two captures, 10 s apart, stable). Bundle id read
from the tree instead (read-only): `Calculate.activity/activity/activity.info`
→ **`bundle_id = org.laptop.Calculate`** (matches campaign expectation;
launch on this tree NOT verified — no ring icon, no search result).
Conclusion:
**positions/ring content are boot-and-profile specific — runner must discover
at runtime (architect note a90175f); never hardcode.** To exercise Calculate
on a real stock boot: add it to favorites first, or locate its icon on the
actual boot's ring.

**Stop flow: immediate close, no dialog — verified twice** (Memorize and
Paint, both via (1120,28), activity procs gone ≤6 s). Same as 883; DIFFERENT
from the modern tree's Journal-name-entry stop. TRAP: (1120,28) in the HOME
view is the hamburger menu — stop coords are only valid with an activity
window open (runner must check window presence first).

**Keyring dialog** ("Choose password for new keyring" / 'Default'; Password +
Confirm fields; Cancel (777,277) / Continue (872,277)): appears over the home
view shortly after first paint; **blocks the frame search UI while open**;
Cancel closes it (t14 blank-transition signature); no reappearance observed
in ~2 min afterwards. Same behavior family as stock113 → chroot-caused (no
session keyring daemon in chroot). Per architect note: whether a real stock
boot shows it is UNKNOWN — not counted against stock either way.

Launch timing: Memorize and Paint both up ≤15 s from ring click (vs 883's
~13 s) — same order, slower generation. Artifacts: t9-t18 on card /tmp +
Pi /tmp (PNG).

### 4d. A-1 method live-verified on stock1311 (sugar-launch), ~23:45 UTC

**REHEARSAL LABEL (architect note A-2, 2026-12-12):** every timing in this section
is stock userland in a chroot on OUR 6.18 kernel (injected env, no login session):
REHEARSAL numbers — not M2 results, never stock baselines, and never tabulated
against our own numbers.

Architect note A-1 (1397408) tested against the LIVE stock1311 chroot session:

**Mechanism (as observed — corrects A-1's assumption for this tree):** 13.2.11's
`/usr/bin/sugar-launch` does NOT delegate the launch to the shell. It asks the
shell over D-Bus only for `org.laptop.Shell.GetBundlePath(bundle_id)`, then
**execs the activity itself** (`os.execvpe(cmd, sugar3.activityfactory.
get_environment(bundle))`). So "the shell still sees the launch" is FALSE for
1311's sugar-launch (the activity registers with the shell afterwards, once up).
883's sugar-launch (2612 B) and ours: verify their mechanism the same way before
relying on A-1 there.

**Env gap (found via crash):** `get_environment()` sets only SUGAR_BUNDLE_PATH /
SUGAR_BUNDLE_ID / SUGAR_ACTIVITY_ROOT / PATH (+SUGAR_LOCALEDIR for user
activities). Paint's `telemetry.py:102` reads `os.environ['SUGAR_BUNDLE_VERSION']`
unconditionally → **KeyError, activity dies before any window** (first Paint
sugar-launch attempt). Calculate has no such dependency → launched fine.
Fix deployed: `/root/m2-sl.sh` v4 (card) injects SUGAR_VERSION (per tree:
1311=0.112, 883=0.94.1), SUGAR_BUNDLE_ID, SUGAR_BUNDLE_VERSION (auto-read from
the bundle's `activity/activity.info`), runs as uid 1000 via python setuid
(no setpriv in tree), DETACHED (trailing `&` — v3 lost it; without it the ssh
channel stays attached to the activity and any Pi-side polling deadlocks; the
v3 "Paint failure" was exactly this, not the env).

**Measured (Pi-side xwdump polling ~1.5 s/iter incl. ssh overhead; T0 = launch cmd):**
- Calculate (org.laptop.Calculate): **5a = 39.0 s, 5b = 39.1 s** (pid 4682,
  1200x900 map=viewable "Calculate Activity") — FIRST launch after a stop.
- Paint (org.laptop.Oficina): **5a ≈ 30.0 s** (200x200 unmapped placeholder
  window with bun= set), **5b ≈ 37.0 s** (1200x900 map=viewable, pid 5387).
  Window lifecycle: placeholder-first, real window ~7 s later. One earlier
  instance mapped at **1215x900** (15 px wider than screen — geometry quirk,
  second instance 1200x900; noted, not chased).
- Launch cmd returns in <1 s when detached ✓.
- **Stop: immediate, clean — 5/5 verifications** (incl. two stacked activities
  stopped sequentially; proc scan empty ≤6 s after click at (1120,28) with an
  activity focused).

**Other findings:**
- Stray home-view background click (~center) launched **HelpActivity** via an
  open menu — avoid stray clicks; stop coords only valid with activity focused.
- **metacity IS running on 1311** (pid 3426) — §4c's "NO metacity in initial
  process list" corrected: it starts later in the session (jarabe.main path).
- Keyring dialog: Cancel-only policy per A-1/RULES THAT BITE — complied
  throughout (never typed a password). Appears on BOTH stock trees' chroots;
  cause: chroot has no PAM login (gnome-keyring normally unlocked at login);
  real-boot presence unknown; time not counted against stock.
- sugar-launch exists in BOTH stock trees (1311: 2740 B, 113: 2612 B, dated
  Nov 2007 — image build timestamps). Ours (/mnt/xosugar-modern): tree was not
  mounted at check time — verify `usr/bin/sugar-launch` when the modern tree is
  mounted for the A-1 re-measurement phase.

### 4e. Runner dry-run (item 4) — 2026-12-12 00:58 UTC, rc=0

`tools/m2_stock_run.sh` completed (was a v0.1 skeleton): A-1 sugar-launch mode
default + optional `--click bundle=x,y` cross-check; pipe-only tool discipline
(stdin-piped xwdump/click/type; i38_waitgone staged on our card, pipe-scan
fallback for real stock devices); native mode coded for M2b (.65: su + native
sugar-launch + tmpfs-only staging — NOT exercised, first real run validates);
runtime-supplied stop coords (never hardcoded); keyring Cancel-only handling.
Helpers moved into the repo: tools/click.py, tools/type.py, tools/m2-sl.sh
(v5: chroot|native modes, M2SL_LOGDIR).

Dry-run vs the LIVE stock1311 chroot session (Calc + Paint):
- stage ✓ (6 tools + launcher → card /root/m2-tools) · discovery ✓ (shell pid
  3379, session D-Bus from /proc environ) · pre-capture ✓ (2,160,875 B = the
  fb0-native frame signature) · keyring check ✓ (none present).
- **Calculate: 5a=39.7 s, 5b=39.7 s** (pid 5658, 1200x900 map=viewable) —
  reproduces the manual 39.0/39.1 (§4d). Stop: **GONE after 0.1 s** via the
  reused i38_waitgone.py (stock-userland proof through the runner).
- **Paint: 5a=37.6 s, 5b=37.6 s** (pid 5701, **1215x900** — wide-geometry
  quirk reproduced; one earlier instance mapped 1200x900; both logged, not
  chased). Stop: GONE after 1.3 s.
- rc=0; artifacts: ~/Build/Apps/artifacts/m2-stock/runs/192.168.3.152-stock1311-20261212T005813Z/
  (pre.xwd, per-bundle 5b shots, run.log).
- Timings stable ~35-40 s for this tree via sugar-launch (vs ~13-15 s ring-click
  on the 883 chroot — also a rehearsal number) — slow generation + D-Bus path;
  consistent across 3 runs.
Numbers from this section are ALWAYS labeled "stock userland on our kernel" — never
"stock baseline"; per architect note A-2 they are REHEARSAL numbers (chroot on our
kernel, injected env, no login session), not M2 results, and are never compared
with ours in a table.

### 4f. Card restore (as 38 left it) — 2026-12-12 ~01:25 UTC, verified

- `xo-sugar-chroot stop` → session shell died but launcher remnants survived
  (su 3374 / dbus-launch 3382 / metacity 3426 — SIGKILL needed for two; recorded:
  `stop` does not guarantee full process cleanup on this tool version).
- Resting session restarted cleanly via `/etc/init.d/S90xweetx-session stop+start`
  (single session: sugar-session 6213 + own metacity 6223 `-d :0`).
- **Screen = first-run wizard (color step) = the normal resting state** (vision-
  verified capture: artifacts dir runs/…; wizard ≠ fault — empty gconf profile).
- xo-sugar-chroot: **0 processes**, trees unmounted; kernel 6.18.66-olpcmodern
  (tag 618) normal boots, no trial armed; X on fbdev, 1200x900 single mode
  (canonical config untouched — Instruction 39 never touched kernel/X config).
- Benign leftovers on card (our device, documented): /root/m2-tools/ (runner
  staging), /root/m2-sl*.log (launcher logs), /tmp/m2-stock1311-* captures
  (tmpfs — gone on reboot). All durable artifacts already pulled to the Pi
  (runs/ dirs + report).

**Instruction 39 COMPLETE** (items 1-5 done, all pushed: 0ca0068 → 7b7566e;
card as 38 left it). Queue next: Instruction 40 (bench camera, ca0f0a7) → 36.

## 5. tools/m2_stock_run.sh [DONE — §4e, commit ff0590a]

Pi-side runner for the stock XOs over SSH, reusing the i38 scripts with the stock
parameters found in item 4. Read-only per the hard rule. Dry-run every part against
the chroot first. — Completed per A-1 (sugar-launch default mode); dry-run rc=0 vs
live stock1311 chroot (§4e); native M2b path coded, unexercised.

## 6. workshop/M2-STOCK-CHECKLIST.md (owner checklist) [DONE — filled from rehearsal, commit 7b7566e]

One page, plain steps: M2b on .65 (enable SSH on stock 13.2.11 — note enabling SSH on
a stock XO writes host keys to internal storage exactly once; owner decision, owner
hands; ssh-copy-id the Pi's key; how the owner tells Hermes the IP; duration; what
Hermes does; how to put it back) + M2a on .152 (pull the BEETX card, boot stock 11.3,
same SSH procedure, run, put the card back).

## Done-when checklist (copied from the instruction)

- [x] both images fetched + checksum-verified, URLs+sums recorded here [45m] — DONE ~19:15 UTC: MD5s OK (§1), xz -t clean, metadata txt fetched; trees on Pi in ~/Build/Apps/artifacts/m2-stock/, scp to card running (proc_8078bae7488e)
- [x] both root trees unpacked + on the card's USB drive (stock113, stock1311) [60m] — DONE ~20:05 UTC: stock113 = 983.2M (inner versions/pristine/883; Fedora-14 era, no os-release), stock1311 = 1.3G (inner versions/run/23; PRETTY_NAME "Fedora 18 (Spherical Cow)"); both loaded via xo-sugar-chroot + mounted with binds (proc/sys/dev/dev-pts/run-dbus/tmp-X11); lock free; drive 15.0G free; Pi staging kept in artifacts/m2-stock/{x883,x1311} (sudo rm when no longer needed)
- [x] tools run with each stock tree's Python/libX11 in the chroot on .152, output quoted [45m] — DONE ~20:55 UTC (§4a): stock113 Python 2.7 / stock1311 Python 2.7.3; xwdump.py full 14-line dump rc=0 on both; i38_waitgone.py "GONE after 0.0 s" rc=0 on both; i38_measure.py module-level libX11+libXtst CDLLs proven loaded under stock libs; xwd missing in stock113 / present in stock1311 (capture fallback noted for item 4)
- [x] each stock Sugar started in the chroot to home view — DONE ~22:25 UTC (§4b/§4c): BOTH trees reached home view (first-run wizard walked via XTEST); bundle ids verified vs tree (Calculate org.laptop.Calculate v45.1, Paint org.laptop.Oficina v69 on 13.2.11; Calculate v37 on 883); Memorize (686,760) + Paint (445,722) click-verified on 1311; stop = immediate close ((1120,28) with activity focused; hamburger trap in home view); Calculate NOT on the 1311 default ring (empty favorites) + search finds nothing — sugar-launch (A-1) covers it (§4d)
- [x] tools/m2_stock_run.sh committed + dry-run against the chroot — DONE ~01:00 UTC (§4e, commit ff0590a): A-1 sugar-launch mode + optional click mode; dry-run rc=0 vs live stock1311 (Calc 5a=39.7/5b=39.7, Paint 5a=37.6/5b=37.6, stops GONE 0.1s/1.3s via reused i38_waitgone.py)
- [x] workshop/M2-STOCK-CHECKLIST.md committed — DONE ~01:10 UTC (commit 7b7566e): all [FILL]s resolved from rehearsal; real-hardware-only unknowns honestly marked [?] (M2a SSH/net; xo-enable-ssh.sh unexercised on hardware)
- [x] this report committed; card left as 38 left it — DONE ~01:30 UTC (§4f: resting wizard on screen verified, 0 chroot procs, 618 normal boot no trial, X fbdev 1200x900; xo-sugar-chroot stop remnants needed SIGKILL — noted); pushed. Queue: Instruction 40 (bench camera, ca0f0a7) inserted BEFORE 36

## Log

- 01:30 UTC — Instruction 39 COMPLETE: report+STATUS final commit; card restored
  as 38 left it and verified (§4f). Next per queue: Instruction 40 (ca0f0a7).

- 18:0x UTC — push of Instruction 38 report/status (pre-approved, §5); pull brought
  Instruction 39 (fdf4ff8) + architect STATUS update (837a244); rebased clean, pushed.
- 19:0x UTC — instruction read; BASELINE.md M2 definitions read; .65 probe (port open,
  auth denied); image dirs located; fetch started (background proc_173cc70cb048).
- 19:15 UTC — item 1 DONE: both tree tarballs MD5-verified against official server
  sums, xz -t clean; tools py2-compat static scan clean (shebangs `env python`, no
  f-strings/py3-only calls; real validation = chroot run in item 3). Rule 8 identity
  check green on card; XOSUGAR drive mounted (28.2G, 18.1G free); card has xz/unxz
  (BusyBox tar has no -z, but xz pipes pre-decompressed data). scp of both lzma to
  /mnt/xosugar-drive/m2-stock/ running in background (self-md5s after copy).
- 19:2x UTC — scp transfer DIED silently (no process, no conn, target dir empty;
  suspected cause: OpenSSH>=9 scp uses the SFTP subsystem, which the card's sshd may
  not provide — plain ssh exec works, proven all day). Relaunched as a tracked
  tar-over-ssh pipe (campaign-proven pattern): tar -cf - | ssh 'tar -xf - -C
  /mnt/xosugar-drive/m2-stock/', then card-side md5sum verification; notify on
  =XFER-DONE=/=XFER-FAIL=.
- 19:25 UTC — structural findings written into §3: NAND-layout tarballs (883 rootfs
  under versions/pristine/883/, 13.2.11 under versions/run/23/), load-based placement
  plan via xo-sugar-chroot, xweetx-session stop/restore procedure for the single-stack
  rule, tool dependency list (libXtst + xwd for i38_measure; xwd-free capture noted
  for item 4). Card-side md5sum is CPU-bound (60 s timeout hit at ~950 MB — expect
  minutes; avoid competing hashes during transfer). Transfer ~90% at 19:25.
- 20:05 UTC — item 2 DONE (=LOAD-DONE=): stock113 983.2M + stock1311 1.3G ("Fedora
  18 (Spherical Cow)") loaded + mounted; three failures root-caused en route (dropbear
  no-SFTP; inert BusyBox xz stubs; mknod EPERM unprivileged) → sudo root-extract on
  the Pi (architect-approved, b59c55f). Display "anomaly" CORRECTED same window:
  resting screen = old-stack Sugar first-run wizard (empty gconf profile — normal),
  1200x900 native, DCON log line benign on 6.13+, pair failure re-root-caused
  (wizard overlay, not coords); power-cycle request withdrawn; full corrections in
  the Instruction-38 report + STATUS. Stock trees have factory-empty home/ → stock
  sugars will likely show their own first-run wizards in item 3b (§4 updated).