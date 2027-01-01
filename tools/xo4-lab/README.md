# xo4-lab: finding things out on the real XO-4

Small tools for K52 to K58. All of them check that they run on an XO-4 with our system.

| Tool | Runs on | What for |
|---|---|---|
| `restart.sh` | XO-4, through `ssh … sh -s <` | restart with any of our kernels |
| `restarts.py` | the Pi | K54: twenty restarts, one line each. Needs `homewatch` on the XO-4 as `/etc/init.d/S05homewatch` for "home s" |
| `night.py` | the Pi | K57: a night of activities, Wi-Fi and reading, one line a minute, kept on the Pi |
| `try-kernel.sh` | XO-4 | starts a new kernel straight from memory. The stick keeps the old one: if the new one freezes, switch the machine off and on, and the old one is back |
| `rescue.sh` | XO-4 | the safety net: a second kernel waits in memory. When the first one crashes, or a processor hangs, it saves the last words to `/home/crash/` and restarts the machine. No help when the whole chip stands still |
| `probe.c` | XO-4, built on smarty | processor clock, memory and screen speed, one minute |
| `hear.py` | XO-4 | plays a tone and listens for it with the built-in microphone. The owner allowed exactly this (12-29); nothing is recorded to a file |
| `sound-look.py` | XO-4 | run beside `hear.py`: the sound port's pins, power, transfer engine and format while the tone plays, next to what OLPC's own system has there; reading only |
| `original-sound.py` | XO-4 under the **original** system, by the owner | plays a tone and reads the same places there; for comparing with `sound-look.py`; reading only |
| `record-ways.py` | XO-4 | does the microphone work alone, without the speaker? Records in three ways and counts what isn't zero; no noise, nothing kept |
| `sound-order.py` | XO-4 | what wakes the microphone (K78), and does it hear the speaker then? Four orders of starting, two short tones, one minute; counts only, nothing kept |
| `sound-try.py`, `sound-try.patch` | XO-4 with a lab kernel | what does the microphone need when it records alone? Goes through a switch in the kernel; ten seconds, no noise, counts only |
| `record-writes.py` | XO-4 | is anything written into the recording buffer? Fills it with a pattern, records a tenth of a second, counts pattern, zeros, other; no noise, nothing kept |
| `chip-clock.py` | XO-4 | does the sound chip's main clock arrive? Records three times, with the chip's clock made from the bit clock in the middle; counts only, no noise, nothing kept |
| `sound-wires.py`, `sound-wires/` | XO-4 | are the wires from the sound chip alive? A module that lets the chip make the clocks for 20 ms and reads the pins as ordinary inputs; refuses if anything isn't as expected, puts everything back |
| `registers.py` | XO-4 | the chip's clock, power and pin settings, reading only; with the owner at home, a wrong address can freeze it |
| `finger` | XO-4, real or virtual | a pretend touchscreen with the same properties as the real one; taps once at a place (D125) |
| `xo4-hands` | XO-4, the owner in Terminal | ten minutes that need fingers: keyboard delay, touch, buttons, lid, sound, charger |

**The chip's watchdog can't be used.** Tried once, 2026-12-29: the XO-4 went down at the right second and never came back; somebody had to switch it off and on.
OLPC's firmware says why (`cpu/arm/mmp3/thermal.fth`): "WDT reset causes SoC hang, per errata 472630". Only the power chip (EC) restarts this machine properly: `restart.sh`, or `reboot`.
So nothing may write to `/dev/mem`, and what can freeze the machine is done while somebody is there.

Tried on 2026-12-29 only with stand-ins for the hardware: the logic of `hear.py`, `xo4-hands`, `restarts.py` and `night.py`; `probe.c` was compiled for ARM and run on a PC. `probe.c` and `restart.sh` have run on the real XO-4 since.
