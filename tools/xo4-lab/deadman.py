#!/usr/bin/python3
"""The XO-4's own watchdog as a safety net. Runs on the XO-4, as root.

    deadman.py measure        how fast does it count? Cannot restart anything.
    deadman.py once 60        restart the machine in 60 seconds, for certain
    deadman.py hold [HOST]    restart it only if it freezes (or HOST has not
                              answered a ping for 15 minutes). Ctrl+C or a
                              normal kill switches the watchdog off again.
    deadman.py off            switch it off

The watchdog is a counter in the processor. When it reaches a limit, the chip
restarts, whatever Linux is doing. "hold" sets it back every 20 seconds; a
frozen machine can't do that any more.

Register numbers: OLPC's firmware, cpu/arm/mmp2/watchdog.fth.
"""
import ctypes
import mmap
import os
import signal
import subprocess
import sys
import time

POWER_UNIT = 0xd4050000         # switches the watchdog's clock
CLOCK_ON = 0x1020
CLOCK_CONTROL = 0x0200
WATCHDOG = 0xd4080000
ENABLE = 0x64                   # bit 0: count, bit 1: restart at the limit
LIMIT = 0x68
COUNTER = 0x6c
SET_BACK = 0x98
KEY_1, KEY_2 = 0x9c, 0xa0       # both needed before every write

LONGEST = 240                   # seconds


class Registers:
    def __init__(self, address, size=0x2000):
        fd = os.open('/dev/mem', os.O_RDWR | os.O_SYNC)
        self.memory = mmap.mmap(fd, size, offset=address)
        os.close(fd)

    def cell(self, offset):
        return ctypes.c_uint32.from_buffer(self.memory, offset)

    def read(self, offset):
        return self.cell(offset).value

    def write(self, offset, value):
        self.cell(offset).value = value


class Watchdog:
    def __init__(self):
        self.power = Registers(POWER_UNIT)
        self.regs = Registers(WATCHDOG, 0x1000)

    def write(self, offset, value):
        self.regs.write(KEY_1, 0xbaba)
        self.regs.write(KEY_2, 0xeb10)
        self.regs.write(offset, value)

    def clock_on(self):
        self.power.write(CLOCK_ON, self.power.read(CLOCK_ON) | 0x10)
        control = self.power.read(CLOCK_CONTROL)
        self.power.write(CLOCK_CONTROL, control | 0x7)
        self.power.write(CLOCK_CONTROL, (control | 0x3) & ~0x4)

    def off(self):
        self.write(ENABLE, 0)

    def measure(self):
        """Return (ticks per second, highest possible limit)."""
        self.clock_on()
        self.off()
        self.write(LIMIT, 0xffffffff)
        highest = self.regs.read(LIMIT)
        self.write(ENABLE, 1)           # count only, no restart
        self.write(SET_BACK, 1)
        time.sleep(0.2)                 # it goes back a tick later, not at once
        start, first = time.monotonic(), self.regs.read(COUNTER)
        time.sleep(2)
        ticks = self.regs.read(COUNTER) - first
        rate = ticks / (time.monotonic() - start)
        self.off()
        return rate, highest

    def arm(self, seconds):
        rate, highest = self.measure()
        if rate < 1:
            sys.exit('the counter does not count: %.2f per second' % rate)
        seconds = min(seconds, int(highest / rate))
        self.write(LIMIT, int(seconds * rate))
        self.write(ENABLE, 3)
        self.write(SET_BACK, 1)
        return seconds


def check_machine():
    with open('/proc/device-tree/compatible') as f:
        machine = f.read()
    with open('/proc/cmdline') as f:
        ours = 'PARTUUID=4f4c5043-03' in f.read()
    if 'olpc,xo-4' not in machine or not ours:
        sys.exit('this is not an XO-4 with our system')


def answers(host):
    return subprocess.call(['ping', '-c', '1', '-W', '5', host],
                           stdout=subprocess.DEVNULL) == 0


def hold(dog, host):
    limit = dog.arm(LONGEST)
    if limit < 60:
        dog.off()
        sys.exit('the longest limit is only %d seconds' % limit)

    def stop(*_):
        dog.off()
        sys.exit('watchdog off')

    signal.signal(signal.SIGTERM, stop)
    signal.signal(signal.SIGINT, stop)
    print('armed: restart after %d seconds without a sign of life' % limit,
          flush=True)
    last_answer = time.monotonic()
    while True:
        if not host or answers(host):
            last_answer = time.monotonic()
        if time.monotonic() - last_answer < 15 * 60:
            dog.write(SET_BACK, 1)
        time.sleep(20)


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    check_machine()
    dog = Watchdog()
    command = sys.argv[1]
    if command == 'measure':
        rate, highest = dog.measure()
        print('ticks per second: %.1f   highest limit: 0x%x   longest: %s' % (
            rate, highest,
            '%d s' % (highest / rate) if rate >= 1 else 'does not count'))
    elif command == 'once':
        os.sync()
        seconds = dog.arm(int(sys.argv[2]))
        print('restart in %d seconds' % seconds, flush=True)
    elif command == 'hold':
        hold(dog, sys.argv[2] if len(sys.argv) > 2 else None)
    elif command == 'off':
        dog.off()
        print('watchdog off')
    else:
        sys.exit(__doc__)


if __name__ == '__main__':
    main()
