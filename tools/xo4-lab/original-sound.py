#!/usr/bin/python
"""How does the original system set up the XO-4's sound while it plays?
For the owner, on the original OLPC system, as root, from a USB stick:

    python original-sound.py

It plays a tone for eight seconds. You should hear it: that alone
is worth knowing. Meanwhile it reads the settings of the pins, the power, the
sound port and the sound chip, and how often the five wires are high. It only
reads, never records, and changes nothing but the volume you set yourself.

The numbers go to the screen and into original-sound.txt beside this file.
Compare them with those of sound-look.py. Works with Python 2.7 and 3.
"""
from __future__ import print_function

import array
import ctypes
import glob
import math
import mmap
import os
import subprocess
import sys
import time
import wave

HERE = os.path.dirname(os.path.abspath(__file__))
TONE = '/tmp/tone.wav'
RATE, SECONDS = 48000, 8
STATUS = '/proc/asound/card0/pcm0p/sub0/status'
LEVELS = 0xd4019000                         # GPIO 0 to 31, one bit each

ALWAYS_ON = [
    (0xd401e0b4, 'pin 24 clock for the sound chip'),
    (0xd401e0b8, 'pin 25 bit clock'),
    (0xd401e0bc, 'pin 26 frame'),
    (0xd401e0c0, 'pin 27 to the sound chip'),
    (0xd401e0c4, 'pin 28 from the sound chip'),
    (0xd428290c, 'power: sound clock and switch'),
    (0xd4282964, 'power: bus clocks'),
    (0xd4282a40, 'power: core and memory'),
]
# Only while the tone plays: reading them without power stops the machine.
# The same places that sound-look.py has read on the real XO-4 without harm.
ENGINE, PORT = 0xc0ffd800, 0xc0ffdc00
WHILE_PLAYING = [
    (ENGINE + 0x10, 'engine: play from'),
    (ENGINE + 0x20, 'engine: play to'),
    (ENGINE + 0x40, 'engine: play control'),
    (ENGINE + 0x70, 'engine: play descriptor'),
    (ENGINE + 0x14, 'engine: record from'),
    (ENGINE + 0x24, 'engine: record to'),
    (ENGINE + 0x44, 'engine: record control'),
    (PORT + 0x08, 'port: record format'),
    (PORT + 0x0c, 'port: record frame, on'),
    (PORT + 0x10, 'port: record limit'),
    (PORT + 0x20, 'port: record queue'),
    (PORT + 0x34, 'port: clock dividers'),
    (PORT + 0x38, 'port: PLL 0'),
    (PORT + 0x3c, 'port: PLL 1'),
    (PORT + 0x88, 'port: play format'),
    (PORT + 0x8c, 'port: play frame, on'),
    (PORT + 0x90, 'port: play limit'),
    (PORT + 0xa0, 'port: play queue'),
]

report = open(os.path.join(HERE, 'original-sound.txt'), 'w')


def say(text):
    print(text)
    report.write(text + '\n')
    for stream in sys.stdout, report:
        stream.flush()
    os.fsync(report.fileno())


class Memory(object):
    def __init__(self):
        # Python 2 can only do whole 32-bit reads on a writable mapping
        self.fd = os.open('/dev/mem', os.O_RDWR | os.O_SYNC)
        self.pages = {}

    def word(self, address):
        page = address & ~0xfff
        if page not in self.pages:
            area = mmap.mmap(self.fd, 0x1000, mmap.MAP_SHARED,
                             mmap.PROT_READ | mmap.PROT_WRITE, offset=page)
            self.pages[page] = (ctypes.c_uint32 * 1024).from_buffer(area)
        return self.pages[page][(address & 0xfff) // 4]


def make_tone():
    samples = array.array('h')
    for i in range(RATE):
        value = int(8000 * math.sin(2 * math.pi * 1000 * i / RATE))
        samples.extend([value, value])
    sound = wave.open(TONE, 'wb')
    sound.setnchannels(2)
    sound.setsampwidth(2)
    sound.setframerate(RATE)
    data = samples.tobytes() if hasattr(samples, 'tobytes') \
        else samples.tostring()
    for _ in range(SECONDS):
        sound.writeframes(data)
    sound.close()


def playing():
    try:
        with open(STATUS) as status:
            return 'state: RUNNING' in status.read()
    except IOError:
        return False


def main():
    if not os.path.isdir('/sys/kernel/debug/regmap'):
        subprocess.call(['mount', '-t', 'debugfs', 'none',
                         '/sys/kernel/debug'])
    make_tone()
    memory = Memory()
    player = subprocess.Popen(['aplay', '-q', '-D', 'plughw:0,0', TONE])
    try:
        until = time.time() + 5
        while not playing():
            if time.time() > until or player.poll() is not None:
                say('The tone did not start. Nothing was read.')
                return
            time.sleep(0.05)
        time.sleep(1)

        for title, table in (('# pins and power', ALWAYS_ON),
                             ('# engine and port', WHILE_PLAYING)):
            say(title)
            for address, name in table:
                if not playing():
                    say('The tone ended too early. I stopped reading.')
                    return
                say('%08x %08x  %s' % (address, memory.word(address), name))

        say('# the wires')
        looks = [memory.word(LEVELS) for _ in range(20000)]
        for pin in range(24, 29):
            levels = [look >> pin & 1 for look in looks]
            changes = sum(a != b for a, b in zip(levels, levels[1:]))
            say('pin %d: high %d %%, changes %d %%' % (
                pin, 100 * sum(levels) // len(levels),
                100 * changes // len(levels)))

        for name in glob.glob('/sys/kernel/debug/regmap/*-001a/registers'):
            say("# the sound chip, Linux's notes")
            with open(name) as registers:
                say(registers.read().rstrip())
        say('Still playing at the end: %s' % ('yes' if playing() else 'NO'))
    finally:
        player.wait()
    say('Done. Did you hear the tone?')


if __name__ == '__main__':
    main()
