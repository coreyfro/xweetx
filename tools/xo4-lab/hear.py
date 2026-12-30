#!/usr/bin/python3
"""Does the speaker really make a sound? Plays a tone for three seconds and
listens with the machine's own microphone. On the XO-4, as root:

    hear.py [ALSA device, for example plughw:0,0]

The microphone is in somebody's home (the owner allowed this test on
2026-12-29). So: it listens only while the tone plays, for two seconds. What
it hears goes straight into the calculation, never into a file, and only the
numbers below are printed. Don't change that, and don't record in another way.

It compares the loudness at the tone's pitch with that at four pitches beside
it. "tone_heard=yes" means more than ten times as strong, on one of the two
channels.

Why not aplay and arecord: in Linux 6.18 the XO-4's sound driver sets up both
directions again when one of them is opened. So both have to be open before the
first one gets its settings. It also needs two channels.
"""
import array
import ctypes
import math
import os
import sys
import threading
import time

RATE = 48000
TONE = 1000                                 # Hz
BESIDE = (700, 850, 1150, 1300)
SECONDS = 2
CHANNELS = 2
PLAYBACK, CAPTURE = 0, 1                    # numbers from alsa/pcm.h
S16_LE, INTERLEAVED = 2, 3

alsa = ctypes.CDLL('libasound.so.2')
alsa.snd_strerror.restype = ctypes.c_char_p
alsa.snd_pcm_writei.restype = alsa.snd_pcm_readi.restype = ctypes.c_long
for call in (alsa.snd_pcm_writei, alsa.snd_pcm_readi):
    call.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_ulong]


class Stream:
    def __init__(self, device, direction):
        self.pcm = ctypes.c_void_p()
        self.name = 'microphone' if direction == CAPTURE else 'speaker'
        self.breaks = 0
        self.check('open', alsa.snd_pcm_open(
            ctypes.byref(self.pcm), device.encode(), direction, 0))

    def check(self, what, result):
        if result < 0:
            print('%s, %s: %s' % (self.name, what,
                                  alsa.snd_strerror(int(result)).decode()))
            sys.exit(1)
        return result

    def settings(self):
        self.check('settings', alsa.snd_pcm_set_params(
            self.pcm, S16_LE, INTERLEAVED, CHANNELS, RATE, 1, 100000))

    def start(self):
        self.check('start', alsa.snd_pcm_start(self.pcm))

    def move(self, call, data, frames):
        """Write or read up to FRAMES; the number done, 0 after a break."""
        done = call(self.pcm, data, frames)
        if done >= 0:
            return done
        self.breaks += 1
        self.check('sound', alsa.snd_pcm_recover(self.pcm, int(done), 1))
        if call is alsa.snd_pcm_readi:
            self.start()                    # reading alone doesn't start it
        return 0

    def write(self, sound):
        step = 256 * 2 * CHANNELS
        while sound:
            done = self.move(alsa.snd_pcm_writei, sound[:step],
                             len(sound[:step]) // (2 * CHANNELS))
            sound = sound[done * 2 * CHANNELS:]
        alsa.snd_pcm_drain(self.pcm)

    def read(self, frames):
        block = ctypes.create_string_buffer(256 * 2 * CHANNELS)
        heard = bytearray()
        until = time.monotonic() + SECONDS + 0.5    # never after the tone
        while len(heard) < frames * 2 * CHANNELS:
            if time.monotonic() > until:
                break
            done = self.move(alsa.snd_pcm_readi, block, 256)
            heard += block.raw[:done * 2 * CHANNELS]
        return array.array('h', bytes(heard))


def tone():
    """Both channels, 16 bits, at a third of full loudness."""
    samples = array.array('h')
    for i in range(RATE * (SECONDS + 1)):
        value = int(11000 * math.sin(2 * math.pi * TONE * i / RATE))
        samples.extend([value] * CHANNELS)
    return samples.tobytes()


def strength(samples, pitch):
    """How much of PITCH is in SAMPLES (Goertzel's method)."""
    factor = 2 * math.cos(2 * math.pi * pitch / RATE)
    a = b = 0.0
    for sample in samples:
        a, b = sample + factor * a - b, a
    return math.sqrt(max(0.0, a * a + b * b - factor * a * b)) / len(samples)


def main():
    device = sys.argv[1] if len(sys.argv) > 1 else 'plughw:0,0'
    sound = tone()
    speaker, microphone = Stream(device, PLAYBACK), Stream(device, CAPTURE)
    speaker.settings()
    microphone.settings()
    try:
        os.sched_setscheduler(0, os.SCHED_FIFO, os.sched_param(10))
    except OSError:
        pass                                # more breaks, but it works
    start = time.monotonic()
    player = threading.Thread(target=speaker.write, args=(sound,), daemon=True)
    # The microphone first, as OLPC's firmware does it: its side of the port
    # makes the clock for both, and its data has to be fetched from the start.
    microphone.start()
    player.start()
    heard = microphone.read(RATE * SECONDS)
    alsa.snd_pcm_close(microphone.pcm)
    player.join(10)
    print('tone_took=%.2f s (%d is right) breaks: speaker %d, microphone %d' % (
        time.monotonic() - start, SECONDS + 1, speaker.breaks,
        microphone.breaks))
    if player.is_alive():
        print('the tone never ended')
    result = 'no'
    for channel in range(CHANNELS):
        samples = heard[channel::CHANNELS][-RATE:]
        if len(samples) < RATE // 2:
            print('tone_heard=unknown: the microphone gave no sound data')
            sys.exit(1)
        level = strength(samples, TONE)
        beside = max(strength(samples, pitch) for pitch in BESIDE)
        print('channel %d: level_at_tone=%.2f level_beside=%.2f '
              'loudest_sample=%d' % (channel, level, beside,
                                     max(abs(sample) for sample in samples)))
        if level > 10 * beside and level > 1:
            result = 'yes'
    print('tone_heard=' + result)


if __name__ == '__main__':
    main()
