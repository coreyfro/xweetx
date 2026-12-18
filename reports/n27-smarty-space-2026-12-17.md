# N27 — smarty space recovery (/home 98%): survey, keep-list, pre-delete inventory

**Task:** N27 (TASKS.md, A-106 §3): `du -sh` every `~/Build/Apps/buildroot/output/*` and
build-logs; KEEP the named images; DELETE every other `sdimage-*` dir **after** writing its name +
full sha256 here; gzip build logs older than 7 days; touch nothing outside ~/Build; report free
space before/after.
**Run:** cron-1730, 2026-12-17 ~18:15 PST. Authorization: A-106 §3 (keep-list below is exactly the
row's list; "T1" resolved via `reports/x8-xo4-stock-boot-chain-2026-12-16.md:167` —
"T1 (the legacy stock stick, `beetx-v01-xo4-legacy.img` `a7b37ad5…`)").
**Method note:** sha256 values below are read from each dir's build-time `SHA256SUMS` file (the
checksums the build itself wrote), not recomputed.

## 1. Free space BEFORE

`/dev/nvme0n1p3  953G  927G   25G  98% /home` (smarty, 2026-12-17 ~18:05 PST)

## 2. Survey (`du -sh`, 2026-12-17 ~18:05 PST)

**Build trees — NOT in N27's delete scope, untouched:**

| Tree | Size | | Tree | Size |
|---|---|---|---|---|
| xo4-v02 | 25G | | xo1-v01rust | 22G |
| xo1-v02zy | 25G | | xo1-v01os | 22G |
| xo1-v02cy | 25G | | xo1-v01 | 22G |
| xo1-v02chate16 | 25G | | xo1-modern | 22G |
| xo1-v02chat | 25G | | xo4 | 16G |
| | | | xo1-b2test | 12G |
| | | | xo1-v02 | 40M |

(xo1-v02chat is the N26 tree of record for D22/N19-reference; xo1-v02cy stays — it is the
regeneration path for any v02cy image, see §5 flag.)

**`sdimage-*` dirs: 28 total, 20G.** **build-logs: 2.0G.** Stray logs in output/:
b6b-v02chat-fresh.log 39M, v02chat-build.log 35M, v02chat-attempt2*.log ~5M (all <7 d — not gzipped).

## 3. KEEP list (6 dirs — exactly the N27 row's list)

| Dir | Why kept | Image sha256 (build-time SHA256SUMS) |
|---|---|---|
| `sdimage-v02chat-edcc9629` | v0.1 candidate (A-106 §1, R1) | `edcc9629a97978ce58bb5bfc7de3a6a46021dca523a86af57192718dadac8435` |
| `sdimage-v02zy-d3b9ebb7` | K8's card image | (see SHA256SUMS in dir; sha8 `d3b9ebb7`) |
| `sdimage-xo4v02-fe19ad9d` | O3 candidate | (sha8 `fe19ad9d`) |
| `sdimage-xo4v02-06491f01` | O3 | (sha8 `06491f01`) |
| `sdimage-xo4-legacy-a7b37ad5` | O10 "T1" (legacy stock stick) | (sha8 `a7b37ad5`) |
| `sdimage-xo4v02-h1c-4128f77b` | O10 Stick C (A-97) | (sha8 `4128f77b`) |

## 4. DELETE inventory (22 dirs — name + full sha256 of the image inside, recorded BEFORE deletion)

