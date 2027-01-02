# SPDX-License-Identifier: GPL-2.0-or-later
"""Listen: play music, and see it. Part of XWEETX (https://github.com/coreyfro/xweetx)."""
from gettext import gettext as _

import gi
gi.require_version('Gtk', '3.0')
from gi.repository import GLib, Gtk, Pango  # noqa: E402
from sugar3 import profile
from sugar3.activity import activity
from sugar3.activity.widgets import ActivityToolbarButton, StopButton
from sugar3.datastore import datastore
from sugar3.graphics import style
from sugar3.graphics.alert import NotifyAlert
from sugar3.graphics.radiotoolbutton import RadioToolButton
from sugar3.graphics.toolbarbox import ToolbarBox
from sugar3.graphics.toolbutton import ToolButton

from picture import Picture
from sound import Sound

# the same list is in activity/activity.info
SOUND_TYPES = [
    'audio/ogg', 'audio/x-vorbis+ogg', 'audio/vorbis', 'audio/opus',
    'audio/x-opus+ogg', 'audio/flac', 'audio/x-flac', 'audio/x-flac+ogg',
    'audio/x-speex', 'audio/x-speex+ogg', 'audio/mpeg', 'audio/mp3',
    'audio/x-mp3', 'audio/wav', 'audio/x-wav', 'audio/vnd.wave',
    'audio/aiff', 'audio/x-aiff', 'audio/basic', 'audio/x-au']


