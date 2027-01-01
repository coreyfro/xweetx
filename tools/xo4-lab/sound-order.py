#!/usr/bin/python3
"""Why does the XO-4's microphone only work when the speaker runs already
(K78), and is the speaker itself heard then? On the XO-4, as root, with
hear.py in the same folder, 8:00 to 22:00 only (there are two short tones):

    sound-order.py

Two things happen when a program starts to record: Linux switches the
recorder in the sound chip on and gives the port its settings, and then it
starts the clock. If the clock runs already, for the speaker, both happen
with the clock on. Which of them matters? Four orders tell:

  A  speaker running; then microphone: settings, start          (K78: works)
  B  both get their settings; speaker starts; microphone starts
     (chip switched on and port set without the clock)
  C  like B, but the microphone gets its settings once more while the
     speaker runs (chip switched on without the clock, port set with it)
  D  microphone starts alone, then the speaker; then the microphone is
     closed and opened again (now the speaker's part of the chip, too, was
     switched on with the clock running)

With A and with D it also plays a tone for a second and a half, and looks for
it as hear.py does. What is recorded is counted, never printed or kept.

Linux leaves the chip on for five seconds after the speaker is closed, so
there are six quiet seconds before each order. All of it: one minute.
"""
import array
import math
import os
import sys
import threading
import time

from hear import (BESIDE, CAPTURE, CHANNELS, PLAYBACK, RATE, TONE, Stream,
                  alsa, strength)

DEVICE = sys.argv[1] if len(sys.argv) > 1 else 'plughw:0,0'
BLOCK = 240                                 # frames; five waves of the tone
SILENCE = bytes(BLOCK * 2 * CHANNELS)


def tone_block():
    samples = array.array('h')
    for i in range(BLOCK):
        value = int(11000 * math.sin(2 * math.pi * TONE * i / RATE))
        samples.extend([value] * CHANNELS)
    return samples.tobytes()


class Speaker(Stream):
    """Plays silence, or the tone, until it is closed."""

    def __init__(self):
        super().__init__(DEVICE, PLAYBACK)
        self.settings()
        self.sound = SILENCE
        self.stop = threading.Event()
        self.thread = threading.Thread(target=self.play, daemon=True)

    def play(self):
        while not self.stop.is_set():
            self.move(alsa.snd_pcm_writei, self.sound, BLOCK)

    def run(self):
        self.thread.start()
        time.sleep(0.3)

    def close(self):
        self.stop.set()
        self.thread.join(5)
        alsa.snd_pcm_close(self.pcm)


def microphone():
    stream = Stream(DEVICE, CAPTURE)
    stream.settings()
    return stream


def speaker_first():
    speaker = Speaker()
    speaker.run()
    mic = microphone()
    mic.start()
    return speaker, mic


def both_set_first(again=False):
    mic = microphone()
    speaker = Speaker()
    speaker.run()
    if again:
        mic.settings()
    mic.start()
    return speaker, mic


def set_again():
    return both_set_first(again=True)


def microphone_twice():
    mic = microphone()
    mic.start()
    speaker = Speaker()
    speaker.thread.start()
    mic.read(RATE // 5)
    alsa.snd_pcm_close(mic.pcm)
    mic = microphone()
    mic.start()
    return speaker, mic


def look_for_tone(name, speaker, mic):
    speaker.sound = tone_block()
    mic.read(RATE // 2)                     # until the tone is really there
    samples = mic.read(RATE)
    speaker.sound = SILENCE
    heard = False
    for channel in range(CHANNELS):
        one = samples[channel::CHANNELS]
        if len(one) < RATE // 2:
            print('%s, tone: too little sound data' % name)
            return False
        level = strength(one, TONE)
        beside = max(strength(one, pitch) for pitch in BESIDE)
        print('%s, tone, channel %d: level_at_tone=%.2f level_beside=%.2f '
              'loudest_sample=%d' % (name, channel, level, beside,
                                     max(abs(sample) for sample in one)))
        heard = heard or (level > 10 * beside and level > 1)
    return heard


def main():
    try:
        os.sched_setscheduler(0, os.SCHED_FIFO, os.sched_param(10))
    except OSError:
        pass
    works, heard = {}, {}
    for name, order in (('A', speaker_first), ('B', both_set_first),
                        ('C', set_again), ('D', microphone_twice)):
        time.sleep(6)
        speaker, mic = order()
        samples = mic.read(RATE // 4)
        works[name] = len(set(samples)) > 2
        print('%s: %5d samples, not zero: %5d, different values: %4d, '
              'breaks: microphone %d, speaker %d' % (
                  name, len(samples), len(samples) - samples.count(0),
                  len(set(samples)), mic.breaks, speaker.breaks), flush=True)
        if name in 'AD' and works[name]:
            heard[name] = look_for_tone(name, speaker, mic)
        alsa.snd_pcm_close(mic.pcm)
        speaker.close()
    print('microphone works with: ' +
          (' '.join(name for name in works if works[name]) or 'none'))
    print('tone heard with: ' +
          (' '.join(name for name in heard if heard[name]) or 'none'))


if __name__ == '__main__':
    main()
