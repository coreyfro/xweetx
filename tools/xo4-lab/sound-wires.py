#!/usr/bin/python3
"""Run the test in sound-wires/ while the XO-4's sound chip records. On the
XO-4, as root, with hear.py and sound-wires.ko in the same folder:

    sound-wires.py

It makes no noise: the speaker plays silence. The microphone is open for
about a second, because the chip sends nothing otherwise; what it records is
thrown away unread.
"""
import os
import subprocess
import threading
import time

from hear import CAPTURE, CHANNELS, PLAYBACK, RATE, Stream, alsa

HERE = os.path.dirname(os.path.abspath(__file__))


def main():
    speaker, microphone = (Stream('plughw:0,0', PLAYBACK),
                           Stream('plughw:0,0', CAPTURE))
    speaker.settings()
    microphone.settings()
    microphone.start()
    silence = bytes(RATE * 2 * 2 * CHANNELS)
    threading.Thread(target=speaker.write, args=(silence,),
                     daemon=True).start()
    done = threading.Event()

    def throw_away():
        while not done.is_set():
            microphone.read(RATE // 50)

    thread = threading.Thread(target=throw_away)
    thread.start()
    time.sleep(0.5)
    try:
        loaded = subprocess.run(['insmod', HERE + '/sound-wires.ko'])
    finally:
        done.set()
        thread.join()
        alsa.snd_pcm_close(microphone.pcm)
    log = subprocess.run(['dmesg'], capture_output=True, text=True).stdout
    for line in log.splitlines():
        if 'sound_wires:' in line:
            print(line.split('sound_wires:', 1)[1].strip())
    if loaded.returncode == 0:
        subprocess.run(['rmmod', 'sound_wires'], check=True)
    else:
        print('insmod:', loaded.returncode)


if __name__ == '__main__':
    main()
