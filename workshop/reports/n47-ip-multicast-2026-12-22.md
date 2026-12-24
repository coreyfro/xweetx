# N47 — IPv4 multicast in the kernel (CONFIG_IP_MULTICAST): price + N46(c) rerun

**Date:** 2026-12-22 (cron-0730 run) · **Branch:** `n47-multicast` @ `c016486` (off `n37-rehearsal` @ `d44c266`) · **Status:** DONE — architect decides v0.1 vs v0.2

Instruction source: A-193 (§ CONFIG_IP_MULTICAST off in the 6.18 config → N47), A-194 §3 (N47 proceeds as written).

## 1. What changed

`CONFIG_IP_MULTICAST=y` in two places on branch `n47-multicast` (commit `c016486`, nothing merged):

- `board/xo1/linux.fragment` — appended with rationale comment (fragment chain = durable source for `scripts/gen-xo1-kconfig.sh`).
- `board/xo1/linux-6.18.config` — line 772 flipped from `# CONFIG_IP_MULTICAST is not set` to `CONFIG_IP_MULTICAST=y` (this generated config is what image builds consume).

**Resolved-config diff (base → mcast arm), the complete list of what IP_MULTICAST pulls in:**

```
772c772
< # CONFIG_IP_MULTICAST is not set
---
> CONFIG_IP_MULTICAST=y
777a778
> # CONFIG_IP_MROUTE is not set
1275a1277
> # CONFIG_AMT is not set
```

One flip; the other two lines are symbols that merely become *visible* once multicast is enabled and resolve to **off**. **Zero dependency flips, zero lost options.**

## 2. Build method (N41/D62 precedent)

- Fresh `linux-6.18.70.tar.xz` extract on smarty (`~/n47/linux-6.18.70`), project patches with buildroot's exact invocation (`patch -F0 -g0 -p1 --no-backup-if-mismatch -t -N`; carries verified: hgpk_init in psmouse-base.c, pegasus patch applied).
- Base config materialized from git (`d44c266` for the base arm, `c016486` for mcast), then `merge_config.sh -m` with `board/xo1/qemu-test.fragment` **+ `board/xo1/qemu-video.fragment`** (see §5 incident), newline-safe 64BIT pin before `olddefconfig`.
- Gates per arm: `CONFIG_X86_32=y`, no 64-bit, `VIRTIO_BLK`/`VIRTIO_NET`/`DRM_BOCHS=y`, `CONFIG_LOCALVERSION="-olpcmodern"`, `kernel.release == 6.18.70-olpcmodern`, arm-specific multicast state, vmlinux ELF32/i386.
- Toolchain: existing Buildroot `xo1-v02chat` i586-musl cross (same for both arms). Build log: `workshop/reports/n47-evidence/n47-20261222/build-log.txt` (both arms green, `N47 ARMS ALL PASS`).

## 3. The price

### bzImage

| Shape | base | mcast | Δ |
|---|---|---|---|
| VM-harness fragments (qemu-test + qemu-video) | 5,935,616 B | 5,939,712 B | **+4,096 B (+0.069%)** |
| Ship config (no test fragments; first build) | 5,648,896 B | 5,657,088 B | **+8,192 B (+0.145%)** |

(Both deltas are gzip-compressed-size measurements; the ship-shape number is the one relevant to a shipped image. Log: `build-log-novideo.txt`.)

Artifacts (smarty `~/n47/kernels/`): `var-618-base.xo1` sha `e59a7825e5f627e6…`, `var-618-mcast.xo1` sha `1398c7b0cbdc2567…`.

### Resident kernel memory (N41 method)

256 MB harness VMs, 6.18.70-olpcmodern arms, Sugar at Home, settle gate (uptime ≥ 250 s, load < 0.05), metric = `Slab + KernelStack + PageTables + Percpu + VmallocUsed`, four samples 60 s apart × two VMs per arm:

| | base A | base B | mcast A | mcast B |
|---|---|---|---|---|
| idle mean (kB) | 9,636 | 9,672 | 9,674 | 9,718 |
| per-sample spread | 24 | 44 | 24 | 28 |

- **Arm-mean delta: +42 kB** — same order as the same-arm across-VM spread (28–44 kB), i.e. directionally positive but **at this harness's noise floor**; not resolvable below ~±40 kB with n=4×2.
- **MemTotal: −8 kB on both mcast VMs, all samples** (248,528 vs 248,536) — a consistent static reservation (kernel code/data), same shape as N41's −48 kB pattern.
- Bonus datapoint — **cost of an active shared Chat session** on the mcast arm: +430 kB resident over idle (0.17% of MemTotal; slab +~300, pagetables +~80, kernelstacks +~45). That is the sharing-session cost, not the multicast option's cost.

