#!/usr/bin/python3
"""Does the XO-4's microphone work when the speaker is left alone? On the
XO-4, as root, with hear.py in the same folder:

    record-ways.py

Playing and recording share one clock and one frame signal, and the author of
the XO-4's firmware saw one side switch the frame off for the other. All our
earlier tests had both open. So this records half a second in three ways: the
microphone alone, the microphone first, the speaker first.

A microphone that works never gives only zeros, not even in a quiet room; so
any sound will do, and the test needs no tone. It makes no noise itself: the
speaker plays silence. What is recorded is counted, never printed or kept.
"""
import threading
import time

from hear import CAPTURE, CHANNELS, PLAYBACK, RATE, Stream, alsa

DEVICE = 'plughw:0,0'


def play_silence():
    speaker = Stream(DEVICE, PLAYBACK)
    speaker.settings()
    thread = threading.Thread(target=speaker.write,
                              args=(bytes(RATE * 2 * 2 * CHANNELS),))
    thread.start()
    time.sleep(0.2)
    return speaker, thread


def record(way):
    """True if anything but zeros arrives."""
    speaker = None
    if way == 'speaker first':
        speaker, thread = play_silence()
    microphone = Stream(DEVICE, CAPTURE)
    microphone.settings()
    microphone.start()
    if way == 'microphone first':
        speaker, thread = play_silence()
    samples = microphone.read(RATE // 2)
    alsa.snd_pcm_close(microphone.pcm)
    if speaker:
        thread.join()
        alsa.snd_pcm_close(speaker.pcm)
    not_zero = len(samples) - samples.count(0)
    print('%-17s %5d samples, not zero: %5d, different values: %5d, '
          'breaks: %d' % (way, len(samples), not_zero, len(set(samples)),
                          microphone.breaks), flush=True)
    return len(set(samples)) > 2


def main():
    ways = 'microphone alone', 'microphone first', 'speaker first'
    good = [way for way in ways if record(way)]
    print('answer: sound arrives with: %s' % (', '.join(good) or 'none'))


if __name__ == '__main__':
    main()
