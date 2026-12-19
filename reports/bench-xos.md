# Bench XOs — identity ledger

Started 2026-12-19 per architect note **A-138** ("card tests proceed on separate XOs").

One row per XO the owner puts on the bench. **Identity rule (A-138):** record and verify
**MAC + os-release + card sha8** for an XO *before any test runs on it*; a mismatch stops that
XO's test only (other XOs keep their lanes). All logins/probes run **from agent** (A-136).

## Lane map (A-138)

| image | card test | owner write row | notes |
|---|---|---|---|
| N31 `199f048b` (two kernels, v0.1 candidate) | **K19** (boots as soon as the N31 card is in an XO; O14 not required first) | O16 then O14 (release gate R1) | K19 ends with verified `xo-kernel use 618` (reboot; `uname -r` = 6.18.68) |
| N28 `v02zy` respin (zygote + v0.1 fixes) | **K8** | O17 | needs N28 build + O17 write |
| `v02cy` (existing) | **K12** | O7 | unchanged |
| N32 `sdimage-k18-<sha8>` (v0.1 tree + D38 + 0012) | **K18** | O18 | K18 no longer depends on R1; K8/K18 are off the release gate |

Standing prohibitions (A-138 item 5): never touch stock XOs (`.118`, `.32`) or any XO not running
one of our images; no firmware/internal-storage/card writes except adding the agent's public key
to `sshkeys.pub` when a ruling allows.

## Bench units

| IP | MAC | card (sha8) | os-release / kernel | first seen | status |
|---|---|---|---|---|---|
| _(none yet — the owner has not put a bench XO up)_ | | | | | |

## Probe log

_(append-only: date, XO, what was verified, result)_