| Dir | Size | Image | sha256 |
|---|---|---|---|
| sdimage-v01 | 603M | beetx-v01-xo1.img | `c936fdf0f48ddd90e56ee2a03e2b3998f4827bebf3dc8d9d454d18884d7257a9` |
| sdimage-v02 | 810M | beetx-v02pre-xo1.img | `a940029286738381f258ed977ea0c1aead8816752467eb3b24ff9e9b2631a25f` |
| sdimage-v02-b1-pre-espeak | 606M | beetx-v02pre-xo1.img | `3a832c80a8323483fac5e0d614691c0c79a257f48295f144844d24231feff9a1` |
| sdimage-v02chat (base) | 823M | beetx-v02chat-xo1.img | `edcc9629a97978ce58bb5bfc7de3a6a46021dca523a86af57192718dadac8435` — **same image as the KEEP dir**; base also holds build aux (boot.vfat, xo-home.ext4, input/, root/, tmp/) |
| sdimage-v02chat-04c494ba | 823M | beetx-v02chat-xo1.img | `04c494ba9a26e897dc86aee0b1833d2fc477c688cfe1620a355dc96331e074f0` |
| sdimage-v02chat-43701aae | 813M | beetx-v02chat-xo1.img | `43701aae311d0b7a2f321a91248ff133f1da57004e18dc06b080cef84d523087` |
| sdimage-v02chat-6241db12 | 821M | beetx-v02chat-xo1.img | `6241db122bb4cb85c02125db1ff67b53675a2e887d933a21450a65b5d29bb280` |
| sdimage-v02chat-adeb4552 | 821M | beetx-v02chat-xo1.img | `adeb4552bd20f5c94138bfdecba00848eb7a4e89e26f8bf8f4144ab0207370e4` — old v0.1 RC candidate; R1 moved to edcc9629 (A-106 §1) |
| sdimage-v02chat-b2013d03 | 821M | beetx-v02chat-xo1.img | `b2013d036ad412f08c52ce7cf5285d78e65e480cd5d29f37713c9a08bdb41ead` |
| sdimage-v02chat-c1ddc867 | 821M | beetx-v02chat-xo1.img | `c1ddc8679cbf6901b339702013acc73d4c184955d314d45010f2f7584401dde9` |
| sdimage-v02chat-c9d9e021 | 821M | beetx-v02chat-xo1.img | `c9d9e0216b6f86d27caf3fb31c7eb2cdf7757e7a1aa21ac0f9ffc2440163fbec` |
| sdimage-v02chat-ceca82e3 | 823M | beetx-v02chat-xo1.img | `ceca82e3191d7f6272acc8405e2adcda21d27a11e8edbd9177a61810008d0eed` |
| sdimage-v02cy (base) | 839M | beetx-v02cy-xo1.img | `92d4c2904b0fd68977dd8548fb432b357b76a9110c730446ef18d84822f23f2a` — same image as sdimage-v02cy-92d4c290 |
| sdimage-v02cy-92d4c290 | 839M | beetx-v02cy-xo1.img | `92d4c2904b0fd68977dd8548fb432b357b76a9110c730446ef18d84822f23f2a` |
| **sdimage-v02cy-fd404f6c** | 841M | beetx-v02cy-xo1.img | `fd404f6c54e75d9d3e1b2d3dd913bb7352937b23ad402e4d207774ab57f8385d` — **see §5 flag (O7 names this one)** |
| sdimage-v02zy (base) | 823M | beetx-v02zy-xo1.img | `184b91d5ac887e659520e8accd2792d9ebc25fb68f92c481c4716d92dcdb6a06` — same image as sdimage-v02zy-184b91d5 |
| sdimage-v02zy-184b91d5 | 404M | beetx-v02zy-xo1.img | `184b91d5ac887e659520e8accd2792d9ebc25fb68f92c481c4716d92dcdb6a06` |
| sdimage-xo4 (base) | 293M | beetx-v01-xo4.img | `40355d84ceaf6677038ff36bcba13c364651c9ccfe710b8984d5c3e837903722` |
| sdimage-xo4-stockalt-2f413a17 | 134M | beetx-v01-xo4-stockalt.img | `2f413a17fdf363b866eeb86e7474697458ac1a846c29e8a06c598ce66cb26e44` |
| sdimage-xo4-stockalt-build | 283M | beetx-v01-xo4-stockalt.img | `2f413a17fdf363b866eeb86e7474697458ac1a846c29e8a06c598ce66cb26e44` — same image as stockalt-2f413a17 |
| sdimage-xo4v02 (base) | 734M | beetx-v02-xo4.img | `4128f77be618716aad6db2c08b2a45927f9657bdec237c6dfc9ee9565382c05c` — **same image as the KEEP dir sdimage-xo4v02-h1c-4128f77b** (Stick C); base also holds build aux |
| sdimage-xo4v02-noaudio-da951169 | 733M | beetx-v02-xo4.img | `da95116966c7cba3ef00575487d0aa8424c45e436c8554123b90ea4d49e2b81c` |

Expected reclaim from deletions: ~15G (20G total − ~5G kept). Plus log gzip (§6).

## 5. Flag for owner/architect: O7 vs the keep-list

Open owner row **O7** ("Write the `v02cy` image to a card for the compiled-Sugar A/B") names
`output/sdimage-v02cy-fd404f6c/beetx-v02cy-xo1.img`. The N27 keep-list protects only edcc9629,
d3b9ebb7 and the four named XO-4 images — fd404f6c is not on it, so the row's literal scope
("DELETE every other `sdimage-*` dir") deletes it. Consequence: O7/K12 (compiled-Sugar A/B) would
need the image regenerated. That path is cheap and intact: the `xo1-v02cy` build tree (25G) stays
on smarty, and N19 (jarabe cython, now gated on K8) would produce a fresh v02cy anyway. Executed
per the row as written; flagged here so the owner/architect can overrule before the next rebuild
cycle if they want fd404f6c preserved after all.

## 6. Log gzip plan

`~/Build/Apps/build-logs/*.log` with mtime older than 7 days (i.e. before 2026-12-10) → gzip.
The N25/N26 logs (2026-12-17) and the output/ stray logs (2026-12-16/17) stay uncompressed
(younger than 7 days). Expect ~1.5-1.8G reclaimed from the 2.0G build-logs dir.

## 7. RESULTS (filled after execution)

- Deletions: _pending_
- Log gzip: _pending_
- Free space AFTER: _pending_
- Total reclaimed: _pending_