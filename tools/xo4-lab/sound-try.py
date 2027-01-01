#!/usr/bin/python3
"""What does the XO-4's microphone need when it records alone? (K89)
On the XO-4, as root, with hear.py in the same folder, 8:00 to 22:00 only,
under the lab kernel with sound-try.patch:

    sound-try.py

K88 showed: the microphone wakes up when it gets its settings while the clock
runs. Two settings can be the reason, and the lab kernel can write each of
them again, with the clock on, before the recorder is switched on:

  0  as always                                        (expected: silence)
  4  only start the clock earlier
  1  clock, and the receive settings of the port
  2  clock, and the clock setting of the sound chip
  3  clock, and both

For each it records a quarter of a second, alone, twice. It makes no noise;
what is recorded is counted, never printed or kept. Ten seconds in all.
"""
import glob
import sys
import time

from hear import CAPTURE, RATE, Stream, alsa

DEVICE = sys.argv[1] if len(sys.argv) > 1 else 'plughw:0,0'


def record():
    mic = Stream(DEVICE, CAPTURE)
    mic.settings()
    mic.start()
    samples = mic.read(RATE // 4)
    alsa.snd_pcm_close(mic.pcm)
    return samples, mic.breaks


def main():
    switches = glob.glob('/sys/module/*/parameters/xo4_sound_try')
    if not switches:
        sys.exit('sound-try: this is not the lab kernel')
    works = []
    try:
        for value in '04123':
            with open(switches[0], 'w') as switch:
                switch.write(value)
            good = 0
            for turn in range(2):
                time.sleep(0.5)
                samples, breaks = record()
                good += len(set(samples)) > 2
                print('%s: %5d samples, not zero: %5d, different values: %4d,'
                      ' breaks: %d' % (value, len(samples),
                                       len(samples) - samples.count(0),
                                       len(set(samples)), breaks), flush=True)
            if good == 2:
                works.append(value)
    finally:
        with open(switches[0], 'w') as switch:
            switch.write('0')
    print('microphone alone works with: ' + (' '.join(works) or 'none'))


if __name__ == '__main__':
    main()
