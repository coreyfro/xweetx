# N35 — Next-image kernel prep (A-143) — COMPLETE on branch `n35-kernel-prep` 2026-12-21

Task: `docs/TASKS.md` N35 (P2, BUILD, 1 h). Instruction 44 board order (`tools/next-task.py` BUILD top).
Executor: Hermes (cron-0530 run, Pi 5 -> smarty builds). **Branch-scoped per A-144: NOT merged to
main without a ruling.** Mirror state at start: `e26df4f` (clean); branch cut from `e26df4f`.

## Verdict

**Both next-image kernels build clean for the XO-1 with the full project patch set under the
strict `-F0` recipe, pass every gate (zero compiler warnings, empty Kconfig-fragment-loss list,
32-bit, olpc_dcon out-of-tree), and are banked in smarty's standard alt-kernels bank.** The 6.18
pin in `scripts/mkdefconfig.sh` moves 6.18.68 -> **6.18.70** (newest 6.18.y on kernel.org at prep
time); defconfigs regenerated and re-checked. The 7.x side ships per A-173 §4's K28 verdict —
`k74` (N33) is already banked for the pass case; `k7310` (this run) pre-stages the fallback case.

## 1. Pin bump + defconfigs (the repo change on this branch)

- kernel.org `releases.json` checked 2026-12-21 05:33 PST: **longterm 6.18.70 (released
  2026-12-20)** = newest 6.18.y; latest stable 7.3.10 (2026-12-19); mainline slot still listed
  7.4-rc7 there (releases.json lag — N33 verified the v7.4 FINAL tarball against kernel.org's
  `v7.x/sha256sums.asc` at 04:00 the same morning; not material to this task).
- `scripts/mkdefconfig.sh`: `KVER` default 6.18.68 -> **6.18.70** (comment cites A-143/A-173 §2).
- `sh scripts/mkdefconfig.sh` regenerated `configs/xo1_defconfig` + `configs/xo4_defconfig`
  (`BR2_LINUX_KERNEL_CUSTOM_VERSION_VALUE="6.18.70"`; header line updated; both boards otherwise
  identical).
- `scripts/check-parity.sh`: **parity OK** (rc=0).
- `scripts/check-brconfig.sh ~/Build/Personal/buildroot`: **zero DROPPED/CHANGED options** on
  both boards (rc=0). Housekeeping: `tools/apply-buildroot-patches.sh` found `0006-package-python3`
  missing from the Pi's buildroot tree and applied it (idempotent tool, A-53); the tree now
  carries the full patch set.

## 2. Sources (smarty `~/n35/`, pristine tarballs)

| tarball | sha256 (verified against kernel.org `sha256sums.asc`) |
|---|---|
| `linux-6.18.70.tar.xz` | `92226180b2aebb92a50e71842f84d94d032ac5bbca38adbb9fd975ddeba4c31c` |
| `linux-7.3.10.tar.xz` | `42d0e97a7573f377b98f372b69a71c4e7551c9694937917134f076d4961030a1` |

Extracted to `~/n35/linux-6.18.70` and `~/n35/linux-7.3.10`. (D72's `~/d72/src` trees were NOT
reused — their in-tree patch state is unknown to this task; fresh tarballs keep the `-F0` proof
clean.)

## 3. Builds (smarty, N33's exact recipe)

`scripts/build-alt-kernel.sh xo1 <src> <tag> ~/Build/Apps/buildroot` with
`ALT_KERNEL_HOST_DIR=~/Build/Apps/buildroot/output/xo1-v02chat/host` (the v02chat/199f048b
toolchain — smarty has no `output/xo1/host`; N31 report). Launcher `~/n35/build-n35.sh`,
orchestration log `~/n35/n35.log`, per-build logs `~/n35/build-{61870,7310}.log`. tmux session
exited on completion — nothing left running (rule 7).

| tag | release | window (UTC) | exit | warnings |
|---|---|---|---|---|
| `61870` | `6.18.70-olpcmodern-k61870` | 13:37:57 -> 13:38:41 (44 s) | 0 | **0** |
| `7310` | `7.3.10-olpcmodern-k7310` | 13:38:41 -> 13:39:33 (52 s) | 0 | **0** |

Patches — all applied fresh ("applied", not "already in the tree") under `-F0 -g0 -p1`:

- **61870 (6.18.70)**: `patches/linux-xo1/0001` pegasus (ADM8513 carry) +
  `patches/linux-xo1-6/0001` hgpk_init — the "both patches `-F0`, as N31 did" of A-173 §2.
