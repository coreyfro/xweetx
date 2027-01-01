#!/usr/bin/python3
"""Which wire between the XO-4's sound port and its sound chip is dead? On the
XO-4, as root, with hear.py in the same folder and the module i2c-dev loaded:

    chip-clock.py

The chip gets two clocks: its main clock on pin 24, and the bit clock on pin
25. Normally it works with the main clock. It can also make one from the bit
clock by itself. So this records three times, a third of a second each:

    main clock      as always
    bit clock       the chip makes its clock from the bit clock
    main clock      everything as it was

If only the middle one isn't silent, the bit clock, the frame and the data
wires are good, and the main clock never arrives. If all three are exact
zeros, the bit clock, the frame or the data wire is dead, perhaps several.

It makes no noise: the speaker plays silence. What the microphone hears is
counted, never printed, stored or copied. It changes three registers of the
sound chip (0x1a, nothing else on that bus), and puts them back.
"""
import ctypes
import fcntl
import os
import sys
import threading

from hear import CAPTURE, CHANNELS, PLAYBACK, RATE, Stream, alsa

CHIP = 0x1a
NAME = '/sys/bus/i2c/devices/0-001a/name'
POWER, CLOCK, PLL = 0x3b, 0x42, 0x44
PLL_ON = 1 << 1                             # in POWER
FROM_BIT_CLOCK = 0x5000                     # in CLOCK: the PLL, fed by it
TIMES_EIGHT = 0x1690                        # in PLL: 1.536 to 12.288 MHz
I2C_RDWR = 0x0707


class Message(ctypes.Structure):
    _fields_ = [('address', ctypes.c_uint16), ('flags', ctypes.c_uint16),
                ('length', ctypes.c_uint16),
                ('data', ctypes.POINTER(ctypes.c_uint8))]


class Transfer(ctypes.Structure):
    _fields_ = [('messages', ctypes.POINTER(Message)),
                ('count', ctypes.c_uint32)]


class Chip:
    def __init__(self):
        self.bus = os.open('/dev/i2c-0', os.O_RDWR)

    def transfer(self, *parts):
        """Each part: (1 to read or 0 to write, the bytes)"""
        messages = (Message * len(parts))(*[
            Message(CHIP, flag, len(data), data) for flag, data in parts])
        fcntl.ioctl(self.bus, I2C_RDWR, Transfer(messages, len(parts)))

    def read(self, register):
        answer = (ctypes.c_uint8 * 2)()
        self.transfer((0, (ctypes.c_uint8 * 1)(register)), (1, answer))
        return answer[0] << 8 | answer[1]

    def write(self, register, value):
        self.transfer((0, (ctypes.c_uint8 * 3)(register, value >> 8,
                                               value & 0xff)))


def count(title, microphone):
    microphone.read(RATE // 10)             # from before the change
    samples = microphone.read(RATE // 3)
    print('%-11s %5d samples, not zero: %d' % (
        title, len(samples), len(samples) - samples.count(0)), flush=True)
    return len(samples) > RATE // 3 and len(samples) - samples.count(0)


def main():
    with open(NAME) as name:
        if '5631' not in name.read():
            sys.exit('this is not the XO-4\'s sound chip')
    chip = Chip()
    speaker, microphone = (Stream('plughw:0,0', PLAYBACK),
                           Stream('plughw:0,0', CAPTURE))
    speaker.settings()
    microphone.settings()
    microphone.start()
    silence = bytes(RATE * 3 * 2 * CHANNELS)
    threading.Thread(target=speaker.write, args=(silence,),
                     daemon=True).start()

    first = count('main clock', microphone)
    before = {register: chip.read(register)
              for register in (POWER, CLOCK, PLL)}
    print('registers before:', ' '.join(
        '%02x=%04x' % item for item in before.items()))
    try:
        chip.write(PLL, TIMES_EIGHT)
        chip.write(POWER, before[POWER] | PLL_ON)
        chip.write(CLOCK, FROM_BIT_CLOCK)
        print('registers now:   ', ' '.join(
            '%02x=%04x' % (register, chip.read(register))
            for register in before))
        second = count('bit clock', microphone)
    finally:
        for register in CLOCK, POWER, PLL:
            chip.write(register, before[register])
    third = count('main clock', microphone)
    print('registers after: ', ' '.join(
        '%02x=%04x' % (register, chip.read(register)) for register in before))
    alsa.snd_pcm_close(microphone.pcm)

    if first or third:
        print('answer: the microphone works with the main clock')
    elif second:
        print('answer: the main clock (pin 24) does not arrive')
    else:
        print('answer: not (only) the main clock: bit clock, frame or data')


if __name__ == '__main__':
    main()
