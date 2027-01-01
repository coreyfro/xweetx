# K88 — XO-4 sound: what wakes the microphone, and does it hear the speaker then?

**2027-01-01, cron-0920 run. Task K88 (A-461 §4). Verdict: DONE — the same letters twice.**

- **`microphone works with: A C D`** (both runs) — the microphone is dead in exactly one order:
  **B**, both streams get their settings while the chip's clock is off, then the speaker starts and
  the microphone starts. B recorded pure silence (0 of 24064 samples non-zero, both runs).
- **`tone heard with: A D`** (both runs) — the speaker's 1.5 s tone is audible through the
  microphone in both orders where a tone is played. Channel 0 dominated run 1 (level 225/232 vs
  0.5/0.6 beside), channel 1 dominated run 2 (217 vs 0.7) — the capture channel mapping is not
  stable between runs; the heard/not-heard verdicts are.
- **A-461 §4's rule:** "tone heard with" is not `none` → the speaker was alive all along. It was:
  its tone comes through the mic in A and D, four times measured. The K78 anomaly was never a dead
  speaker — it is the microphone's wake-up.

## What wakes the microphone (the answer the four orders give)

The sound chip's **clock must be running when the microphone's port gets its settings and starts** —
or the microphone must get its settings (or be reopened) again while the clock runs:

| order | what happens | result |
|---|---|---|
| A | speaker running (clock on); then mic: settings, start | **works** (K78's order) |
| B | both get settings (clock off); speaker starts; mic starts | **dead** — pure silence |
| C | like B, but the mic gets its settings again while the speaker runs | **works** |
| D | mic alone starts (dead, as K78 found); speaker; mic closed and reopened | **works** |

So it is not "the speaker first" as a ritual — the speaker only supplies the clock. B fails because
the mic's port is configured with the clock off and never re-configured; C and D revive it by
touching the mic's settings/start while the clock runs. A works because the clock is already on.
This matches the tool's own framing (sound-order.py docstring): two things happen when a program
starts to record — the chip is switched on and the port gets its settings, then the clock starts —
and it is the *settings with the clock on* that matter.

For K55: the sound part waits for the architect (A-461 §4). The practical recipe the bench already
uses (speaker before mic) is order A — confirmed, and now explained.

## Procedure (A-461 §4 + A-373)

- Identity gate, in the same command family as the work: SSH greeting `dropbear_2026.91`,
  `uname -m` armv7l, kernel olpcmodern, `PARTUUID=4f4c5043-03` on the cmdline → **GATE-OK**.
- `xo-lock take systems "cron-0920 K88 sound-order" --ttl 20` → taken; `who` empty (nobody logged
  in); released at the end. Boot id `297bb9c4-2dab-4859-96b2-6d0b53325130` before and after —
  **no restart** (A-461 §4), same as K78's.
- Tools over an SSH pipe into `/root/k88/` on the XO-4; sha256 matched at both ends:
  - `hear.py` `e60cf1e913f1d2706472777535ffce7192eac3338de6216fcbbab30934648796` (unchanged since K78, A-386)
  - `sound-order.py` `3acfc5b9d7d98bd10dc719f82147fbf0a35ef487fb32565bfdce6f6f7b2e4195`
- Mic window 08:00–22:00 (A-386): ran 10:50–10:55 PST, inside. Two short tones per run, as specified.
- What is recorded is counted, never kept (A-386): the run files hold sample counts and levels only.

## The runs (verbatim, fetched from `/root/k88/` on the XO-4)

Run 1 sha256 `008fdd7249b7e6fdabdbfeec6bd4f4cb34d132e3db34e0799c13271164d9b979`,
run 2 sha256 `ecaf3df383ae4fcb0fc72bed224165f6e25b892cb8f4eb14e66c03c657cbbc9d` — both match at
both ends; copies on the Pi at `~/xo-logs/k88/`.

### k88-run1.txt

```
A: 24064 samples, not zero: 23588, different values: 5632, breaks: microphone 0, speaker 0
A, tone, channel 0: level_at_tone=225.41 level_beside=0.52 loudest_sample=735
A, tone, channel 1: level_at_tone=5.46 level_beside=0.06 loudest_sample=50
B: 24064 samples, not zero:     0, different values:    1, breaks: microphone 0, speaker 0
C: 24064 samples, not zero: 23811, different values:  789, breaks: microphone 0, speaker 0
D: 24064 samples, not zero: 23672, different values:  789, breaks: microphone 0, speaker 0
D, tone, channel 0: level_at_tone=231.82 level_beside=0.59 loudest_sample=615
D, tone, channel 1: level_at_tone=5.27 level_beside=0.05 loudest_sample=55
microphone works with: A C D
tone heard with: A D
```

### k88-run2.txt

```
A: 24064 samples, not zero: 23353, different values: 1421, breaks: microphone 0, speaker 0
A, tone, channel 0: level_at_tone=233.01 level_beside=0.88 loudest_sample=793
A, tone, channel 1: level_at_tone=5.43 level_beside=0.76 loudest_sample=282
B: 24064 samples, not zero:     0, different values:    1, breaks: microphone 0, speaker 0
C: 24064 samples, not zero: 22904, different values:  889, breaks: microphone 0, speaker 0
D: 24064 samples, not zero: 23362, different values:  717, breaks: microphone 0, speaker 0
D, tone, channel 0: level_at_tone=5.34 level_beside=0.05 loudest_sample=56
D, tone, channel 1: level_at_tone=216.58 level_beside=0.69 loudest_sample=723
microphone works with: A C D
tone heard with: A D
```

## Left on the bench

`/root/k88/` on the XO-4 keeps `hear.py`, `sound-order.py`, `k88-run1.txt`, `k88-run2.txt` (as
`/root/k75/` and `/root/k78/` were left). Lock free; nobody logged in; boot id unchanged.