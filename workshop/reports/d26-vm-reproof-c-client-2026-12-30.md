# D26 nine-activity re-proof — compiled C client, real-kernel VM venue — 2026-12-30

**Status: PROVEN — VERDICT: ALL-PASS.** The compiled C client (N67, 974fb34) passes the
full D26 nine-activity contract on a real i586 guest kernel, closing the 2026-12-29
blocker ("the qemu-user harness cannot pass the zygote 0.3 audit; needs a real-kernel
venue"). With this, N67's remaining work is only K42's launch matrix on .152.

## What was proven

`tools/wp13-zygote/d26-vm-proof.sh` (outer, smarty) + `d26-vm-inner.sh` (guest) +
`d26-wincheck.py` (window tree): the throwaway N58-A v02share image booted with the
real i586 guest kernel `6.18.68-olpcmodern` (`~/d74/kernels/var-618-vm.xo1`, qemu
fixed build, TCG, `-snapshot` — source disks untouched), the live Sugar session came
up (jarabe pid 230), and zygote 0.3 ran **unmodified** with the GTK preload:

- `ZYGOTE-START=PASS`, `AUDIT=PASS` — threads=1, no leaked socket. The qemu-user
  failure of 12-29 was environmental, as A-268's audit predicted; on a real kernel
  the audit passes (the D100 rehearsal of 12-29 said the same).
- Nine activities — Calculate Chat Maze Memorize Paint Read Terminal TurtleBlocks
  Write — each: `HIT=PASS` (client logged `zygote hit, child pid N`), `LINEAGE=PASS`
  (child PPID == zygote), `WINDOW=PASS` (new window of that bundle mapped, ids in
  `win-*.new`), `STOP=PASS(rc=143)` (TERM forwarded, client ended by the child's
  signal), `WGONE=PASS`, `RESUME-HIT=PASS`, `RESUME=PASS`.
- Fallback arm: zygote killed → next launch logs `zygote miss ... normal launch` in
  BOTH the C client and the exec'd Python wrapper, and the window opens anyway
  (`FALLBACK=PASS`, `FALLBACK-WINDOW=PASS`). The fallback is the D26-proven client
  untouched.
- Zygote RSS 34276 → 34280 KB across 10 launches + the fallback (+4 KB, no
  per-launch leak). Child RSS at window time 41572–57516 KB — real activities,
  not stubs.

Runtime: zygote + nine activities + fallback in 94 s (16:03:48 → 16:05:22 UTC).

## Provenance

| What | sha256 |
|---|---|
| `sugar-activity3.c` (source) | `b64e475c4dd529bd85142def083921e3dc1e86d39d6a66f83e6ee54228b2b90c` |
| compiled client (two independent compiles, identical) | `cc0ab34418c137e1b4c4e49e587464798645fbba1f476c7aa444bb33502b2501` |
| `zygote.py` 0.3-a268 (unmodified, ran in guest) | `1c93f4c663bbee2c366d44e71c93b54a672398abb6ef029446f6f4d9eaaed651` |
| `sugar-activity3.py` wrapper (fallback) | `fd44b90a1b35bac5b616c308da97062d7e0765e5c6b047dc631286ddf2694c62` |

Toolchain: `i586-buildroot-linux-musl-gcc` 14.3.0, `~/Build/Personal/buildroot/output/xo1-v02next/host/bin`.
`file`: ELF 32-bit i386, demand-paged; SSE/3DNow vector count: 0; `-march` not set.
The compiled sha matches the 2026-12-29 provenance record exactly — the binary proven
here is the one recorded then.

## The first attempt, and the three harness bugs (all fixed, all recorded)

The harness (d583ca10, 12-29) had never been run. The first run (15:55 UTC) got
Calculate HIT/LINEAGE/STOP PASS but every WINDOW marker FAIL, and was stopped; its
partial markers are not part of this proof. Causes, in order found:

1. `d26-vm-proof.sh vt()` authenticated with a freshly generated `id_rsa` the N58
   image can never authorize. Fixed to smarty's default identity (`id_ed25519`, one
   of the two keys in `n58-vm-a/sshkeys-combined.pub`; the D100 rehearsal proved it
   against this image). — 4ab05a37
2. `prep()` keyscanned before the VM booted, leaving `known_hosts` empty while `vt()`
   demands `StrictHostKeyChecking=yes` — boot could never connect. `boot()` now
   probes permissively until sshd answers, pins the host key, then verifies `vt()`.
   — 4ab05a37
3. `d26-wincheck.py` declared `XQueryTree`'s `children_return` as
   `POINTER(c_void_p)`; the C signature is `Window**`, and `byref()` of a
   `POINTER(c_void_p)()` is a pointer-to-pointer, so ctypes rejected the first call
   and every window snapshot came up empty. Fixed to the declaration proven in
   `tools/xwaitwin.py` (worked inside the guest 12-29). Verified against Xvfb, then
   the full re-run passed. — 183e0910

After the fixes the whole proof ran unattended to `VERDICT: ALL-PASS` with no further
intervention.

## Evidence

- `workshop/reports/d26-evidence-vm-reproof-20261230/` — `inner.log` (78 MARKER
  lines + PROOF + VERDICT), `build-info.txt`, all 19 launch/resume logs, window-tree
  snapshots (`win-*.new` with the mapped window ids).
- smarty: `~/d26-vm/out/` (137 files, incl. console log); `~/d26-vm/run/` holds the
  `-snapshot` copies — sources under `~/n58-vm-a/` were never written.
- VM stopped after the verdict (`down: VM stopped`, no qemu left).

## Board effect

N67's remainder was "D26 re-proof on a VM, then K42 (needs .152 + K43)". The re-proof
is done; K42's C-client arm on .152 (timed measurement → xo-lock + owner-check first)
is the last remaining piece.