**Bottom line for the architect:** multicast costs ≤ 8 KB of bzImage (+0.145% ship-shape) and an indistinguishable-from-noise resident delta (arm-mean +42 kB, MemTotal −8 kB static). On a 256 MB machine this is negligible; the functional gain (IGMP reports → robust Salut rooms on real IGMP-snooping Wi-Fi, A-193) is the reason to take it.

## 4. N46(c) rerun on the multicast arm — GREEN

Two fresh VMs (`~/n47-vm-a|b`, copies of the N46 images, mgmt ports 2248/2249, LAN socket pair 4445), both booted `var-618-mcast.xo1`. In-guest kernel discriminator: `/proc/net/igmp` **present** on the mcast arm, **absent** on the base arm (base pair ran the same harness on ports 2250/2251 for the memory comparison). Harness artefact applied per K30 note: `ip route add 224.0.0.0/4 dev eth0` (non-persistent; re-applied after every boot; `ip route get 224.0.0.251` → `dev eth0` on all four).

Fresh aid `n47_cca_1797955579`; stock sugar3 UI path only:

1. A: Chat launched with the aid; toolbar expanded; **ShareButton clicked; RadioPalette → My Neighborhood; ShareLabel flipped to "My Neighborhood"** (tree-verified `button|My Neighborhood|570,69,69,75`).
2. B: Chat launched with the **same aid** → joined via discovery; B's UI showed **"Alpha is here"**.
3. Channel probes (recursive D-Bus walk, `n47-members.py`): both sides `MucChannel/1` + tubes channel, **`GetMembers=['1','2']`, `GetLocalPendingMembers=[]`, `GetRemotePendingMembers=[]`** — pre-message and again as the final probe.
4. Messages both ways through the stock UI (XTEST-typed, sent via the entry's send button): B→A "**hello from bravo-n47**" rendered on A under the system bar "**Bravo joined the chat.**"; A→B "**hello from alpha-n47**" rendered on B. B's final screen shows both bubbles (Bravo sent / Alpha received).

Evidence: `workshop/reports/n47-evidence/n47-20261222/` — `n47-shot-base-a.png`, `n47-shot-mcast-a.png` (both arms reach Home, vision-confirmed), `n47-chat-a-exp.png` (expanded share toolbar), `n47-b-send2.png` (B sent bubble), `n47-a-scroll.png` (A received bubble + join bar), `n47-b-recv.png` (B final: both bubbles).

Harness lessons recorded (feed into K30 notes):
- The variant kernel needs `qemu-video.fragment` (DRM_BOCHS) or Xorg dies "no screens found" — the fragment header already documents this from D74; my first build missed it (§5).
- Chat's message entry does **not** submit on Return via synthetic key events in this build; the send **button** click works. Return-keycode path kept fixed in `type_text.py` (XK_Return resolution) but the button is the proven path.
- `/tmp` is tmpfs in these guests — staged tools do not survive a reboot; re-push after every relaunch.

## 5. Incident (disclosed)

First build round merged only `qemu-test.fragment`; the resulting VMs booted to a dead X session (`open /dev/fb0: No such file or directory` → "no screens found"). Fixed by adding `qemu-video.fragment` + a `DRM_BOCHS=y` gate and rebuilding both arms identically. The bzImage deltas above are from the corrected builds (ship-shape delta from the first round is reported for completeness; the option delta is compression-noise-level different between rounds, both ≪ 0.2%). The four first-round VMs were killed by explicit PID; no other tenant touched (D74 tenant and the N46 wr2 pair left running throughout).

## 6. State left behind

- `n47-multicast` @ `c016486` pushed; **not merged** — architect's call.
- smarty: `~/n47/kernels/var-618-{base,mcast}.xo1` (+ configs), build trees `~/n47/o-{base,mcast}` (+ `.stale-*` from round one), launcher `~/launch-n47.sh`, VM launcher `~/n47-launch-vm.sh`.
- VMs: **base pair stopped** (measurement purpose served); **mcast pair (2248/2249) LEFT RUNNING** with the live room as evidence (N46 precedent). D74 tenant and N46 wr2 pair untouched.
- No model server touched anywhere.