#!/usr/bin/python3
"""Does the recording ever reach the memory? On the XO-4, as root, with hear.py
in the same folder:

    record-writes.py [ALSA device, normally hw:0,0]

The XO-4's microphone gives exact zeros. That can mean two things: zeros come
in from the port, or nothing is written at all and we read fresh, empty memory.
So this fills the recording buffer with a pattern, records until the buffer is
full (a tenth of a second), and counts what is there afterwards:

    pattern left    nothing was written there: look at the transfer engine
    zeros           something wrote zeros: look at the wires and the port
    other           sound

It makes no noise: the speaker plays silence, because the port is used with
both directions, as in hear.py. What the microphone hears is counted, never
printed, stored or copied.
"""
import array
import ctypes
import sys
import time

from hear import CAPTURE, CHANNELS, PLAYBACK, RATE, S16_LE, Stream, alsa

MMAP_INTERLEAVED = 0                        # from alsa/pcm.h
STATES = {2: 'prepared', 3: 'running', 4: 'full'}
PATTERN = 0x5aa5


class Area(ctypes.Structure):
    _fields_ = [('address', ctypes.c_void_p), ('first', ctypes.c_uint),
                ('step', ctypes.c_uint)]


def buffer_of(stream):
    """The recording buffer itself, as 16-bit numbers."""
    stream.check('settings', alsa.snd_pcm_set_params(
        stream.pcm, S16_LE, MMAP_INTERLEAVED, CHANNELS, RATE, 0, 100000))
    size, period = ctypes.c_ulong(), ctypes.c_ulong()
    stream.check('size', alsa.snd_pcm_get_params(
        stream.pcm, ctypes.byref(size), ctypes.byref(period)))
    areas = ctypes.POINTER(Area)()
    offset, frames = ctypes.c_ulong(), ctypes.c_ulong(size.value)
    stream.check('buffer', alsa.snd_pcm_mmap_begin(
        stream.pcm, ctypes.byref(areas), ctypes.byref(offset),
        ctypes.byref(frames)))
    samples = ctypes.c_uint16 * (size.value * CHANNELS)
    return samples.from_address(areas[0].address)


def main():
    device = sys.argv[1] if len(sys.argv) > 1 else 'hw:0,0'
    speaker, microphone = Stream(device, PLAYBACK), Stream(device, CAPTURE)
    speaker.settings()
    memory = buffer_of(microphone)
    for place in range(len(memory)):
        memory[place] = PATTERN
    if any(sample != PATTERN for sample in memory):
        sys.exit('the pattern does not stay in the buffer: no answer')

    microphone.start()
    silence = bytes(RATE // 20 * 2 * CHANNELS)
    alsa.snd_pcm_writei(speaker.pcm, silence, len(silence) // 2 // CHANNELS)
    time.sleep(0.5)
    state = alsa.snd_pcm_state(microphone.pcm)
    after = array.array('H', memory)
    for stream in microphone, speaker:
        alsa.snd_pcm_close(stream.pcm)

    left, zeros = after.count(PATTERN), after.count(0)
    print('buffer: %d samples, recording: %s' % (
        len(after), STATES.get(state, 'state %d' % state)))
    print('pattern left: %d, zeros: %d, other: %d' % (
        left, zeros, len(after) - left - zeros))
    if state != 4:
        print('the recording did not fill the buffer: no answer')
    elif left > len(after) // 2:
        print('answer: nothing is written into the memory')
    elif zeros > len(after) // 2:
        print('answer: zeros are written into the memory')
    else:
        print('answer: sound arrives')


if __name__ == '__main__':
    main()
