# SPDX-License-Identifier: GPL-2.0-or-later
"""Plays one sound file at a time, and says what it sounds like while it plays.

GStreamer does the work. Its own "spectrum" and "level" elements measure the music in C, so that an XO-1 has time left
for the picture. No window is needed here: tests/test-listen.py uses this file alone.
"""
import math

import gi
gi.require_version('Gst', '1.0')
from gi.repository import GLib, GObject, Gst  # noqa: E402

Gst.init(None)

BARS = 24
LOWEST, HIGHEST = 50, 12000     # Hz, the left and the right end of the bars
QUIET = -60                     # dB, a bar of no height
BANDS = 256                     # that many steps the spectrum element measures
PICTURES = 10                   # times a second


class Sound(GObject.GObject):
    __gsignals__ = {
        # 24 heights from 0 to 1, low notes first
        'bars': (GObject.SignalFlags.RUN_FIRST, None, (object,)),
        # how loud it is now, from 0 to 1
        'loudness': (GObject.SignalFlags.RUN_FIRST, None, (float,)),
        # what the file says about itself: title, artist (may be empty)
        'named': (GObject.SignalFlags.RUN_FIRST, None, (str, str)),
        'ended': (GObject.SignalFlags.RUN_FIRST, None, ()),
        'failed': (GObject.SignalFlags.RUN_FIRST, None, (str,)),
    }

    def __init__(self, output=None):
        super().__init__()
        self.playing = False
        self._title = self._artist = ''
        self._player = Gst.ElementFactory.make('playbin')
        self._player.set_property('flags', 0x2 | 0x10)  # sound and volume
        if output is not None:
            self._player.set_property('audio-sink', output)
        self._spectrum = Gst.ElementFactory.make('spectrum')
        self._level = Gst.ElementFactory.make('level')
        if self._spectrum is not None and self._level is not None:
            self._measure()
        bus = self._player.get_bus()
        bus.add_signal_watch()
        bus.connect('message::eos', lambda *_: self.emit('ended'))
        bus.connect('message::error', self.__error_cb)
        bus.connect('message::tag', self.__tag_cb)
        bus.connect('message::element', self.__measured_cb)

    def _measure(self):
        for element in (self._spectrum, self._level):
            element.set_property('interval', Gst.SECOND // PICTURES)
        self._spectrum.set_property('bands', BANDS)
        self._spectrum.set_property('threshold', QUIET)
        both = Gst.Bin()
        both.add(self._spectrum)
        both.add(self._level)
        self._spectrum.link(self._level)
        both.add_pad(Gst.GhostPad.new(
            'sink', self._spectrum.get_static_pad('sink')))
        both.add_pad(Gst.GhostPad.new('src', self._level.get_static_pad('src')))
        self._player.set_property('audio-filter', both)

    def show_measurements(self, wanted):
        """Without a picture on the screen nothing has to be measured."""
        for element in (self._spectrum, self._level):
            if element is not None:
                element.set_property('post-messages', wanted)

    def play(self, path):
        self.stop()
        self._title = self._artist = ''
        self._player.set_property('uri', GLib.filename_to_uri(path, None))
        self.go_on()

    def go_on(self):
        self.playing = True
        self._player.set_state(Gst.State.PLAYING)

    def pause(self):
        self.playing = False
        self._player.set_state(Gst.State.PAUSED)

    def stop(self):
        self.playing = False
        self._player.set_state(Gst.State.NULL)

    def where(self):
        """(seconds played, seconds in all); 0 for what isn't known yet."""
        played = self._player.query_position(Gst.Format.TIME)[1]
        length = self._player.query_duration(Gst.Format.TIME)[1]
        return max(played, 0) / Gst.SECOND, max(length, 0) / Gst.SECOND

    def go_to(self, seconds):
        self._player.seek_simple(
            Gst.Format.TIME, Gst.SeekFlags.FLUSH,
            int(seconds * Gst.SECOND))

    def __error_cb(self, bus, message):
        error, details = message.parse_error()
        self.stop()
        self.emit('failed', error.message)

    def __tag_cb(self, bus, message):
        tags = message.parse_tag()
        title = tags.get_string(Gst.TAG_TITLE)[1] or self._title
        artist = tags.get_string(Gst.TAG_ARTIST)[1] or self._artist
        if (title, artist) != (self._title, self._artist):
            self._title, self._artist = title, artist
            self.emit('named', title, artist)

    def __measured_cb(self, bus, message):
        """The music is measured a moment before it is heard: wait for it."""
        found = message.get_structure()
        clock = self._player.get_clock()
        when = found.get_value('running-time')
        if when is None or when == Gst.CLOCK_TIME_NONE:
            return
        ahead = when            # the clock starts with the first sound
        if clock is not None and self._player.get_base_time():
            ahead += self._player.get_base_time() - clock.get_time()
        wait = max(0, ahead) // Gst.MSECOND
        if found.get_name() == 'spectrum':
            GLib.timeout_add(wait, self._emit_once, 'bars', bars(
                magnitudes(found), self._rate()))
        elif found.get_name() == 'level':
            peak = max(found.get_value('peak'))
            GLib.timeout_add(wait, self._emit_once, 'loudness',
                             min(1.0, 10 ** (peak / 20)))

    def _emit_once(self, signal, value):
        if self.playing:
            self.emit(signal, value)
        return False

    def _rate(self):
        caps = self._spectrum.get_static_pad('sink').get_current_caps()
        return caps.get_structure(0).get_value('rate') if caps else 44100


def magnitudes(found):
    """The numbers of a spectrum message. PyGObject can't read a list inside a GStreamer structure, so its text is used."""
    text = found.to_string()
    start = text.index('magnitude=')
    return [float(number) for number in
            text[text.index('{', start) + 1:text.index('}', start)].split(',')]


def bars(loud, rate):
    """Put the even steps of the spectrum into bars, each a little wider than the one before, as we hear notes."""
    step = rate / 2 / len(loud)
    result = []
    for bar in range(BARS):
        low, high = (LOWEST * (HIGHEST / LOWEST) ** (edge / BARS)
                     for edge in (bar, bar + 1))
        first = min(int(low / step), len(loud) - 1)
        last = min(max(first + 1, math.ceil(high / step)), len(loud))
        height = 1 - max(loud[first:last]) / QUIET
        result.append(min(1.0, max(0.0, height)))
    return result
