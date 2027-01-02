# SPDX-License-Identifier: GPL-2.0-or-later
"""The moving picture: bars for low to high notes, or the wave of the last seconds."""
from collections import deque

from gi.repository import Gtk
from sugar3.graphics import style

from sound import BARS

MOMENTS = 100                   # so many loudness values are in the wave


class Picture(Gtk.DrawingArea):

    def __init__(self, xo_color):
        super().__init__()
        self._fill = style.Color(xo_color.get_fill_color()).get_rgba()
        self._line = style.Color(xo_color.get_stroke_color()).get_rgba()
        self._bars = [0.0] * BARS
        self._moments = deque([0.0] * MOMENTS, MOMENTS)
        self._wave = False
        self.connect('draw', self.__draw_cb)

    def show_wave(self, wave):
        self._wave = wave
        self.queue_draw()

    def clear(self):
        self._bars = [0.0] * BARS
        self._moments.extend([0.0] * MOMENTS)
        self.queue_draw()

    def set_bars(self, heights):
        # a bar jumps up at once and sinks slowly, which is easier to watch
        self._bars = [max(new, old - 0.1)
                      for new, old in zip(heights, self._bars)]
        if not self._wave:
            self.queue_draw()

    def add_loudness(self, loudness):
        self._moments.append(loudness)
        if self._wave:
            self.queue_draw()

    def __draw_cb(self, widget, cr):
        width, height = (self.get_allocated_width(),
                         self.get_allocated_height())
        cr.set_source_rgba(*style.COLOR_BLACK.get_rgba())
        cr.paint()
        if self._wave:
            self._draw_wave(cr, width, height)
        else:
            self._draw_bars(cr, width, height)
        return False

    def _draw_bars(self, cr, width, height):
        step = width / BARS
        gap = style.LINE_WIDTH * 2
        for number, size in enumerate(self._bars):
            top = int((1 - size) * (height - gap))
            cr.rectangle(int(number * step) + gap // 2, top,
                         int(step) - gap, height - top)
        cr.set_source_rgba(*self._fill)
        cr.fill()
        for number, size in enumerate(self._bars):
            top = int((1 - size) * (height - gap))
            cr.rectangle(int(number * step) + gap // 2, top,
                         int(step) - gap, gap)
        cr.set_source_rgba(*self._line)
        cr.fill()

    def _draw_wave(self, cr, width, height):
        step = width / MOMENTS
        middle = height / 2
        for number, size in enumerate(self._moments):
            half = max(1, int(size * (middle - style.LINE_WIDTH)))
            cr.rectangle(int(number * step), middle - half,
                         max(1, int(step * 0.7)), 2 * half)
        cr.set_source_rgba(*self._fill)
        cr.fill()
