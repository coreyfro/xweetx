# N66 — smarty space survey: a delete list that is safe to paste (A-266)

Row: workshop/TASKS.md N66 (P1, BUILD, 45 min, A-266 — replaces withdrawn N64 list).
Run: CRON-0100 continuation, 2026-12-25 ~02:45–03:15 PST. **READ-ONLY survey — nothing deleted, no commands written to OWNER-TODO.**
For the architect's review first (A-266 §3). Rules applied: A-266 always-KEEP set; KEEP anything a todo/doing/blocked row or a docs/ document names (grep hits shown); unsure means KEEP; never a parent directory, never a wildcard. Keeper overrides per A-264 §4 / A-258 §5 (~/d74*, ~/vxo*, ~/n50-vm2*, ~/n58-vm-a/b — N49 restarts from these).

**Surveyed total: 322.9G. DELETE candidates (architect reviews; owner pastes nothing until then): 75.9G.**

## Corrections (A-267, 2026-12-25 ~10:55 UTC)

The architect's review arrived: **first batch approved** — `~/d72 ~/d71-vm ~/n33 ~/n42 ~/n35 ~/n41` + the eight
n51/n53/n54 staging and testextract directories (≈48 GB). **Two KEEP overrides of the table below:**
`qemu-d35-src` (tools/d36, d38, d49 boot its kernel) and `~/d62` (its `kernels/var-618*` feed the VM harnesses)
— their DELETE rows are superseded. Liveness proof ran at CRON-0300 before the batch goes to the owner:
**nothing live uses any batch dir** (no open files, no cwd, no symlinks in, no qemu, no crontab/dotfile hits;
every script reference is a closed row's own, a comment, or test-data false positives) — report
`workshop/reports/n66-batch1-liveness-2026-12-25.md`. Delete nothing yet; the architect gives the go-ahead.

Top DELETE candidates by size: d72 13G (kernel build tests, D72 done), d62 6.9G (gatetest/inject, D62 done), d71-vm 5.1G (D71 done), n33 4.3G, n42 4.0G, n38 3.9G, n35 3.7G, n41 3.0G (all done rows), ~10x 1.9G n51/n53/n54/n56/n57 staging+testextract dirs (release-image test scratch, all done rows), qemu-d35-src 1.9G + qemu-n43-src 1.7G (done rows). The five 25G flavour build trees (xo4-v02, xo1-v03a, xo1-v02zy, xo1-v02cy, xo1-v02chate16) are all KEEP — four are named by open rows (N60/N65 v02zy; O7/K12/N19 v02cy) or docs/ (v03a, chate16), xo4-v02 falls to unsure-KEEP. xo1-v02chat (27G) and xo1-v02share are on the A-266 always-KEEP list.

smarty disk at survey time: /home 953 G, 46 G free (96 %). Nothing is blocked (A-266 §2).

## buildroot/output children (55)

| child | size | date | what it is | row | row status | refs (open rows / docs) | KEEP/DELETE | why |
|-------|------|------|------------|-----|------------|--------------------------|-------------|-----|
| `xo1-v02chat` | 27G | 12-24 | v0.2 chat flavour build tree | — | — | board: N66(todo); docs: BUILDING.md, COLLABORATION.md | **KEEP** | A-266 always-KEEP list |
| `xo4-v02` | 25G | 12-21 | XO-4 v0.2 build tree | — | — | — | **KEEP** | unsure what made it -> KEEP (A-266: unsure means KEEP) |
| `xo1-v03a` | 25G | 12-21 | v0.3 alpha build tree | — | — | docs: COLLABORATION.md | **KEEP** | named by an open row or a docs/ document |
| `xo1-v02zy` | 25G | 12-22 | v0.2 zy flavour build tree | — | — | — | **KEEP** | flavour named by open row(s): N60(todo,v02zy), N65(todo,v02zy) |
| `xo1-v02cy` | 25G | 12-21 | v0.2 cy (cythonize) build tree | — | — | — | **KEEP** | flavour named by open row(s): O7(todo,v02cy), K12(todo,v02cy), N19(todo,v02cy) |
| `xo1-v02chate16` | 25G | 12-16 | v0.2 chat e16 build tree | — | — | docs: COLLABORATION.md | **KEEP** | named by an open row or a docs/ document |
| `alt-kernels` | 2.6G | 12-22 | alternative kernel builds | — | — | board: N66(todo) | **KEEP** | A-266 always-KEEP list |
| `release-v0.1-upload` | 2.1G | 12-24 | frozen v0.1 release set | — | — | — | **KEEP** | A-266 always-KEEP list |
| `release-v0.1-publish` | 2.1G | 12-24 | frozen v0.1 release set | — | — | — | **KEEP** | A-266 always-KEEP list |
| `sdimage-xo4-legacy-a7b37ad5` | 2.0G | 12-15 | built SD image | — | — | — | **KEEP** | A-266 always-KEEP list |
| `release-v0.1-n57` | 2.0G | 12-24 | frozen v0.1 release set | N57 | done | — | **KEEP** | A-266 always-KEEP list |
| `release-v0.1-n56` | 2.0G | 12-24 | frozen v0.1 release set | N56 | done | — | **KEEP** | A-266 always-KEEP list |
| `release-v0.1-n54` | 2.0G | 12-23 | frozen v0.1 release set | N54 | done | — | **KEEP** | A-266 always-KEEP list |
| `release-v0.1-n53` | 2.0G | 12-23 | frozen v0.1 release set | N53 | done | — | **KEEP** | A-266 always-KEEP list |
| `release-v0.1` | 2.0G | 12-23 | frozen v0.1 release set | — | — | board: N66(todo) | **KEEP** | A-266 always-KEEP list |
| `qemu-d35-src` | 1.9G | 12-17 | QEMU source tree (D35) | D35 | done | — | **DELETE** | row D35 is done; no open-row or docs/ reference found |
| `qemu-n43-src` | 1.7G | 12-21 | QEMU source tree (N43) | N43 | done | — | **DELETE** | row N43 is done; no open-row or docs/ reference found |
| `sdimage-v02cy-4757a8f3` | 865M | 12-21 | built SD image | — | — | board: O7(todo) | **KEEP** | named by an open row or a docs/ document |
| `sdimage-v02chat-f397c54e-pre-mcast-ea2b8b57` | 860M | 12-22 | built SD image | — | — | — | **KEEP** | flavour named by open row(s): O7(todo,v02chat), K12(todo,v02chat), O18(todo,v02chat) |
| `sdimage-v02chat-eeae5550` | 860M | 12-23 | built SD image | — | — | — | **KEEP** | flavour named by open row(s): O7(todo,v02chat), K12(todo,v02chat), O18(todo,v02chat) |
| `sdimage-v02chat-cc877618` | 860M | 12-22 | built SD image | — | — | — | **KEEP** | flavour named by open row(s): O7(todo,v02chat), K12(todo,v02chat), O18(todo,v02chat) |
| `sdimage-v02chat-c53efd97` | 860M | 12-23 | built SD image | — | — | — | **KEEP** | flavour named by open row(s): O7(todo,v02chat), K12(todo,v02chat), O18(todo,v02chat) |
| `sdimage-v02chat-c3031f8f` | 860M | 12-24 | built SD image | — | — | board: N66(todo) | **KEEP** | A-266 always-KEEP list |
| `sdimage-v02chat-651d816f` | 860M | 12-23 | built SD image | — | — | — | **KEEP** | flavour named by open row(s): O7(todo,v02chat), K12(todo,v02chat), O18(todo,v02chat) |
| `sdimage-v02chat-60f43006` | 860M | 12-23 | built SD image | — | — | — | **KEEP** | flavour named by open row(s): O7(todo,v02chat), K12(todo,v02chat), O18(todo,v02chat) |
| `sdimage-v02chat-34a8f259` | 860M | 12-22 | built SD image | — | — | — | **KEEP** | flavour named by open row(s): O7(todo,v02chat), K12(todo,v02chat), O18(todo,v02chat) |
| `sdimage-v02chat-33dc1336-REHEARSAL-GROW` | 858M | 12-21 | built SD image | — | — | — | **KEEP** | flavour named by open row(s): O7(todo,v02chat), K12(todo,v02chat), O18(todo,v02chat) |
| `sdimage-v02zy-6dbfc87f` | 850M | 12-22 | built SD image | — | — | — | **KEEP** | flavour named by open row(s): N60(todo,v02zy), N65(todo,v02zy) |
| `sdimage-v02chat-9a1e6cd2` | 850M | 12-22 | built SD image | — | — | — | **KEEP** | flavour named by open row(s): O7(todo,v02chat), K12(todo,v02chat), O18(todo,v02chat) |
| `sdimage-v02chat-bb0690a9-OPT` | 849M | 12-21 | built SD image | — | — | — | **KEEP** | flavour named by open row(s): O7(todo,v02chat), K12(todo,v02chat), O18(todo,v02chat) |
| `sdimage-v02chat-add0d569-REHEARSAL` | 849M | 12-21 | built SD image | — | — | — | **KEEP** | flavour named by open row(s): O7(todo,v02chat), K12(todo,v02chat), O18(todo,v02chat) |
| `sdimage-v02chat-7a9748ff-REHEARSAL` | 849M | 12-21 | built SD image | — | — | — | **KEEP** | flavour named by open row(s): O7(todo,v02chat), K12(todo,v02chat), O18(todo,v02chat) |
| `sdimage-v02chat-659b96a3-REHEARSAL` | 849M | 12-21 | built SD image | — | — | board: O19(todo) | **KEEP** | named by an open row or a docs/ document |
| `sdimage-v02chat-199f048b` | 848M | 12-19 | built SD image | — | — | — | **KEEP** | flavour named by open row(s): O7(todo,v02chat), K12(todo,v02chat), O18(todo,v02chat) |
| `sdimage-k18-ed871354` | 848M | 12-19 | built SD image | — | — | board: O18(todo) | **KEEP** | named by an open row or a docs/ document |
| `sdimage-v02cy-fd404f6c` | 841M | 12-16 | built SD image | — | — | — | **KEEP** | flavour named by open row(s): O7(todo,v02cy), K12(todo,v02cy), N19(todo,v02cy) |
| `sdimage-v02cy-9962eecd` | 839M | 12-19 | built SD image | — | — | board: O7(todo) | **KEEP** | named by an open row or a docs/ document |
| `sdimage-v02zy-df34c341` | 823M | 12-19 | built SD image | — | — | — | **KEEP** | flavour named by open row(s): N60(todo,v02zy), N65(todo,v02zy) |
| `sdimage-v02chat-3866c50c` | 823M | 12-19 | built SD image | — | — | — | **KEEP** | flavour named by open row(s): O7(todo,v02chat), K12(todo,v02chat), O18(todo,v02chat) |
| `sdimage-xo4v02-h1c-4128f77b` | 734M | 12-16 | built SD image | — | — | — | **KEEP** | A-266 always-KEEP list |
| `sdimage-xo4v02-b049e7f2` | 734M | 12-21 | built SD image | — | — | board: O3(todo) | **KEEP** | A-266 always-KEEP list |
| `sdimage-xo4v02` | 734M | 12-21 | built SD image | — | — | board: O3(todo), N12(blocked), O10(todo) | **KEEP** | A-266 always-KEEP list |
| `sdimage-xo4v02-fe19ad9d` | 733M | 12-14 | built SD image | — | — | board: O3(todo) | **KEEP** | A-266 always-KEEP list |
| `sdimage-xo4v02-06491f01` | 727M | 12-14 | built SD image | — | — | board: O3(todo) | **KEEP** | A-266 always-KEEP list |
| `sdimage-v02zy-d3b9ebb7` | 404M | 12-17 | built SD image | — | — | — | **KEEP** | flavour named by open row(s): N60(todo,v02zy), N65(todo,v02zy) |
| `sdimage-v02chat-edcc9629` | 404M | 12-17 | built SD image | — | — | — | **KEEP** | flavour named by open row(s): O7(todo,v02chat), K12(todo,v02chat), O18(todo,v02chat) |
| `qemu-xo1-kernel-n43opt` | 277M | 12-21 | QEMU xo1 kernel (N43 opt) | N43 | done | — | **DELETE** | row N43 is done; no open-row or docs/ reference found |
| `xo1-v02` | 40M | 12-14 | old v0.2 build tree (stub) | — | — | board: N66(todo); docs: BUILDING.md, COLLABORATION.md | **KEEP** | named by an open row or a docs/ document |
| `b6b-v02chat-fresh.log.gz` | 2.4M | 12-14 | gzipped build log | — | — | — | **KEEP** | flavour named by open row(s): O7(todo,v02chat), K12(todo,v02chat), O18(todo,v02chat) |
| `v02chat-build.log.gz` | 2.3M | 12-13 | gzipped build log | — | — | — | **KEEP** | flavour named by open row(s): O7(todo,v02chat), K12(todo,v02chat), O18(todo,v02chat) |
| `qemu-xo1-kernel-n43opt.stale-1797912241` | 1.1M | 12-21 | stale QEMU xo1 kernel | N43 | done | — | **DELETE** | row N43 is done; no open-row or docs/ reference found |
| `qemu-d35-kernel` | 108K | 12-17 | QEMU d35 kernel | D35 | done | — | **DELETE** | row D35 is done; no open-row or docs/ reference found |
| `v02chat-attempt2-resume.log.gz` | 96K | 12-13 | gzipped build log | — | — | — | **KEEP** | flavour named by open row(s): O7(todo,v02chat), K12(todo,v02chat), O18(todo,v02chat) |
| `v02chat-attempt2b.log.gz` | 44K | 12-13 | gzipped build log | — | — | — | **KEEP** | flavour named by open row(s): O7(todo,v02chat), K12(todo,v02chat), O18(todo,v02chat) |
| `v02chat-attempt2.log.gz` | 32K | 12-13 | gzipped build log | — | — | — | **KEEP** | flavour named by open row(s): O7(todo,v02chat), K12(todo,v02chat), O18(todo,v02chat) |

## artifacts children (10)

| child | size | date | what it is | row | row status | refs (open rows / docs) | KEEP/DELETE | why |
|-------|------|------|------------|-----|------------|--------------------------|-------------|-----|
| `xo4-stock-13.2.11` | 10G | 12-15 | XO-4 stock kernel artifact 13.2.11 | — | — | — | **KEEP** | unsure what made it -> KEEP (A-266: unsure means KEEP) |
| `attempt22` | 227M | 12-10 | build attempt artifact | — | — | — | **KEEP** | unsure what made it -> KEEP (A-266: unsure means KEEP) |
| `attempt21` | 227M | 12-09 | build attempt artifact | — | — | — | **KEEP** | unsure what made it -> KEEP (A-266: unsure means KEEP) |
| `attempt18` | 185M | 12-09 | build attempt artifact | — | — | — | **KEEP** | unsure what made it -> KEEP (A-266: unsure means KEEP) |
| `attempt20` | 184M | 12-09 | build attempt artifact | — | — | — | **KEEP** | unsure what made it -> KEEP (A-266: unsure means KEEP) |
| `attempt19` | 184M | 12-09 | build attempt artifact | — | — | — | **KEEP** | unsure what made it -> KEEP (A-266: unsure means KEEP) |
| `attempt17` | 176M | 12-08 | build attempt artifact | — | — | — | **KEEP** | unsure what made it -> KEEP (A-266: unsure means KEEP) |
| `attempt16` | 176M | 12-08 | build attempt artifact | — | — | — | **KEEP** | unsure what made it -> KEEP (A-266: unsure means KEEP) |
| `attempt15` | 176M | 12-08 | build attempt artifact | — | — | — | **KEEP** | unsure what made it -> KEEP (A-266: unsure means KEEP) |
| `attempt14` | 172M | 12-08 | build attempt artifact | — | — | — | **KEEP** | unsure what made it -> KEEP (A-266: unsure means KEEP) |

## Personal children (4)

| child | size | date | what it is | row | row status | refs (open rows / docs) | KEEP/DELETE | why |
|-------|------|------|------------|-----|------------|--------------------------|-------------|-----|
| `buildroot` | 17G | 12-08 | Personal buildroot checkout (N63 prototype area) | — | — | board: N66(todo); docs: BUILDING.md, COLLABORATION.md, SPEC.md | **KEEP** | named by an open row or a docs/ document |
| `xweetx` | 1.8G | 12-24 | this project's checkout (ACTIVE) | — | — | board: N65(todo); docs: BENCH-REALWORLD.md, BUILDING.md, COLLABORATION.md | **KEEP** | active project checkout |
| `usb-backup` | 144M | 12-08 | USB backup of card content | — | — | — | **KEEP** | unsure what made it -> KEEP (A-266: unsure means KEEP) |
| `build-logs` | 59M | 12-08 | (see name) | — | — | — | **KEEP** | unsure what made it -> KEEP (A-266: unsure means KEEP) |

## home scratch dirs (126)

| child | size | date | what it is | row | row status | refs (open rows / docs) | KEEP/DELETE | why |
|-------|------|------|------------|-----|------------|--------------------------|-------------|-----|
| `d72` | 13G | 12-21 | kernel build tests (build-61869/7310/74 trees) | D72 | done | — | **DELETE** | row D72 is done; no open-row or docs/ reference found |
| `d62` | 6.9G | 12-19 | diagnostics: gatetest/inject | D62 | done | — | **DELETE** | row D62 is done; no open-row or docs/ reference found |
| `d71-vm` | 5.1G | 12-21 | VM + card-image sfdisk work dir | D71 | done | — | **DELETE** | row D71 is done; no open-row or docs/ reference found |
| `n33` | 4.3G | 12-22 | build-74 test (logs, home-seeded.img, kernels) | N33 | done | — | **DELETE** | row N33 is done; no open-row or docs/ reference found |
| `n42` | 4.0G | 12-21 | home-seeded-n42.img + linux-7.3.10 + artifacts | N42 | done | — | **DELETE** | row N42 is done; no open-row or docs/ reference found |
| `n38` | 3.9G | 12-21 | build-var scripts + differ-paths | N38 | done | — | **DELETE** | row N38 is done; no open-row or docs/ reference found |
| `n35` | 3.7G | 12-21 | build logs/scripts (N35) | N35 | done | — | **DELETE** | row N35 is done; no open-row or docs/ reference found |
| `n41` | 3.0G | 12-21 | bloat measurements + kernels (N41) | N41 | done | — | **DELETE** | row N41 is done; no open-row or docs/ reference found |
| `n47` | 2.7G | 12-22 | kernels + linux-6.18.70 + o-base (N47) | N47 | done | docs: COLLABORATION.md | **KEEP** | named by an open row or a docs/ document |
| `n51-staging-20261222` | 1.9G | 12-22 | release-image staging (xweetx-v0.1-source) | N51 | done | — | **DELETE** | row N51 is done; no open-row or docs/ reference found |
| `n51-staging-20261222b` | 1.9G | 12-22 | release-image staging (xweetx-v0.1-source) | N51 | done | — | **DELETE** | row N51 is done; no open-row or docs/ reference found |
| `n51-testextract-20261222` | 1.9G | 12-22 | release-image test extraction (xweetx-v0.1-source) | N51 | done | — | **DELETE** | row N51 is done; no open-row or docs/ reference found |
| `n51-testextract-20261222b` | 1.9G | 12-22 | release-image test extraction (xweetx-v0.1-source) | N51 | done | — | **DELETE** | row N51 is done; no open-row or docs/ reference found |
| `n53-staging-20261223` | 1.9G | 12-23 | release-image staging (xweetx-v0.1-source) | N53 | done | — | **DELETE** | row N53 is done; no open-row or docs/ reference found |
| `n53-testextract-20261223` | 1.9G | 12-23 | release-image test extraction (xweetx-v0.1-source) | N53 | done | — | **DELETE** | row N53 is done; no open-row or docs/ reference found |
| `n54-staging-20261223` | 1.9G | 12-23 | release-image staging (xweetx-v0.1-source) | N54 | done | — | **DELETE** | row N54 is done; no open-row or docs/ reference found |
| `n54-testextract-20261223` | 1.9G | 12-23 | release-image test extraction (xweetx-v0.1-source) | N54 | done | — | **DELETE** | row N54 is done; no open-row or docs/ reference found |
| `n56-staging-20261223` | 1.9G | 12-23 | release-image staging (xweetx-v0.1-source) | N56 | done | docs: HANDTEST-v0.1.md | **KEEP** | named by an open row or a docs/ document |
| `n56-testextract-20261223` | 1.9G | 12-23 | release-image test extraction (xweetx-v0.1-source) | N56 | done | docs: HANDTEST-v0.1.md | **KEEP** | named by an open row or a docs/ document |
| `n57-staging-20261224` | 1.9G | 12-24 | release-image staging (xweetx-v0.1-source) | N57 | done | docs: AI-TEAM.md, HANDTEST-v0.1.md, HOW-WE-TESTED.md | **KEEP** | named by an open row or a docs/ document |
| `n57-testextract-20261224` | 1.9G | 12-24 | release-image test extraction (xweetx-v0.1-source) | N57 | done | docs: AI-TEAM.md, HANDTEST-v0.1.md, HOW-WE-TESTED.md | **KEEP** | named by an open row or a docs/ document |
| `d69-scratch` | 1.7G | 12-20 | squashfs lz4/lz4hc experiments | D69 | done | docs: COMPRESSED-ROOT.md | **KEEP** | named by an open row or a docs/ document |
| `n30-proof` | 1.4G | 12-19 | killrun proof (N30) | N30 | done | — | **DELETE** | row N30 is done; no open-row or docs/ reference found |
| `d78-kernel` | 1.1G | 12-21 | kernel hunt (D78) | D78 | done | — | **DELETE** | row D78 is done; no open-row or docs/ reference found |
| `n37-rootfs-diff` | 1.1G | 12-22 | differ logs (N37) | N37 | done | — | **DELETE** | row N37 is done; no open-row or docs/ reference found |
| `vxo-d40` | 853M | 12-18 | VM work dir (vxo lineage) | D40 | done | — | **KEEP** | kept per A-264 §4 / A-258 §5 (N49 restarts from these) |
| `n50-vm2` | 786M | 12-25 | (see name) | N50 | done | docs: HANDTEST-v0.1.md | **KEEP** | kept per A-264 §4 / A-258 §5 (N49 restarts from these) |
| `n37-vm-grow` | 781M | 12-22 | VM grow test (N37) | N37 | done | — | **DELETE** | row N37 is done; no open-row or docs/ reference found |
| `n39-vm-grow` | 774M | 12-21 | VM work dir | N39 | done | — | **DELETE** | row N39 is done; no open-row or docs/ reference found |
| `n32-diff` | 692M | 12-19 | (see name) | N32 | done | — | **DELETE** | row N32 is done; no open-row or docs/ reference found |
| `n46-vm-a` | 606M | 12-24 | VM work dir | N46 | done | docs: COLLABORATION.md, HOW-WE-TESTED.md | **KEEP** | named by an open row or a docs/ document |
| `n46-vm-b` | 556M | 12-24 | VM work dir | N46 | done | docs: COLLABORATION.md, HOW-WE-TESTED.md | **KEEP** | named by an open row or a docs/ document |
| `vxo-d49` | 502M | 12-19 | VM work dir (vxo lineage) | D49 | done | — | **KEEP** | kept per A-264 §4 / A-258 §5 (N49 restarts from these) |
| `d49` | 488M | 12-19 | (see name) | D49 | done | docs: HOW-WE-TESTED.md | **KEEP** | named by an open row or a docs/ document |
| `n58-vm-b` | 488M | 12-24 | VM work dir | N58 | done | board: N66(todo) | **KEEP** | A-266 always-KEEP list |
| `n50-vm2-pre-cron1440` | 486M | 12-22 | (see name) | N50 | done | docs: HANDTEST-v0.1.md | **KEEP** | kept per A-264 §4 / A-258 §5 (N49 restarts from these) |
| `n58-vm-a` | 474M | 12-24 | VM work dir | N58 | done | board: N66(todo) | **KEEP** | A-266 always-KEEP list |
| `d74-vm` | 460M | 12-25 | VM work dir | D74 | done | — | **KEEP** | kept per A-264 §4 / A-258 §5 (N49 restarts from these) |
| `n44-vm-cy` | 458M | 12-21 | VM work dir | N44 | done | — | **DELETE** | row N44 is done; no open-row or docs/ reference found |
| `n45-vm` | 451M | 12-22 | VM work dir | N45 | done | — | **DELETE** | row N45 is done; no open-row or docs/ reference found |
| `n33-vm` | 450M | 12-21 | VM work dir | N33 | done | — | **DELETE** | row N33 is done; no open-row or docs/ reference found |
| `n38-vm-618` | 450M | 12-21 | VM work dir | N38 | done | — | **DELETE** | row N38 is done; no open-row or docs/ reference found |
| `n38-vm-618c` | 450M | 12-21 | VM work dir | N38 | done | — | **DELETE** | row N38 is done; no open-row or docs/ reference found |
| `n38-vm-74c` | 447M | 12-21 | VM work dir | N38 | done | — | **DELETE** | row N38 is done; no open-row or docs/ reference found |
| `n44-vm-ch` | 447M | 12-21 | VM work dir | N44 | done | — | **DELETE** | row N44 is done; no open-row or docs/ reference found |
| `n47b-vm-a` | 445M | 12-24 | VM work dir | N47 | done | — | **DELETE** | row N47 is done; no open-row or docs/ reference found |
| `n47b-vm-b` | 445M | 12-24 | VM work dir | N47 | done | — | **DELETE** | row N47 is done; no open-row or docs/ reference found |
| `n47-vm-a` | 445M | 12-24 | VM work dir | N47 | done | docs: COLLABORATION.md | **KEEP** | named by an open row or a docs/ document |
| `n47-vm-b` | 445M | 12-24 | VM work dir | N47 | done | docs: COLLABORATION.md | **KEEP** | named by an open row or a docs/ document |
| `n36-vm` | 442M | 12-21 | VM work dir | N36 | done | — | **DELETE** | row N36 is done; no open-row or docs/ reference found |
| `d49-results` | 436M | 12-19 | results/evidence dir | D49 | done | docs: HOW-WE-TESTED.md | **KEEP** | named by an open row or a docs/ document |
| `n50-vm` | 436M | 12-22 | VM work dir | N50 | done | docs: HANDTEST-v0.1.md | **KEEP** | named by an open row or a docs/ document |
| `d59-vm` | 389M | 12-21 | VM work dir | D59 | done | docs: HOW-WE-TESTED.md | **KEEP** | named by an open row or a docs/ document |
| `d67-cy` | 386M | 12-19 | (see name) | D67 | done | — | **DELETE** | row D67 is done; no open-row or docs/ reference found |
| `vxo` | 383M | 12-22 | VM work dir (vxo lineage) | — | — | docs: BUILDING.md, HOW-WE-TESTED.md | **KEEP** | kept per A-264 §4 / A-258 §5 (N49 restarts from these) |
| `d58-vm` | 382M | 12-19 | VM work dir | D58 | done | — | **DELETE** | row D58 is done; no open-row or docs/ reference found |
| `d65-k18` | 382M | 12-19 | (see name) | D65 | done | docs: HOW-WE-TESTED.md | **KEEP** | named by an open row or a docs/ document |
| `n43-vmb` | 381M | 12-21 | (see name) | N43 | done | — | **DELETE** | row N43 is done; no open-row or docs/ reference found |
| `vxo-d57` | 381M | 12-19 | VM work dir (vxo lineage) | D57 | done | — | **KEEP** | kept per A-264 §4 / A-258 §5 (N49 restarts from these) |
| `d67-base` | 380M | 12-19 | (see name) | D67 | done | — | **DELETE** | row D67 is done; no open-row or docs/ reference found |
| `n43-vm` | 379M | 12-21 | VM work dir | N43 | done | — | **DELETE** | row N43 is done; no open-row or docs/ reference found |
| `d65-k8` | 378M | 12-19 | (see name) | D65 | done | docs: HOW-WE-TESTED.md | **KEEP** | named by an open row or a docs/ document |
| `vxo-d56` | 378M | 12-18 | VM work dir (vxo lineage) | D56 | done | — | **KEEP** | kept per A-264 §4 / A-258 §5 (N49 restarts from these) |
| `vxo.pre-shim-fix` | 378M | 12-16 | VM work dir (vxo lineage) | — | — | — | **KEEP** | unsure what made it -> KEEP (A-266: unsure means KEEP) |
| `vxo.pre-vxo-session` | 378M | 12-16 | VM work dir (vxo lineage) | — | — | — | **KEEP** | unsure what made it -> KEEP (A-266: unsure means KEEP) |
| `d74` | 291M | 12-20 | (see name) | D74 | done | — | **KEEP** | kept per A-264 §4 / A-258 §5 (N49 restarts from these) |
| `d56-results` | 255M | 12-19 | results/evidence dir | D56 | done | docs: HOW-WE-TESTED.md | **KEEP** | named by an open row or a docs/ document |
| `d47-results` | 204M | 12-18 | results/evidence dir | D47 | done | — | **DELETE** | row D47 is done; no open-row or docs/ reference found |
| `d48-results` | 171M | 12-18 | results/evidence dir | D48 | done | — | **DELETE** | row D48 is done; no open-row or docs/ reference found |
| `d45` | 121M | 12-18 | (see name) | D45 | done | — | **DELETE** | row D45 is done; no open-row or docs/ reference found |
| `d46-results` | 105M | 12-18 | results/evidence dir | D46 | done | — | **DELETE** | row D46 is done; no open-row or docs/ reference found |
| `d57-results` | 90M | 12-19 | results/evidence dir | D57 | done | — | **DELETE** | row D57 is done; no open-row or docs/ reference found |
| `d71-work` | 78M | 12-20 | (see name) | D71 | done | — | **DELETE** | row D71 is done; no open-row or docs/ reference found |
| `d50-results` | 66M | 12-18 | results/evidence dir | D50 | done | — | **DELETE** | row D50 is done; no open-row or docs/ reference found |
| `d51` | 65M | 12-18 | (see name) | D51 | done | — | **DELETE** | row D51 is done; no open-row or docs/ reference found |
| `n50-src` | 11M | 12-22 | (see name) | N50 | done | docs: HANDTEST-v0.1.md | **KEEP** | named by an open row or a docs/ document |
| `n44-results` | 5.9M | 12-21 | results/evidence dir | N44 | done | — | **DELETE** | row N44 is done; no open-row or docs/ reference found |
| `vxo-d47` | 2.1M | 12-18 | VM work dir (vxo lineage) | D47 | done | — | **KEEP** | kept per A-264 §4 / A-258 §5 (N49 restarts from these) |
| `vxo-d47k` | 2.1M | 12-18 | VM work dir (vxo lineage) | D47 | done | — | **KEEP** | kept per A-264 §4 / A-258 §5 (N49 restarts from these) |
| `d47` | 2.0M | 12-18 | (see name) | D47 | done | — | **DELETE** | row D47 is done; no open-row or docs/ reference found |
| `d43-results` | 1.9M | 12-18 | results/evidence dir | D43 | done | — | **DELETE** | row D43 is done; no open-row or docs/ reference found |
| `d50` | 1004K | 12-18 | (see name) | D50 | done | — | **DELETE** | row D50 is done; no open-row or docs/ reference found |
| `d36-results` | 880K | 12-17 | results/evidence dir | D36 | done | — | **DELETE** | row D36 is done; no open-row or docs/ reference found |
| `d59-results` | 828K | 12-21 | results/evidence dir | D59 | done | docs: HOW-WE-TESTED.md | **KEEP** | named by an open row or a docs/ document |
| `n6cfg.iW39` | 796K | 12-16 | (see name) | — | — | — | **KEEP** | unsure what made it -> KEEP (A-266: unsure means KEEP) |
| `d45-results` | 772K | 12-18 | results/evidence dir | D45 | done | — | **DELETE** | row D45 is done; no open-row or docs/ reference found |
| `d65-results` | 760K | 12-19 | results/evidence dir | D65 | done | docs: HOW-WE-TESTED.md | **KEEP** | named by an open row or a docs/ document |
| `d58-results` | 664K | 12-19 | results/evidence dir | D58 | done | — | **DELETE** | row D58 is done; no open-row or docs/ reference found |
| `n46-lead1-stage` | 636K | 12-22 | (see name) | N46 | done | docs: COLLABORATION.md, HOW-WE-TESTED.md | **KEEP** | named by an open row or a docs/ document |
| `d41-results` | 608K | 12-18 | results/evidence dir | D41 | done | — | **DELETE** | row D41 is done; no open-row or docs/ reference found |
| `d35-results` | 448K | 12-17 | results/evidence dir | D35 | done | docs: HOW-WE-TESTED.md | **KEEP** | named by an open row or a docs/ document |
| `d40-results` | 352K | 12-18 | results/evidence dir | D40 | done | — | **DELETE** | row D40 is done; no open-row or docs/ reference found |
| `d42-results` | 336K | 12-18 | results/evidence dir | D42 | done | — | **DELETE** | row D42 is done; no open-row or docs/ reference found |
| `d36` | 260K | 12-17 | (see name) | D36 | done | docs: SDCARD-BY-HAND.md | **KEEP** | named by an open row or a docs/ document |
| `d67-results` | 240K | 12-19 | results/evidence dir | D67 | done | — | **DELETE** | row D67 is done; no open-row or docs/ reference found |
| `d38-results` | 236K | 12-18 | results/evidence dir | D38 | done | — | **DELETE** | row D38 is done; no open-row or docs/ reference found |
| `d56` | 216K | 12-19 | (see name) | D56 | done | docs: HOW-WE-TESTED.md | **KEEP** | named by an open row or a docs/ document |
| `d39-results` | 136K | 12-18 | results/evidence dir | D39 | done | — | **DELETE** | row D39 is done; no open-row or docs/ reference found |
| `d58` | 136K | 12-19 | (see name) | D58 | done | — | **DELETE** | row D58 is done; no open-row or docs/ reference found |
| `d64-vm` | 136K | 12-19 | VM work dir | D64 | done | — | **DELETE** | row D64 is done; no open-row or docs/ reference found |
| `n43-proof` | 128K | 12-21 | (see name) | N43 | done | — | **DELETE** | row N43 is done; no open-row or docs/ reference found |
| `d35-cfgs` | 116K | 12-17 | (see name) | D35 | done | docs: HOW-WE-TESTED.md | **KEEP** | named by an open row or a docs/ document |
| `n31-proof` | 112K | 12-19 | (see name) | N31 | done | — | **DELETE** | row N31 is done; no open-row or docs/ reference found |
| `d57` | 96K | 12-19 | (see name) | D57 | done | — | **DELETE** | row D57 is done; no open-row or docs/ reference found |
| `d41` | 84K | 12-18 | (see name) | D41 | done | — | **DELETE** | row D41 is done; no open-row or docs/ reference found |
| `d44-evidence` | 80K | 12-18 | results/evidence dir | D44 | done | — | **DELETE** | row D44 is done; no open-row or docs/ reference found |
| `d43` | 56K | 12-18 | (see name) | D43 | done | — | **DELETE** | row D43 is done; no open-row or docs/ reference found |
| `d59` | 56K | 12-21 | (see name) | D59 | done | docs: HOW-WE-TESTED.md | **KEEP** | named by an open row or a docs/ document |
| `vxo-d39` | 56K | 12-18 | VM work dir (vxo lineage) | D39 | done | — | **KEEP** | kept per A-264 §4 / A-258 §5 (N49 restarts from these) |
| `d74-tools-staging` | 52K | 12-20 | (see name) | D74 | done | — | **KEEP** | kept per A-264 §4 / A-258 §5 (N49 restarts from these) |
| `d42` | 48K | 12-18 | (see name) | D42 | done | docs: M0-BOOT-TEST.md | **KEEP** | named by an open row or a docs/ document |
| `d35-inject` | 44K | 12-18 | (see name) | D35 | done | docs: HOW-WE-TESTED.md | **KEEP** | named by an open row or a docs/ document |
| `d38` | 44K | 12-18 | (see name) | D38 | done | — | **DELETE** | row D38 is done; no open-row or docs/ reference found |
| `d46` | 44K | 12-18 | (see name) | D46 | done | — | **DELETE** | row D46 is done; no open-row or docs/ reference found |
| `d67` | 36K | 12-19 | (see name) | D67 | done | board: K12(todo) | **KEEP** | named by an open row or a docs/ document |
| `n58-tools` | 36K | 12-24 | (see name) | N58 | done | — | **DELETE** | row N58 is done; no open-row or docs/ reference found |
| `vxo-d48` | 36K | 12-18 | VM work dir (vxo lineage) | D48 | done | — | **KEEP** | kept per A-264 §4 / A-258 §5 (N49 restarts from these) |
| `vxo-d49ab` | 36K | 12-18 | VM work dir (vxo lineage) | D49 | done | — | **KEEP** | kept per A-264 §4 / A-258 §5 (N49 restarts from these) |
| `d40` | 32K | 12-18 | (see name) | D40 | done | board: O7(todo) | **KEEP** | named by an open row or a docs/ document |
| `vxo-d38` | 32K | 12-18 | VM work dir (vxo lineage) | D38 | done | — | **KEEP** | kept per A-264 §4 / A-258 §5 (N49 restarts from these) |
| `vxo-d46` | 32K | 12-18 | VM work dir (vxo lineage) | D46 | done | — | **KEEP** | kept per A-264 §4 / A-258 §5 (N49 restarts from these) |
| `d48` | 28K | 12-18 | (see name) | D48 | done | — | **DELETE** | row D48 is done; no open-row or docs/ reference found |
| `d49-pending-` | 24K | 12-18 | (see name) | D49 | done | docs: HOW-WE-TESTED.md | **KEEP** | named by an open row or a docs/ document |
| `n46-results` | 24K | 12-22 | results/evidence dir | N46 | done | docs: COLLABORATION.md, HOW-WE-TESTED.md | **KEEP** | named by an open row or a docs/ document |
| `d39` | 16K | 12-18 | (see name) | D39 | done | — | **DELETE** | row D39 is done; no open-row or docs/ reference found |
| `d44` | 0 | 12-18 | (see name) | D44 | done | — | **DELETE** | row D44 is done; no open-row or docs/ reference found |

