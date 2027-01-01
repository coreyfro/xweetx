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

It also asks two questions that the settings can't answer:
- What does the sound chip itself hold? Linux normally shows its own notes about
  the chip. For a moment we make it ask the chip (debugfs, "cache_bypass").
- Do the wires move? The level of the five pins, read thousands of times: only
  how often it was high, and how often it changed. Can that place show pins at
  all that belong to a part of the chip? The other pins with such a job tell:
  the serial cable's and the Wi-Fi's (37 to 42, 51, 52) rest high. If even they
  always read low, "0 %" says nothing about the sound wires.
"""
import mmap
import os
import struct
import sys
import time

STATUS = '/proc/asound/card0/pcm0%s/sub0/status'
WAIT = 15                                   # seconds until both have to run

PINS = 0xd401e000                           # GPIO 0 is at +0x54
POWER = 0xd4282800
LEVELS = 0xd4019000                         # GPIO 0 to 31, one bit each
MORE_LEVELS = LEVELS + 4                    # GPIO 32 to 63
ENGINE = 0xc0ffd800                         # moves the samples
PORT = 0xc0ffdc00                           # sends and receives them
CHIP = '/sys/kernel/debug/regmap/0-001a/'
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


def notes_and_chip():
    """The sound chip's registers: Linux's notes, and the chip's own."""
    def registers():
        with open(CHIP + 'registers') as lines:
            return dict(line.strip().split(': ') for line in lines)

    def ask_chip(answer):
        with open(CHIP + 'cache_bypass', 'w') as switch:
            switch.write(answer)

    notes = registers()
    ask_chip('Y')
    try:
        return notes, registers()
    finally:
        ask_chip('N')


def look_at_wires(memory):
    """The jobs and levels of pins 0 to 58. Quick: the tone is short."""
    jobs = [memory.word(PINS + 0x54 + 4 * pin) & 7 for pin in range(59)]
    return (jobs, [memory.word(LEVELS) for _ in range(20000)],
            [memory.word(MORE_LEVELS) for _ in range(20000)])


def wires(jobs, low, high):
    """pin -> (its job, share of the time high, share of looks with a change)

    Job 0 is an ordinary pin; any other number: it belongs to a part of the
    chip."""
    found = {}
    for pin, job in enumerate(jobs):
        levels = [look >> pin % 32 & 1 for look in (low, high)[pin // 32]]
        changes = sum(a != b for a, b in zip(levels, levels[1:]))
        found[pin] = (job, sum(levels) / len(levels), changes / len(levels))
    return found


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
    if not os.path.exists(CHIP):
        sys.exit('no %s: mount -t debugfs none /sys/kernel/debug' % CHIP)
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
    looks = look_at_wires(memory)
    still = running()
    notes, chip = notes_and_chip()
    levels = wires(*looks)

    print('# while the tone plays', flush=True)
    show(WHILE_RUNNING, values)
    print('loudest sample where the engine plays from: %s' % (
        'not in the sound memory!' if loudest is None else loudest))

    print('# the wires')
    for address, name, _ in PIN_TABLE:
        pin = (address - PINS - 0x54) // 4
        print('%-32s high %3.0f %%, changes %3.0f %%' % (
            name, 100 * levels[pin][1], 100 * levels[pin][2]))
    print('# all other pins that belong to a part of the chip')
    for pin, (job, high, changes) in sorted(levels.items()):
        if job and pin not in range(24, 29):
            print('pin %2d job %d  high %3.0f %%, changes %3.0f %%' % (
                pin, job, 100 * high, 100 * changes))
    print("# the sound chip: register, Linux's note, the chip itself")
    for register in sorted(notes):
        same = notes[register] == chip.get(register)
        print('%s %s %s%s' % (register, notes[register], chip.get(register),
                              '' if same else '   <-- different'))
    print('streams still running after looking at the wires: %s' % (
        'yes' if still else 'NO, the values may be wrong'))


if __name__ == '__main__':
    main()
