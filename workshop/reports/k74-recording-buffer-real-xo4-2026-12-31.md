# K74 — does the recording reach the memory? YES: zeros are written into the buffer, both rounds (A-446 §4)

**Date:** 2026-12-31, ~18:23–18:25 PST. **Task:** K74 (A-446 §4). **Machine:** the real
bench XO-4, 192.168.3.53, N99 clean kernel (bootid `297bb9c4-…`, up 3:16 at the gate),
**no restart**, nothing changed on the stick: the two scripts went into a new folder
`/root/k74/` and the outputs came back. No noise: the speaker played silence, as the
script says.

## 1. The answer

**Zeros are written into the memory.** Both rounds, byte-identical output:

```
buffer: 2048 samples, recording: full
pattern left: 0, zeros: 2048, other: 0
answer: zeros are written into the memory
```

The pattern (0x5aa5) was confirmed to stay in the buffer before recording (the script's
own check, line 60, did not fire), the recording reached `full`, and afterwards **every
one of the 2048 samples is an exact zero**. By A-446 §4's mapping: **"zeros are written":
the wires or the port.** The transfer engine does write — it fills the buffer with zeros.
"No other try; I choose" — nothing further was run.

## 2. What this rules in and out

- **Out:** "nothing is written into the recording buffer" (A-446 §4's first branch) — the
  buffer was pattern-filled, the stream ran to `full`, and the pattern is gone. Something
  wrote all of it.
- **In:** the zeros arrive from the port or the wires — the same exact zeros the microphone
  has given every test since 12-30 (A-446 §3). The recording path is not reading fresh,
  empty memory; it is reading a stream of zeros.
- This says nothing about the **speaker** (A-446 §3): the owner's listening test
  (OWNER-TODO, `espeak-ng` + `aplay`) is still the test for that.

## 3. How it was run (the whole method, by command)

1. **Gate** (same command as the work, HERMES-START XO-4 rule 1): SSH to root@192.168.3.53,
   `uname -m` = armv7l, `uname -r` = 6.18.70-olpcmodern, `PARTUUID=4f4c5043-03` on the
   cmdline → GATE-OK. No one logged in; load 0.02.
2. **Lock:** `xo-lock take cron-1820 "K74 record-writes" --ttl 30`.
3. **Staging:** `tools/xo4-lab/hear.py` (sha `e60cf1e9…`, the unchanged approved file) and
   `tools/xo4-lab/record-writes.py` (sha `7f6d5938…`, the architect's new tool) copied by
   SSH pipe into `/root/k74/`; sha256 verified equal at both ends; `ast.parse` OK.
4. **Two runs as root:** `cd /root/k74 && python3 record-writes.py` → `k74-run1.txt`,
   `k74-run2.txt`; both rc=0. No "settings: Invalid argument", no pattern failure — the
   clean branch of the tool ran both times.
5. **Copy back:** both outputs to `workshop/reports/xo4-k74-evidence/` by SSH pipe; sha256
   `6895202a…` equal at both ends (the two rounds are identical, hence one sum).
6. **Lock released** (`xo-lock release cron-1820`; `xo-lock show` → free). Bootid unchanged;
   the stick carries nothing new.

## 4. Evidence

- `xo4-k74-evidence/k74-run1.txt`, `k74-run2.txt` (sha `6895202a…` both, whole output in
  each; the files are the complete stdout of each round).
- The tools stay in the repo: `tools/xo4-lab/record-writes.py` (new this pull), `hear.py`.