# How the original XO-4 system plays and records sound (2026-12-30, desk)

The owner's idea: read how the original does it. Nobody touched the machine's own storage for this: OLPC's kernel
source is public (`dev.laptop.org/git/olpc-kernel`, branch `arm-3.5`), and so is the original system (`32023o4.zd`).

Files read: `sound/soc/pxa/mmp-sspa.c` (the port), `mmp-pcm.c` (the buffers), `olpc-xo-1-75.c` (the board),
`drivers/dma/mmp_tdma.c` (the transfer engine), `sound/soc/codecs/rt5631.c` (the sound chip), and their history.

I did not check that the source of the branch's last day is exactly what `32023o4` was built from.

## What is different

| | Original (3.5, works) | Ours (6.18) | Weight |
|---|---|---|---|
| Size of a word on the wire, 16-bit sound | **32 bits**, 64 clocks in a frame | 16 bits, 32 clocks in a frame | **high** |
| Phases | one, with both channels | two, one channel in each | goes with the line above |
| Address of the port for the transfer engine | **0x80 for both directions** (a slip in the C code) | 0x00/0x80, full address with 0014 | speaks against 0014 |
| Receiver on | already in `hw_params()` when recording | when the stream starts, after the transfer engine | small in `hear.py` (the player has it on already); matters for recording alone |
| Buffers in the audio memory | each starts on an 8 KB boundary | each starts on a 4 KB boundary | crackling in recordings, not silence |

The same in both: sound chip follows the port's clock, I2S, 256 clocks per sample for the chip, transfers of
4 bytes, packed samples, FIFO limits 1 and 0.

## The strongest line

Commit `e2d16b1888f6` (2013-01-07), "Revert a change that had used SSPA_CTL_16_BITS instead of SSPA_CTL_32_BITS":

> It turns out the comment in the next block of code indicates that this doubling was done on purpose, and because of
> the previous change, recording stopped working correctly. This commit fixes 16 bit recording.

Linux today does what that change did. `patches/linux-xo4/0015` does it the original's way, only on the XO-4's chip.

## The address (0014) is probably not it

The original computes it like this:

    dma_data->dev_addr = sspa->phys_base + (playback) ? SSPA_TXD : SSPA_RXD;

`+` binds before `?`, so the result is always `SSPA_TXD`, 0x80, never the real address. That kernel plays and records.
So the MMP3 seems to ignore the address, as the comment in Linux says. 0014 does no harm; K63 shows whether it helps.

## For later, when there is sound

- 8 KB boundaries: commit `a2200ace4655` ("popping in the recorded audio stream").
- Recording alone: receiver on before the transfer engine, commit `b5d740658462` ("Make recording work").
- 24-bit sound never worked in the original either (`38b7d1046d64`).

## Tried on the real XO-4, the same evening

- K63 (0014, the address): still exact zeros. As the original's source suggested.
- K64 (0015, words of 32 bits): the bit clock really is 3,072,000 now, and still exact zeros. So this was not the cause
  either, or not the only one. 0015 stays: it is what works in the original.

## Ruled out since, on the desk

- The reset pin of the sound chip (GPIO 8): "Reset is unconnected on current boards" (Open Firmware, `sound.fth`).
- The PLL: tone and recording take the right time, so the port's clock is right.
- The sound chip's registers: complete, and the same as after the firmware's own setup in everything that matters.

## Not looked at yet: K65

- **The pins.** The port makes its own clock, so the timing is right even if not one pin is connected to it. We know the
  original's values of the pins (our own recon of 2026-11), but nobody has read ours.
- The sound switch in the power unit: the original ends with 0x700, ours probably with 0x712.
- Whether the tone is really in the memory that the transfer engine reads.

`tools/xo4-lab/sound-look.py` prints all of it, beside the original's values.

## K66, the same evening: what the look showed

- All five pins: the original's values. The port's formats, frames and clock switches too.
- The tone is in the memory that the transfer engine plays from (loudest sample 11000).
- The three power switches could not be judged: `sound-look.py` read them at the wrong address (architect's mistake).

So everything we can set on the processor's side looks right. Open: whether the wires really move, and whether the
sound chip holds what Linux thinks it holds. All chip registers so far were Linux's own notes. K68 asks both.

## K68, 21:47 PST

- The sound chip holds exactly what Linux's notes say: 50 of 50 registers.
- Its own playback fed into its recorder, without the microphone: still exact zeros. So speaker and microphone are not
  the reason.
- The five pins read "never high". That may only mean that the register doesn't show pins in a special function:
  `original-sound.py` asks the same under the original system, where sound works.
- The power switch: 0x712, the original 0x700. The two extra bits (1 and 4) come from the clock gate of the MMP2.
  `patches/linux-xo4/0016` leaves them alone; K69 tries it.

## K69, 12-31: the power switch is the original's now, and still no tone

- 0x10c reads 0x700 (patch 0016). So this was not it either.
- **The PLL is not a lead**, although two registers differ. The original's header (`regs-sspa.h`) names the bits: 31
  of PLL 0 and 30:29 of PLL 1 belong to the input divider, 28:25 to the feedback divider. Same fraction, same output
  settings, same 26 MHz in. The original's driver writes 6 and 34, we write the firmware's 3 and 1. The firmware plays
  its start chime with that. Our "locked" bit (16) is set, and the tone takes the right time.
- "Engine: play to" differs because of 0014; the engine ignores it. Its control words are the original's.
- Left: do the wires move? "0 % high" is worth something only if the register can show such pins at all. K73 asks
  that, with the pins of the serial cable and the Wi-Fi beside them.

## K73 and K74 (2026-12-31): where the recording's zeros come from

- **K73:** the register for pin levels can't show pins that belong to a part of the chip,
  so "never high" proves nothing. Read during the recording, the sound chip's recorder is on
  (`3a` = `9fe0`, `3b` = `fc3c`).
- **K74:** a pattern in the recording buffer is overwritten with zeros, 2048 of 2048, twice. The
  transfer engine works, and the port runs: it takes in zeros.
- **Left over:** the main clock to the chip (pin 24), the bit clock (25), the frame (26), the data
  wire from the chip (28). Pin 24's job 5 is the same as in the firmware.
- **Next, K75:** `chip-clock.py` lets the chip make its clock from the bit clock. That needs no pin
  24, and tells it from the other three.
- **Nobody has listened yet.** All of this is about recording. The speaker may work.

## The owner's question (2026-12-31): can it only play or record?

The hardware does both at once: the firmware's self-test (`out-in` in `sound.fth`) plays and records
together. But both directions share the frame signal, and the author noted: with only the
recording side on, the frame comes out; switching the playing side on turns it off again, until
that is enabled too. **All our recording tests had the speaker open.** K78 tries the
microphone alone. Any sound that isn't zero is enough; a test tone isn't needed for it.
