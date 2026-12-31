#!/usr/bin/python3
"""Looks at the XO-4's sound port while the test tone plays. Reads only.
On the XO-4, as root, both at the same moment:

    hear.py & sound-look.py

It waits until the speaker and the microphone run, and only then reads: a part
of the chip that is switched off must not be touched, reading it stops the
machine. It never reads the port's two data registers (that would take sound
away) or the microphone's buffer (what the microphone hears is hear.py's
business only).

"original" is what OLPC's own system had in the same place, or writes there.
"""
import mmap
import os
import struct
import sys
import time

STATUS = '/proc/asound/card0/pcm0%s/sub0/status'
WAIT = 15                                   # seconds until both have to run

PINS = 0xd401e000                           # GPIO 0 is at +0x54
POWER = 0xd4282000
ENGINE = 0xc0ffd800                         # moves the samples
PORT = 0xc0ffdc00                           # sends and receives them
BUFFERS = range(0xd1030000, 0xd1050000)     # the sound memory

# address, name, value in the original (None: not known)
PIN_TABLE = [
    (PINS + 0x54 + 4 * 24, 'pin 24 clock for the sound chip', 0x145),
    (PINS + 0x54 + 4 * 25, 'pin 25 bit clock', 0x141),
    (PINS + 0x54 + 4 * 26, 'pin 26 frame', 0x041),
    (PINS + 0x54 + 4 * 27, 'pin 27 to the sound chip', 0x141),
    (PINS + 0x54 + 4 * 28, 'pin 28 from the sound chip', 0x0c1),
]
WHILE_RUNNING = [
    (POWER + 0x10c, 'power: sound clock and switch', 0x700),
    (POWER + 0x164, 'power: bus clocks', 0x00f),
    (POWER + 0x240, 'power: core and memory', 0x00f),
    (ENGINE + 0x10, 'engine: play from', None),
    (ENGINE + 0x20, 'engine: play to', 0x080),
    (ENGINE + 0x40, 'engine: play control', None),
    (ENGINE + 0x70, 'engine: play descriptor', None),
    (ENGINE + 0x14, 'engine: record from', 0x080),
    (ENGINE + 0x24, 'engine: record to', None),
    (ENGINE + 0x44, 'engine: record control', None),
    (ENGINE + 0x74, 'engine: record descriptor', None),
    (PORT + 0x08, 'port: record format', 0x000801a5),
    (PORT + 0x0c, 'port: record frame, on', 0x01f503f1),
    (PORT + 0x10, 'port: record limit', 0),
    (PORT + 0x20, 'port: record queue', None),
    (PORT + 0x34, 'port: clock dividers', 0x00000903),
    (PORT + 0x38, 'port: PLL 0', 0xa00da191),
    (PORT + 0x3c, 'port: PLL 1', 0x30010801),
    (PORT + 0x88, 'port: play format', 0x000801a5),
    (PORT + 0x8c, 'port: play frame, on', 0x01f103f1),
    (PORT + 0x90, 'port: play limit', 1),
    (PORT + 0xa0, 'port: play queue', None),
]


class Memory:
    def __init__(self, path='/dev/mem'):
        self.fd = os.open(path, os.O_RDONLY | os.O_SYNC)
        self.pages = {}

    def word(self, address):
        page = address & ~0xfff
        if page not in self.pages:
            self.pages[page] = memoryview(mmap.mmap(
                self.fd, 0x1000, prot=mmap.PROT_READ, offset=page)).cast('I')
        return self.pages[page][(address & 0xfff) // 4]


def running():
    for direction in 'pc':
        with open(STATUS % direction) as status:
            if 'state: RUNNING' not in status.read():
                return False
    return True


def show(table, values):
    for (address, name, original), value in zip(table, values):
        note = ''
        if original is not None:
            # bit 31 of the frame registers only means "write this"
            same = (value ^ original) & 0x7fffffff == 0
            note = 'original %08x%s' % (
                original, '' if same else '   <-- different')
        print('%08x  %-32s %08x  %s' % (address, name, value, note),
              flush=True)


def main():
    memory = Memory()
    print('# pins, always on', flush=True)
    show(PIN_TABLE, [memory.word(row[0]) for row in PIN_TABLE])

    until = time.monotonic() + WAIT
    while not running():
        if time.monotonic() > until:
            sys.exit('the two streams did not both run: nothing more read')
        time.sleep(0.02)
    time.sleep(0.5)
    if not running():
        sys.exit('a stream has stopped: nothing more read')

    values = [memory.word(row[0]) for row in WHILE_RUNNING]
    play_from = values[[row[0] for row in WHILE_RUNNING].index(ENGINE + 0x10)]
    loudest = None
    if play_from in BUFFERS:
        start = play_from & ~0xfff
        samples = struct.unpack('<2048h', b''.join(
            struct.pack('<I', memory.word(start + i))
            for i in range(0, 0x1000, 4)))
        loudest = max(abs(sample) for sample in samples)
    still = running()

    print('# while the tone plays', flush=True)
    show(WHILE_RUNNING, values)
    print('loudest sample where the engine plays from: %s' % (
        'not in the sound memory!' if loudest is None else loudest))
    print('streams still running after the look: %s' % (
        'yes' if still else 'NO, the values may be wrong'))


if __name__ == '__main__':
    main()
