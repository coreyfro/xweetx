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

### 2026-12-20 — K24: .152 serial console check after the owner's cable reseat (A-153 §1) — NEGATIVE

- **XO:** .152 (192.168.3.152; ping OK, 0% loss — the XO is powered). Serial-only check per K24: no SSH, no login, no password anywhere. Identity not re-verified (A-138) — not needed for a passive console check.
- **Setup:** agent `/dev/ttyUSB0` → null-modem (owner reconnected ~16:30 UTC; dead since 12-15) → .152 console connector. `tools/xo_serial_broker.py`, one Enter press per rate, 5–8 s windows.
- **Results:** @ **115200** (project default): status `unknown`; passive RX = 2 NUL bytes then silence; after one Enter: `\0\0#` within ~50 ms, then silence — no `login:`, no OFW `ok`, no kernel lines, ~22 s total. @ **9600**: absolute zero — 0 bytes received in both windows, no reaction to Enter.
- **Verdict: RX dead at both rates** (the 115200 bytes are line-noise garbage, not a quiet console); **TX unconfirmed** (a powered XO answers Enter at its console rate — nothing did). The sparse garbage right after our TX could be crosstalk on a bad/floating line; a baud mismatch would more likely give continuous garbage and *some* reaction at the right rate. Most consistent with: cable/connector still faulty or not fully seated.
- **Action per K24: stopped. The cable stays the owner's.** RELEASE-NOTES-v0.1.md known issue 5 UNCHANGED ("bench serial cable is dead"). **K19 has no console rescue path** until the owner reseats/replaces the cable and this check is re-run (physical side — the agent cannot reach the connector). Brokers stopped after each probe; ttyUSB0 free; captures were scratch-only (ephemeral) — facts recorded here.