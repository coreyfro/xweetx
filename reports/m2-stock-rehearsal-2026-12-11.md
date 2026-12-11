# M2 stock-comparison rehearsal — Instruction 39 (2026-12-11)

Instruction: docs/HERMES-NEXT.md "Instruction 39, stock comparisons ready to fire".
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

## 3. Unpack + transfer to the card's USB drive [PENDING]

Plan: extract each tree (xz/lzma — userspace, no sudo needed on Pi), sanity-check the
tree layout (usr/lib/pythonX.Y, etc.), then place stock113/ and stock1311/ on the card's
USB drive (/mnt/xosugar-drive, LABEL=XOSUGAR). Card mount idiom (from i38_boot.sh —
busybox blkid ignores -L/-t, so parse plain blkid output):
`DEV=$(blkid | grep 'LABEL="XOSUGAR"' | head -1 | cut -d: -f1); mount -o noatime $DEV /mnt/xosugar-drive`.
Check drive free space first (need ~2× tree + tarballs).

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
Numbers from this section are ALWAYS labeled "stock userland on our kernel" — never
"stock baseline".

## 5. tools/m2_stock_run.sh [PENDING]

Pi-side runner for the stock XOs over SSH, reusing the i38 scripts with the stock
parameters found in item 4. Read-only per the hard rule. Dry-run every part against
the chroot first.

## 6. docs/M2-STOCK-CHECKLIST.md (owner checklist) [PENDING]

One page, plain steps: M2b on .65 (enable SSH on stock 13.2.11 — note enabling SSH on
a stock XO writes host keys to internal storage exactly once; owner decision, owner
hands; ssh-copy-id the Pi's key; how the owner tells Hermes the IP; duration; what
Hermes does; how to put it back) + M2a on .152 (pull the BEETX card, boot stock 11.3,
same SSH procedure, run, put the card back).

## Done-when checklist (copied from the instruction)

- [x] both images fetched + checksum-verified, URLs+sums recorded here [45m] — DONE ~19:15 UTC: MD5s OK (§1), xz -t clean, metadata txt fetched; trees on Pi in ~/Build/Apps/artifacts/m2-stock/, scp to card running (proc_8078bae7488e)
- [ ] both root trees unpacked + on the card's USB drive (stock113, stock1311) [60m]
- [ ] tools run with each stock tree's Python/libX11 in the chroot on .152, output quoted [45m]
- [ ] each stock Sugar started in the chroot to home view, or two attempts written up; stock bundle ids + icon/Stop positions recorded [90m]
- [ ] tools/m2_stock_run.sh committed + dry-run against the chroot [60m]
- [ ] docs/M2-STOCK-CHECKLIST.md committed [20m]
- [ ] this report committed; card left as 38 left it; pushed; then Instruction 36

## Log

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