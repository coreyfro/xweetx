#!/usr/bin/python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Does Listen play every kind of sound file, and do its bars show the right notes?

  test-listen.py [Listen.activity]

Makes a tone of 440 Hz (the A of an orchestra) in every format, plays each one into nothing, and looks at the bars.
Needs ffmpeg and GStreamer with its good plugins. A format that can't be made or played here is named, and fails.
"""
import os
import subprocess
import sys
import tempfile

here = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, sys.argv[1] if len(sys.argv) > 1 else os.path.join(here, '..', 'Listen.activity'))
import sound  # noqa: E402
from gi.repository import GLib, Gst  # noqa: E402

KINDS = {
    'ogg': ['-c:a', 'libvorbis'],
    'opus': ['-c:a', 'libopus', '-ar', '48000'],
    'flac': ['-c:a', 'flac'],
    'oga': ['-c:a', 'flac'],                    # FLAC inside Ogg
    'spx': ['-c:a', 'libspeex', '-ar', '16000', '-ac', '1'],
    'mp3': ['-c:a', 'libmp3lame'],
    'wav': [],
    'aiff': [],
    'au': [],
    'wv': ['-c:a', 'wavpack'],
}
NOTE, SECONDS = 440, 2


def bar_of(note):
    return next(bar for bar in range(sound.BARS) if sound.LOWEST * (
        sound.HIGHEST / sound.LOWEST) ** ((bar + 1) / sound.BARS) > note)


def play(path, seek=False):
    """Returns (bars seen, loudness seen, length, title, how it ended)."""
    loop = GLib.MainLoop()
    seen = {'bars': [], 'loud': [], 'name': '', 'end': 'nothing happened', 'length': 0}
    output = Gst.ElementFactory.make('fakesink')
    output.set_property('sync', True)
    player = sound.Sound(output)

    def finish(how):
        seen['end'] = how
        loop.quit()

    def halfway():
        seen['length'] = player.where()[1]
        if seek:
            player.go_to(SECONDS - 0.3)
        return False

    player.connect('bars', lambda s, b: seen['bars'].append(b))
    player.connect('loudness', lambda s, value: seen['loud'].append(value))
    player.connect('named', lambda s, title, artist: seen.update(name=(title, artist)))
    player.connect('ended', lambda s: finish('ended'))
    player.connect('failed', lambda s, why: finish('failed: ' + why))
    player.play(path)
    GLib.timeout_add(600, halfway)
    GLib.timeout_add_seconds(8, finish, 'never ended')
    loop.run()
    player.stop()
    return seen


def main():
    wrong = 0

    def check(name, good, details=''):
        nonlocal wrong
        wrong += not good
        print('%s  %-28s %s' % ('ok  ' if good else 'FAIL', name, details))

    with tempfile.TemporaryDirectory() as folder:
        for kind, how in KINDS.items():
            path = os.path.join(folder, 'tone é.' + kind)
            made = subprocess.run(
                ['ffmpeg', '-v', 'error', '-f', 'lavfi', '-i', 'sine=%d:duration=%d' % (NOTE, SECONDS),
                 '-metadata', 'title=A tone', '-metadata', 'artist=Nobody'] + how + [path],
                capture_output=True, text=True)
            if made.returncode:
                check(kind, False, 'not made: ' + made.stderr.strip()[-120:])
                continue
            seen = play(path)
            middle = seen['bars'][len(seen['bars']) // 2] if seen['bars'] else [0]
            highest = middle.index(max(middle))
            check(kind, seen['end'] == 'ended' and highest == bar_of(NOTE) and len(seen['bars']) > 10 and
                  max(seen['loud'], default=0) > 0.05 and abs(seen['length'] - SECONDS) < 0.3,
                  '%s, %d pictures, highest bar %d of %d (should be %d), %.1f s' % (
                      seen['end'], len(seen['bars']), highest, sound.BARS, bar_of(NOTE), seen['length']))
        tagged = play(os.path.join(folder, 'tone é.ogg'), seek=True)
        check('title and artist', tagged['name'] == ('A tone', 'Nobody'), tagged['name'])
        check('move to another place', tagged['end'] == 'ended' and len(tagged['bars']) < 15,
              '%d pictures' % len(tagged['bars']))
        text = os.path.join(folder, 'text.ogg')
        open(text, 'w').write('This is not music. ' * 50)
        check('a file that is not music', play(text)['end'].startswith('failed'))
    print('%d WRONG' % wrong if wrong else 'ALL GOOD')
    return bool(wrong)


if __name__ == '__main__':
    sys.exit(main())