- **7310 (7.3.10)**: pegasus + all three `patches/linux-xo1-7/` (HGPK carry, hgpk_init,
  **0003 gpio-cs5535 — applies clean to 7.3.10**, consistent with A-170's fix targeting v7.1+).

## 4. Gates

- **check-kconfig**: the "options that did not survive" list is **empty on both** (same clean
  result N33 recorded for 7.4).
- **32-bit**: `CONFIG_64BIT` absent from both `.config`s; `CONFIG_LOCALVERSION` correct
  (`-olpcmodern-k61870` / `-olpcmodern-k7310`); extracted `k*.xo1` = x86 bzImage, sample modules
  (`olpc_dcon.ko`, `mac80211.ko`) = **ELF 32-bit LSB relocatable, Intel i386**.
- **olpc_dcon out-of-tree**: built and present in both tars (count 1 each).
- **Modules**: 61870 = 12 + olpc_dcon; 7310 = 13 + olpc_dcon. Delta explained (not a loss):
  6.18.70 carries `gf128mul.ko` + `ghash-generic.ko` (crypto helpers built as modules on 6.18);
  7.3.10 carries `ip_tunnel.ko`/`sit.ko`/`tunnel4.ko` (upstream split the IPv4 tunnel code out
  of the kernel in 7.x). No required driver missing on either side.

## 5. Sizes

| artifact | `k*.xo1` bytes | tarball bytes | tarball sha256 |
|---|---|---|---|
| `k61870` (6.18.70) | **5,321,216** | 6,512,640 | `b275f9835bc7cf1e3c08e50f87b03912ae6ccf8b303a26ee0ebe1f34c2624e14` |
| `k7310` (7.3.10) | **5,513,728** | 6,809,600 | `fa96e6f9d23d678a5842100ada25597c3e93965ee1a01050c52ff0519023256b` |

Against the recorded baselines:

- **vs 7.3.9** (`k73d61`/`k73g27`, 5,509,632 B): `k7310` = **+4,096 B (+0.07%)** — flat, as a
  point release should be.
- **vs 7.4** (`k74`, N33, 5,558,784 B): `k7310` is 45,056 B (0.8%) smaller; `k61870` is
  237,568 B (4.1%) smaller than `k74` — expected (6.18 base vs 7.x base).
- **vs 6.18.68** (`k618`): **no byte baseline on record** — N31 recorded only its sha
  (`eb4550d2…`) and the `k618` tarball is no longer in smarty's alt-kernels bank (checked
  05:40 PST). A like-for-like delta would need a rebuild of 6.18.68; not done (the pin move is
  two point releases; the defconfig diff is the deliverable). Flagged for the architect rather
  than guessed at.

Artifacts banked at smarty `~/Build/Apps/buildroot/output/alt-kernels/kernel-xo1-{61870,7310}.tar`
(+ `.sha256`), alongside `kernel-xo1-74.tar` (N33) and the 73-series. Deploy path when a board
is available: `tools/xo-kernel-deploy.sh <xo-address> xo1 <tar>`.

## 6. Flags for the architect (no action taken — rule 12)

1. **The N35 row's 7.x premise predates A-173 §4.** The row says "the 7.x tag ... to the newest
   7.3.y"; A-173 §4 makes the 7.x slot **7.4.y with 0001-0003 if K28 passes, else 7.3.newest with
   0001-0003 after the K27 redo**. Both candidates are now banked (pass case: N33's `k74`;
   fallback case: this run's `k7310`), so N37 needs no further kernel build either way — only
   the slot choice, which is the K28/K27-redo verdict (card-blocked: .152 down since 01:46:18,
   probed once 05:32 PST this run, still unreachable). Nothing shipped; nothing merged.
2. **Merge ruling pending (A-144):** the branch carries the pin bump + regenerated defconfigs +
   this report + the TASKS row update. Main is untouched. N37 (the respin) should build from the
   merged state once ruled.
3. **N37 re-check:** A-173 §2 says the 6.18 slot takes the newest 6.18.y **at N37's build time**;
   6.18.70 was newest as of 2026-12-21 05:35 PST — re-verify kernel.org then (cheap, one curl).

## 7. State at close

- Card `.152`: down (probed ONCE, 05:32 PST: 100% loss, ssh timeout). Owner action unchanged:
  LOOK at the screen and report what it shows BEFORE power-cycling, then power-cycle (should boot
  618). K28, the K27 redo, D75b and N37's 7.x decision all wait on board recovery + the owner.
- smarty: tmux `n35-build` exited on completion (no server running at close); sources + logs kept
  at `~/n35/` (two tarballs ~150 MB each, two extracted trees, four logs); artifacts in the
  standard bank. No listeners, no background jobs.
- Pi: branch `n35-kernel-prep` pushed; main carries the STATUS update; mirror rsynced at close.