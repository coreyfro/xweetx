# D26 re-proof — C client (sugar-activity3.c) — 2026-12-29

**Status: PROVENANCE RECORDED (the record sugar-zygote.mk asks for). The nine-activity
proof is BLOCKED: the qemu-user harness cannot pass the zygote 0.3 audit; it needs a
real-kernel venue. Diagnosis + path forward below. Nothing about the C client failed —
the client never ran.**

## Why a re-proof at all

N67 remainder. Commit 05eef7a changed the shipped `sugar-activity3` from the Python
client to a C binary compiled at image-build time, so the 2026-12-16 D26 ALL-PASS proof
(`d26-zygote-proof-2026-12-16.md`, 70 markers) — which covered the **Python** client —
no longer covers the shipped bytes. This re-proof must cover the compiled C client.

## Compiled-client provenance (pre-strip; Buildroot strips symbols at target-finalize)

Recorded because Buildroot strips the binary at target-finalize (symbols only, code
untouched); the proof records the pre-strip compiled output.

| item | value |
|---|---|
| source | `tools/wp13-zygote/sugar-activity3.c` sha256 `b64e475c4dd529bd85142def083921e3dc1e86d39d6a66f83e6ee54228b2b90c` |
| toolchain | `i586-buildroot-linux-musl-gcc.br_real` (Buildroot 2026.02.3-dirty) **14.3.0**, from `output/xo1-v02next/host/bin` |
| compile | same as sugar-zygote.mk runs: `$(TARGET_CC) $(TARGET_CFLAGS) -Wall` = `-D_LARGEFILE_SOURCE -D_LARGEFILE64_SOURCE -D_FILE_OFFSET_BITS=64 -O2 -g0 -Wall` (verified byte-identical to a plain `-O2` build) |
| output | `elf32-i386`, architecture i386, **SSE/3DNow-vector instruction count 0** |
| compiled client | sha256 `cc0ab34418c137e1b4c4e49e587464798645fbba1f476c7aa444bb33502b2501` |
| determinism | **PASS** — two independent compiles, identical sha256 `cc0ab344…` |
| zygote.py (the proof's server) | sha256 `1c93f4c663bbee2c366d44e71c93b54a672398abb6ef029446f6f4d9eaaed651` |
| Python client (miss-path byte copy) | sha256 `fd44b90a1b35bac5b616c308da97062d7e0765e5c6b047dc631286ddf2694c62` |

Raw: `d26-evidence-c-client-20261229/build-info.txt` (objdump -f + sha256sums).

## The nine-activity proof — BLOCKED at zygote start

Ran `tools/wp13-zygote/d26-proof.sh` on smarty against `output/xo1-v02next` (the harness
compiles the C client above, then starts the zygote under qemu-i386 + Xvfb). Evidence
`d26-evidence-c-client-20261229/` and smarty
`~/Build/Personal/scratch/d26-zygote-c-20261229/evidence-20261229-061519/`:

```
--- step 1: start zygote v0.3 (preload sugar3 under qemu-i386, NO_GTK by hand)
ZYGOTE-FAIL: never reached LISTENING
[zygote] PRELOAD-COMPLETE modules=171
[zygote] AUDIT: socket_fds=0 named_sockets=0 threads=2
[zygote] AUDIT-FAIL: the preload must leave no socket and one thread
[zygote] preload leaked an X connection — refusing to serve (A-49 hazard)
MARKER: ZYGOTE-START=FAIL
```

`socket_fds=0` — no X/dbus socket leak. The failure is **purely the thread count**.

### Root cause (measured, not assumed)

1. The audit thread-check (`process_state()[1] != 1` in `audit_fds()`) was added in
   **3dcc16c (A-268, zygote 0.3, 2026-12-25)**. The original D26 proof (f8617f2,
   2026-12-16) ran on **zygote v0.2, which had no audit**. So this check never faced the
   D26 harness until now.
2. Under qemu-i386, `/proc` is pass-through: `/proc/self/task` shows the **host** qemu
   process's threads. Measured on smarty: bare `qemu-i386 python3` → **2** tasks, both
   `comm` = `qemu-i386`; host `python3` → **1**. The second thread is qemu's own and
   cannot be removed without patching qemu.
3. The N67 harness adaptation (05eef7a / 13d595c, `SUGAR_ZYGOTE_NO_GTK=1`) gated the
   zygote's **restart** check (which also trips on threads≠1) but **not** the
   `audit_fds()` thread-check. So the qemu-user harness, as adapted, cannot pass the
   zygote 0.3 audit.

**This is a hard environment incompatibility, not a client defect.** The C client never
executed; the zygote refused to serve before any activity was attempted.

### Why not just relax the check

`zygote.py` is the proof's server and is off-limits to edit (a change invalidates the
proof). Bypassing the audit in the harness would weaken the very safety property
(A-49: a leaked X connection shared with children) the proof exists to demonstrate.

## Path forward — a real-kernel venue

- The task says "on a VM." The **D100 VM rehearsal**
  (`d100-vm-rehearsal-v03-2026-12-29.md`) ran zygote 0.3 on a **real i586 guest kernel**
  (throwaway `-snapshot` copy of the N58-A v02share disks, kernel `var-618-vm.xo1`,
  256 MB TCG, port 2270) and the children "forked clean — the threads=1 parent A-268
  predicted." So the audit **passes on a real kernel**; qemu-user is the wrong venue.
- **But** the D100 rehearsal staged the **Python** client (`tools/wp13-zygote/sugar-activity3`
  is a Python script), not the C client. The C client has **not** been VM-proven.
- To re-prove: adapt `tools/d100/d100-vm-rehearse.sh` to (a) stage the compiled C client
  (sha256 `cc0ab344…`), (b) run all **nine** activities, (c) apply the D26 contract —
  launch / stop / resume + the fallback (miss) arm + zygote RSS + the
  HIT/LINEAGE/WINDOW/STOP/WGONE/RESUME markers + VERDICT. That is a bounded harness
  build on a real VM; it is **not** a qemu-user tweak, which cannot pass the audit.
- Separate, still open (rule 12, architect's call): whether the **final v02next image**
  should be rebuilt to ship the C client, or the cross-compiled binary injected. The
  v02next tree currently still ships the Python client (it predates 05eef7a). The re-proof
  itself stages the compiled client, so it does not depend on this call.

## Not touched

.152 (silent; the null-modem cable is on the XO-4 per A-362), `/dev/ttyUSB0`, the three
running guests on smarty, the owner's `sdimage-xo4v02-974fb34/`, no builds, no locks,
nothing deleted. The failed proof run left no leaked processes (Xvfb/display/trap cleaned;
verified with `ps`).