class ListenActivity(activity.Activity):

    def __init__(self, handle):
        super().__init__(handle)
        self.max_participants = 1       # a friend's XO has its own music
        self._songs = Gtk.ListStore(str, str)   # Journal id, title
        self._now = None                # the row that plays
        self._file = None               # the Journal's copy of it
        self._sound = Sound()
        self._sound.connect('bars', lambda s, b: self._picture.set_bars(b))
        self._sound.connect('loudness',
                            lambda s, l: self._picture.add_loudness(l))
        self._sound.connect('named', self.__named_cb)
        self._sound.connect('ended', lambda s: self._step(1))
        self._sound.connect('failed', self.__failed_cb)
        self._make_toolbar()
        self._make_canvas()
        self._find_songs()
        GLib.timeout_add(500, self.__clock_cb)
        self.connect('notify::active', self.__active_cb)
        self.connect('destroy', self.__destroy_cb)

    # ---- the window

    def _make_toolbar(self):
        box = ToolbarBox()
        bar = box.toolbar

        def button(icon, tip, callback):
            tool = ToolButton(icon)
            tool.set_tooltip(tip)
            tool.connect('clicked', callback)
            return tool

        bar.insert(ActivityToolbarButton(self), -1)
        bar.insert(Gtk.SeparatorToolItem(), -1)
        self._back = button('media-seek-backward', _('Previous'),
                            lambda b: self._step(-1))
        self._play = button('media-playback-start', _('Play'),
                            self.__play_cb)
        self._next = button('media-seek-forward', _('Next'),
                            lambda b: self._step(1))
        player = [self._back, self._play, self._next]
        if bar.get_direction() == Gtk.TextDirection.RTL:
            player.reverse()    # the arrows keep pointing outward
        for tool in player:
            bar.insert(tool, -1)
        bar.insert(Gtk.SeparatorToolItem(), -1)
        bars = RadioToolButton(icon_name='listen-bars', group=None)
        bars.set_tooltip(_('Low and high notes'))
        bar.insert(bars, -1)
        wave = RadioToolButton(icon_name='listen-wave', group=bars)
        wave.set_tooltip(_('Loud and quiet'))
        wave.connect('toggled',
                     lambda b: self._picture.show_wave(b.get_active()))
        bar.insert(wave, -1)
        space = Gtk.SeparatorToolItem()
        space.props.draw = False
        space.set_expand(True)
        bar.insert(space, -1)
        bar.insert(StopButton(self), -1)
        self.set_toolbar_box(box)
        box.show_all()

    def _make_canvas(self):
        page = Gtk.VBox()
        self._picture = Picture(profile.get_color())
        self._picture.set_size_request(-1, style.GRID_CELL_SIZE * 5)
        page.pack_start(self._picture, False, True, 0)

        self._name = Gtk.Label()
        self._name.set_ellipsize(Pango.EllipsizeMode.END)
        self._name.modify_font(Pango.FontDescription(
            '%s bold %f' % (style.FONT_FACE, style.FONT_SIZE * 1.5)))
        page.pack_start(self._name, False, True, style.DEFAULT_SPACING)

        line = Gtk.HBox(spacing=style.DEFAULT_SPACING)
        line.set_border_width(style.DEFAULT_PADDING)
        # time runs from the left in every language, like the buttons for it
        line.set_direction(Gtk.TextDirection.LTR)
        self._played, self._length = Gtk.Label(), Gtk.Label()
        self._slider = Gtk.Scale.new_with_range(
            Gtk.Orientation.HORIZONTAL, 0, 1, 1)
        self._slider.set_direction(Gtk.TextDirection.LTR)
        self._slider.set_draw_value(False)
        self._slider.connect('change-value', self.__slider_cb)
        line.pack_start(self._played, False, True, style.DEFAULT_PADDING)
        line.pack_start(self._slider, True, True, 0)
        line.pack_start(self._length, False, True, style.DEFAULT_PADDING)
        page.pack_start(line, False, True, 0)

        self._list = Gtk.TreeView(model=self._songs)
        self._list.set_headers_visible(False)
        text = Gtk.CellRendererText()
        text.props.ellipsize = Pango.EllipsizeMode.END
        text.props.ypad = style.DEFAULT_PADDING
        text.props.xpad = style.DEFAULT_SPACING
        self._list.append_column(Gtk.TreeViewColumn('', text, text=1))
        self._list.set_activate_on_single_click(True)
        self._list.connect('row-activated',
                           lambda v, path, c: self._start(path[0]))
        scrolled = Gtk.ScrolledWindow()
        scrolled.set_policy(Gtk.PolicyType.NEVER, Gtk.PolicyType.AUTOMATIC)
        scrolled.add(self._list)

        self._empty = Gtk.Label(label=_(
            'There is no music in the Journal yet.\nCopy songs from a USB '
            'stick into the Journal, or open one there.'))
        self._empty.set_justify(Gtk.Justification.CENTER)
        self._below = Gtk.Stack()
        self._below.add_named(scrolled, 'songs')
        self._below.add_named(self._empty, 'empty')
        page.pack_start(self._below, True, True, 0)
        self.set_canvas(page)
        page.show_all()
        self._show_state()

    # ---- the songs

    def _find_songs(self):
        found, _count = datastore.find({'mime_type': SOUND_TYPES})
        songs = []
        for entry in found:
            songs.append((entry.metadata.get('title', ''), entry.object_id))
            entry.destroy()
        for title, object_id in sorted(
                songs, key=lambda song: song[0].casefold()):
            self._add(object_id, title)
        self._show_state()

    def _add(self, object_id, title):
        """Put a song into the list, once. Returns its row."""
        for number, row in enumerate(self._songs):
            if row[0] == object_id:
                return number
        self._songs.append([object_id, title])
        return len(self._songs) - 1

    def read_file(self, path):
        """Opened with a song from the Journal: play it."""
        row = self._add(self._jobject.object_id, self.metadata['title'])
        self._show_state()
        GLib.idle_add(self._start, row)

    def write_file(self, path):
        """A song stays as it is."""
        raise NotImplementedError

    # ---- playing

    def _start(self, row):
        if not 0 <= row < len(self._songs):
            return False
        self._now = row
        object_id, title = self._songs[row]
        if self._file is not None:
            self._file.destroy()
        self._file = datastore.get(object_id)
        self._picture.clear()
        self._name.set_text(title)
        self._list.set_cursor(row)
        self._sound.play(self._file.file_path)
        self._show_state()
        return False

    def _step(self, steps):
        """To another song; after the last one it gets quiet."""
        row = (self._now if self._now is not None else -1) + steps
        if 0 <= row < len(self._songs):
            self._start(row)
        else:
            self._sound.stop()
            self._picture.clear()
            self._show_state()

    def __play_cb(self, button):
        if self._sound.playing:
            self._sound.pause()
        elif self._now is None:
            self._start(0)
        elif self._sound.where()[1]:
            self._sound.go_on()
        else:
            self._start(self._now)
        self._show_state()

    def __named_cb(self, sound, title, artist):
        name = title or self._songs[self._now][1]
        self._name.set_text('%s – %s' % (artist, name) if artist else name)

    def __failed_cb(self, sound, reason):
        alert = NotifyAlert(10)
        alert.props.title = _('This "%s" file can\'t be played') % \
            self._songs[self._now][1]
        alert.props.msg = reason
        alert.connect('response', lambda a, r: self.remove_alert(a))
        self.add_alert(alert)
        self._show_state()

    def __slider_cb(self, slider, how, seconds):
        self._sound.go_to(max(0, seconds))
        return False

    def __clock_cb(self):
        played, length = self._sound.where()
        self._played.set_text(clock(played))
        self._length.set_text(clock(length))
        self._slider.set_range(0, max(length, 1))
        self._slider.set_value(played)
        return True

    def _show_state(self):
        """Make the buttons say what can be done now."""
        playing = self._sound.playing
        self._play.set_icon_name('media-playback-pause' if playing
                                 else 'media-playback-start')
        self._play.set_tooltip(_('Pause') if playing else _('Play'))
        for tool in (self._back, self._play, self._next, self._slider):
            tool.set_sensitive(len(self._songs) > 0)
        self._below.set_visible_child_name(
            'songs' if len(self._songs) else 'empty')

    def __active_cb(self, window, what):
        """Another activity is in front: go on playing, without a picture."""
        self._sound.show_measurements(self.props.active)

    def __destroy_cb(self, window):
        self._sound.stop()
        if self._file is not None:
            self._file.destroy()


def clock(seconds):
    return '%d:%02d' % divmod(int(seconds), 60)
