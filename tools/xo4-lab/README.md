# xo4-lab: finding things out on the real XO-4

Small tools for K52 to K58. All of them check that they run on an XO-4 with our system.

| Tool | Runs on | What for |
|---|---|---|
| `deadman.py` | XO-4 | the chip's watchdog as a safety net: a frozen machine restarts by itself after four minutes. First `measure`, then `once 60`, then `hold` |
| `restart.sh` | XO-4, through `ssh … sh -s <` | restart with any of our kernels |
| `try-kernel.sh` | XO-4 | starts a new kernel straight from memory, watchdog armed. The stick keeps the old one: if the new one freezes, the old one is back after four minutes |
| `probe.c` | XO-4, built on smarty | processor clock, memory and screen speed, one minute |
| `hear.py` | XO-4 | plays a tone and listens for it with the built-in microphone. The owner allowed exactly this (12-29); nothing is recorded to a file |
| `registers.py` | XO-4 | the chip's clock, power and pin settings, reading only, with the net armed |
| `xo4-hands` | XO-4, the owner in Terminal | ten minutes that need fingers: keyboard delay, touch, buttons, lid, sound, charger |

`deadman.py` is the only thing that may write to `/dev/mem`.

Tried on 2026-12-29: the logic of `deadman.py`, `hear.py` and `xo4-hands` with stand-ins for the hardware, `probe.c` compiled for ARM and run on a PC. None of them on a real XO-4 yet.
