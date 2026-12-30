#!/usr/bin/python3
"""Does the speaker really make a sound? Plays a tone for two seconds and
listens with the machine's own microphone. On the XO-4, as root:

    hear.py [ALSA device, for example plughw:0,0]

The microphone is in somebody's home (the owner allowed this test on
2026-12-29). So: it listens only while the tone plays, for two seconds. What
it hears goes straight into the calculation, never into a file, and only the
numbers below are printed. Don't change that, and don't record in another way.

It compares the loudness at the tone's pitch with that at four pitches beside
it. "tone_heard=yes" means more than ten times as strong.
"""
import array
import math
import subprocess
import sys
import threading

RATE = 48000
TONE = 1000                                 # Hz
BESIDE = (700, 850, 1150, 1300)
SECONDS = 2


def tone():
    """One channel, 16 bits, at a third of full loudness."""
    return array.array('h', (int(11000 * math.sin(2 * math.pi * TONE * i / RATE))
                             for i in range(RATE * (SECONDS + 1)))).tobytes()


def strength(samples, pitch):
    """How much of PITCH is in SAMPLES (Goertzel's method)."""
    factor = 2 * math.cos(2 * math.pi * pitch / RATE)
    a = b = 0.0
    for sample in samples:
        a, b = sample + factor * a - b, a
    return math.sqrt(max(0.0, a * a + b * b - factor * a * b)) / len(samples)


def play_and_listen(device):
    options = ['-q', '-D', device, '-t', 'raw', '-f', 'S16_LE', '-c', '1',
               '-r', str(RATE)]
    sound = tone()
    player = subprocess.Popen(['aplay'] + options, stdin=subprocess.PIPE)
    listener = subprocess.Popen(['arecord'] + options + ['-d', str(SECONDS)],
                                stdout=subprocess.PIPE)
    # both at the same time: a full pipe would make arecord lose sound
    feeder = threading.Thread(target=player.communicate, args=(sound,))
    feeder.daemon = True
    feeder.start()
    try:
        heard = listener.communicate(timeout=20)[0]
        player.wait(timeout=20)
    except subprocess.TimeoutExpired:
        sys.exit('no end: playing or listening hangs')
    finally:
        for program in (player, listener):
            if program.poll() is None:
                program.kill()
    print('played=%s listened=%s' % (
        'yes' if player.returncode == 0 else 'failed',
        'yes' if listener.returncode == 0 else 'failed'))
    return array.array('h', heard[:len(heard) // 2 * 2])


def main():
    device = sys.argv[1] if len(sys.argv) > 1 else 'plughw:0,0'
    samples = play_and_listen(device)
    samples = samples[RATE // 2:RATE // 2 + RATE]       # the steady second
    if len(samples) < RATE // 2:
        sys.exit('tone_heard=unknown: the microphone gave no sound data')
    level = strength(samples, TONE)
    beside = max(strength(samples, pitch) for pitch in BESIDE)
    print('level_at_tone=%.2f level_beside=%.2f loudest_sample=%d' % (
        level, beside, max(abs(sample) for sample in samples)))
    print('tone_heard=%s' % ('yes' if level > 10 * beside and level > 1
                             else 'no'))


if __name__ == '__main__':
    main()
