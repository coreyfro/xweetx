# K67 — XO-1 memory-wall test, VM phase (A-420 §2)

Run: cron 2026-12-30 ~19:50 PST. Machine: smarty, throwaway XO-1 VM.
Directive: A-420 (K67, "XO-1 Memory Wall Test", 3 h, P0; §6 order K66 → K67 → N49/K62/N96/N97; K57 from 22:00).
This report covers the **VM phase only** (§2: verify the tools). The **.152 phase** (§3: the five measured runs) is **not started** — handed off, see bottom.

Raw outputs. No conclusions (A-418 §6).

## 1. VM and tools

- Harness: `~/d58/tools/vxo.sh` on smarty. qemu `-M pc -cpu pentium2 -m 256 -smp 1 -no-reboot`, Xvfb `:21`, ssh `127.0.0.1:2222` (loopback only). rootfs `sdimage-v02chat-199f048b` (clean copy per boot; `-snapshot`, so guest writes are discarded when QEMU exits).
- Tools copied into guest `/root/memlimit/`, **unmodified** (§2), sha256 verified both ends:
  - `eat.py` `7db68265195284c207d6b1dac8605933e25009624deca1f0ecdf7ea119749e58` (1365 B)
  - `fill.py` `ae4fbd34e34ba54329f348f2d3bd11bd603109eb92c657733980777ca9485684` (11477 B)
  - `watch.py` `c333ed5df5f6ffd45589a4d0d1b6eee0b5b00a3d9dec9fcb97975031b4deac2a` (7740 B)
- Wrapper `run-kind.sh` (not a tool change): runs `watch.py` **beside** `fill.py`, both unmodified, per §2.
- `watch.py` smoke test (idle, fresh boot): header + rows OK; `/sys/block/zram0` present; `/proc/pressure/memory` **absent** (no PSI on this kernel), so `waiting_some`/`waiting_all` stay empty.
- **Permission fix (attempt 1):** `eat.py` calls `as_olpc()` (drops to user `olpc`), but `/root` was mode `0700`, so the eater could not read its own script → `eat.py` never ran. Fixed by `chmod 755 /root /root/memlimit` (directory mode only; **tools untouched**). Attempt-1 artifacts preserved as `hard-attempt1-*`.

## 2. Runs

### hard — `run-kind.sh hard --apps 6 --eat 4` (complete; files in evidence dir)
fill.py:
```
1378,gone,3,org.laptop.TurtleArtActivity,1059,
1561,note,5,eat.py started,1171,
1578,note,5,eat.py ended,1171,
1615,note,5,end,,
```
watch.py `ENDED` lines:
```
# 1277 ENDED: 1001, 12380 kB, ... calculate.Calculate ...
# 1376 ENDED: 1059, 39212 kB, ... TurtleArtActivity ...
# 1553 ENDED:  743, 45984 kB, ... TurtleArtActivity ...   (leftover from attempt 1)
# 1574 ENDED: 1171, 38008 kB, /usr/bin/python3 -u /root/memlimit/eat.py 4 hard
```
- **gone 1059 (fill, 1378) ↔ ENDED 1059 (watch, 1376) — same process.** (TurtleArt; dmesg recorded `Killed process 1059`.)
- eat.py ran (started 1561 pid 1171, ended 1578; ENDED 1171 at 1574).
- Final watch line `1615,35148,52,45157,244795,3` → available 35148 KB, swap_free 52 KB, swapped_out 45157 KB, major_faults 244795, **oom_kills 3**.
- fill wrote `end` at 1615 (run finished its script; wall reached via app deaths + OOM).

### easy — `run-kind.sh easy --apps 6 --eat 4 --kind easy` (partial — hit the 900 s limit)
- fill.py was still in the open/visit loop when watch.py's 900 s limit fired; **the eat phase was never reached, so `eat.py --kind easy` never launched** (no `eat.py started` note in `easy-fill.csv`).
- watch.py `ENDED`: `1241` Calculate @1725 (13108 kB); **`192` jarabe.main @2130 (27360 kB) — Sugar's core process OOM-killed**.
- Last pulled watch line `2201,3156,0,4` → available 3156 KB, swap_free 0 KB, oom_kills 4 (mid-run pull; the run continued to the limit reboot).
- Console (observed live, since overwritten by later boots): `Requesting system reboot` → `[2607.500171] reboot: Restarting system`; QEMU exited (`-no-reboot`).
- The `eat.py` mechanism itself **is** verified by the hard run; the easy kind's compressible-data behaviour was not observed in the VM (fill cut off by the limit before the eat phase). Noted for the .152 phase.

