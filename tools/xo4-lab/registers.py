#!/usr/bin/python3
"""Print the XO-4's clock, power and pin registers. Reads only. As root.

Run it with the watchdog armed (deadman.py hold): reading a part of the chip
that is switched off can stop the processor. The areas below are always on.
Compare two outputs with diff: the numbers say what the firmware set up and
what our Linux changed.
"""
import mmap
import os

AREAS = (
    ('main power unit: PLLs, clock dividers', 0xd4050000, 0x0000, 0x0060),
    ('main power unit: clock switches', 0xd4050000, 0x1000, 0x1060),
    ('clocks of the slow devices', 0xd4015000, 0x0000, 0x0090),
    ('application power unit: CPU, memory, SD, USB, screen', 0xd4282000,
     0x0800, 0x0c00),
    ('pins: function, pull, strength', 0xd401e000, 0x0000, 0x02c0),
)

fd = os.open('/dev/mem', os.O_RDONLY | os.O_SYNC)
for title, page, first, end in AREAS:
    print('# ' + title, flush=True)
    memory = mmap.mmap(fd, 0x2000, prot=mmap.PROT_READ, offset=page)
    words = memoryview(memory).cast('I')        # 32 bits at a time
    for offset in range(first, end, 4):
        print('%08x %08x' % (page + offset, words[offset // 4]), flush=True)