### apps — `run-kind.sh apps` (fill.py default; files lost to the limit reboot, values from live polls)
- 11 activities opened on a clean boot.
- fill.py `gone`: `452` (TurtleArt) @621, `731` (TurtleArt) @838.
- watch.py `ENDED`: `577` Calculate @347 (13108 kB), `452` TurtleArt @620 (45972 kB), `731` TurtleArt @836 (34920 kB).
- **gone 452 ↔ ENDED 452 and gone 731 ↔ ENDED 731 — same processes.**
- oom_kills 2 at uptime 907; available 13952 KB. Hit the 900 s limit → console `[1082.65] reboot: Restarting system`; QEMU exited. The guest CSVs were on the `-snapshot` overlay and are **lost**; the pairs above are from live polls during the run.

### --limit 60 check — explicit (§2: "the machine reboots itself after --limit 60")
- Clean boot, `watch.py /tmp/limit60.csv --limit 60` (watch.py only, no fill). Started at guest uptime ~130.
- Host clock: start `21:13:11`, ssh dropped `21:14:14` (63 s).
- Console evidence (`console-limit60-reboot.log`): `Requesting system reboot` → `[ 190.095144] reboot: Restarting system`. 190 − 130 = **60 s**. QEMU exited (`-no-reboot`).
- **The reboot-after-limit path is confirmed** (and was additionally exercised twice at the 900 s limit: easy ~2607, apps ~1082).

## 3. §2 verification checklist

| Check | Result |
|---|---|
| Tools work with real activities | ✓ hard: 6 activities opened/visited, screens responsive; apps: 11 opened |
| `gone` and `ENDED` point to the same process | ✓ hard (files): 1059↔1059; apps (live): 452↔452, 731↔731 |
| Machine reboots itself after `--limit 60` | ✓ console `[190.09] reboot` at ~60 s; host timing 63 s |

Gap noted: the **easy kind's eat.py never ran in the VM** (fill cut off by the 900 s limit before the eat phase). The eat.py mechanism is verified by the hard run. The .152 phase should run `easy` with enough time for the eat phase.

## 4. Evidence

`workshop/reports/k67-vm-evidence/` (sha256 in the commit):
- `hard-watch.csv`, `hard-fill.csv`, `hard-fill.csv.log`, `hard-run.log` — hard run (complete).
- `hard-attempt1-*` — attempt 1 (eat.py permission failure; preserved).
- `easy-watch.csv`, `easy-fill.csv`, `easy-fill.csv.log`, `easy-run.log` — easy run (mid-run pull at uptime ~2201).
- `console-limit60-reboot.log` — the `--limit 60` reboot (console, lines 49-50).
- apps-run CSVs are **not** in evidence (lost to the `-snapshot` overlay on the limit reboot); values above are from live polls.

## 5. .152 phase — handed off, NOT started

A-420 §3 (the five measured runs: apps, hard, easy, apps2, hard2) is **not started this session**. State at last check (~20:30 PST):
- .152 (`192.168.3.152`): reachable, bootid `bd1dd953-141a-4dcd-b8d5-2eaf711806e6`, load 0.00, **xo-lock free**, nobody logged in (`who` empty, `/dev/pts` only ptmx).
- `/root/k45-tools/k45-run.sh` present (K45 leftovers); `/tmp/.k45-session.env` present but `/tmp` is RAM (regenerated by `pre`).
- **memlimit tools NOT yet deployed** to `.152:/root/memlimit`. When deploying: copy eat/fill/watch unmodified + apply the `chmod 755` fix so `eat.py` can run as `olpc` (the VM attempt-1 lesson).
- Per-run procedure (§3): reboot → `k45-run.sh pre c` (zygote gate PASS) → `set -a; . /tmp/.k45-session.env; set +a` → memlimit run → watch limit → auto-reboot → next. "Let it be slow. Don't stop anything manually."
- Owner check + lock + reboot per §3 before the first run (the 20:30 state is ~45 min stale).

Reason not started: K57 (overnight hammer on the XO-4) is a hard 22:00 commitment this session, and the .152 runs are long (30-60 min each) with reboot cycles that need monitoring. Handing the .152 phase to the next session with this report + the Resume block.