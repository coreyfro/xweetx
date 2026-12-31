#!/usr/bin/env python3
"""Two people share a book in Read: does the second one get it?

    xvfb-run -a dbus-run-session -- python3 test-read-sharing.py FOLDER [NETWORK]

FOLDER holds the source of Read, NETWORK the toolkit's network.py to test (else the
installed one). Needs GTK, dbus-python and the Sugar toolkit. Both readers are real
Read windows, each in a program of its own; the book really goes across, over D-Bus
and HTTP. Only Telepathy (who is there) and the Journal are stand-ins.
One line per check: "ok" or "BUG" and what went wrong. Exit status 0: no bug,
77: could not run, because something is missing.
"""
import json
import os
import subprocess
import sys
import tempfile
import time
import traceback
from concurrent.futures import ThreadPoolExecutor

NAME = 'org.xweetx.TestRoom'
ROOM = '/org/xweetx/TestRoom'
PAGE = 'Line %04d of the book, long enough to look like a real line.\n'


class Fake:
    def __init__(self, **values):
        self.__dict__.update(values)


def room():
    """In place of Telepathy: passes on where the book can be fetched."""
    import dbus
    import dbus.service
    from dbus.mainloop.glib import DBusGMainLoop
    from gi.repository import GLib
    DBusGMainLoop(set_as_default=True)
    tubes = 'org.freedesktop.Telepathy.Channel.Type.Tubes'
    offers = []

    class Room(dbus.service.Object):
        @dbus.service.method(tubes, 'sa{sv}uvuv', 'u')
        def OfferStreamTube(self, service, params, kind, address, access, _):
            offers.append((dbus.UInt32(len(offers) + 1), dbus.UInt32(1),
                           dbus.UInt32(1), service, params, dbus.UInt32(0)))
            self.address = address
            self.NewTube(*offers[-1])
            return offers[-1][0]

        @dbus.service.method(tubes, 'uuuv', 'v')
        def AcceptStreamTube(self, tube, kind, access, _):
            return self.address

        @dbus.service.method(tubes, '', 'a(uuusa{sv}u)')
        def ListTubes(self):
            return offers

        @dbus.service.signal(tubes, 'uuusa{sv}u')
        def NewTube(self, tube, initiator, kind, service, params, state):
            pass

    bus = dbus.SessionBus()
    name = dbus.service.BusName(NAME, bus)
    Room(name, ROOM)
    GLib.MainLoop().run()


def reader(source, network, book, answer):
    """One person with Read. Without a book: the one who joins."""
    home = tempfile.mkdtemp(prefix='read-')
    os.environ['SUGAR_ACTIVITY_ROOT'] = os.environ['SUGAR_HOME'] = home
    os.environ['SUGAR_BUNDLE_PATH'] = source
    os.environ['SUGAR_BUNDLE_ID'] = 'org.laptop.sugar.ReadActivity'
    for folder in 'instance', 'data', 'tmp':
        os.mkdir(os.path.join(home, folder))
    tempfile.tempdir = os.path.join(home, 'tmp')
    sys.path.insert(0, source)

    import importlib.util
    import dbus
    from dbus.mainloop.glib import DBusGMainLoop
    DBusGMainLoop(set_as_default=True)
    import gi
    gi.require_version('Gtk', '3.0')
    gi.require_version('SugarExt', '1.0')
    from gi.repository import GLib, GObject, Gtk
    import sugar3
    if network:
        spec = importlib.util.spec_from_file_location('sugar3.network',
                                                      network)
        sugar3.network = importlib.util.module_from_spec(spec)
        sys.modules['sugar3.network'] = sugar3.network
        spec.loader.exec_module(sugar3.network)
    from sugar3 import profile
    from sugar3.activity import activity, widgets
    from sugar3.datastore import datastore

    chan = dbus.SessionBus().get_object(NAME, ROOM)
    tubes = 'org.freedesktop.Telepathy.Channel.Type.Tubes'
    shared_activity = Fake(
        telepathy_tubes_chan={tubes: dbus.Interface(chan, tubes)})
    journal = {}

    def write(entry, *args, **kwargs):
        journal[entry.object_id] = Fake(
            metadata=dict(entry.metadata), file_path=entry.file_path,
            object_id=entry.object_id)

    datastore.write = write
    datastore.get = journal.get
    profile.get_nick_name = lambda: 'Alpha' if book else 'Bravo'
    profile.get_color = lambda: Fake(to_string=lambda: '#CC0000,#FCE94F')

    class Window(Gtk.Window):
        """In place of Sugar's Activity."""
        __gsignals__ = {
            'shared': (GObject.SignalFlags.RUN_FIRST, None, ()),
            'joined': (GObject.SignalFlags.RUN_FIRST, None, ())}
        active = GObject.Property(type=bool, default=True)
        is_shared = False
        metadata = property(lambda self: self._jobject.metadata)

        def __init__(self, handle):
            Gtk.Window.__init__(self)
            self._activity_id = answer    # Read makes its port from this
            self._jobject = Fake(object_id='entry', file_path=book, metadata={
                'title': 'A book', 'title_set_by_user': '1', 'preview': b'x'})
            self.shared_activity = None if book else shared_activity
            self.box = Gtk.VBox()
            self.add(self.box)
            self.canvas = None
            self.box.show()

        def get_shared(self):
            return self.shared_activity is not None and self.is_shared

        def set_canvas(self, canvas):
            if self.canvas:
                self.box.remove(self.canvas)
            self.canvas = canvas
            self.box.pack_start(canvas, True, True, 0)

        def add_alert(self, alert):
            self.box.pack_start(alert, False, False, 0)
            alert.show()

        def remove_alert(self, alert):
            self.box.remove(alert)

        def set_toolbar_box(self, toolbar):
            self.box.pack_start(toolbar, False, False, 0)

        def set_tray(self, tray, where):
            self.tray = tray

        def get_activity_root(self):
            return home

    class Button(Gtk.ToolItem):
        def __init__(self, *args, **kwargs):
            Gtk.ToolItem.__init__(self)
            self.page = Fake(share=Gtk.Button(), title=Gtk.Entry())

    activity.Activity = Window
    activity.get_activity_root = lambda: home
    widgets.ActivityToolbarButton = widgets.StopButton = Button
    errors = []

    def remember(kind, value, trace):
        for where in traceback.extract_tb(trace)[-1:]:
            value = '%s (%s, line %s)' % (
                value, os.path.basename(where.filename), where.lineno)
        errors.append('%s: %s' % (kind.__name__, value))

    import readactivity
    window = readactivity.ReadActivity(Fake(object_id='entry', uri=None))
    sys.excepthook = remember    # from here on, errors happen in callbacks
    window.show()
    window.is_shared = True
    if book:
        window._bookmarkmanager.add_bookmark(
            1, json.dumps({'title': 'good', 'body': 'page two'}))
        window.shared_activity = shared_activity
        window.emit('shared')
    else:
        window.emit('joined')
    started = time.time()

    def look():
        view = window._view
        if view is None and not errors and time.time() - started < 8:
            return True
        with open(answer + '.new', 'w') as out:
            json.dump({
                'errors': errors, 'kind': type(view).__name__,
                'pages': view and view.get_pagecount(),
                'bookmarks': [mark.nick for mark in
                              window._bookmarkmanager.get_bookmarks()]
                if view else [],
                'waiting': window._progress_alert is not None,
                'file': window._tempfile}, out)
        os.rename(answer + '.new', answer)
        return False
    GLib.timeout_add(500, look)
    Gtk.main()


def check(what, name, content):
    folder = tempfile.mkdtemp(prefix='read-check-')
    book = os.path.join(folder, name)
    with open(book, 'wb') as out:
        out.write(content)
    me = [sys.executable, os.path.abspath(__file__)] + sys.argv[1:2]
    network = sys.argv[2] if len(sys.argv) > 2 else ''
    programs, seen = [], []
    environment = dict(os.environ)
    # a bus of its own for each check: no room left over from the one before
    bus = subprocess.Popen(['dbus-daemon', '--session', '--nofork',
                            '--print-address'], stdout=subprocess.PIPE,
                           stderr=subprocess.DEVNULL, text=True)
    programs.append(bus)
    environment['DBUS_SESSION_BUS_ADDRESS'] = bus.stdout.readline().strip()
    log = open(os.path.join(folder, 'log'), 'w+')
    try:
        for role, its_book in ('room', ''), ('first', book), ('second', ''):
            answer = os.path.join(folder, role)
            programs.append(subprocess.Popen(
                me + [network, '--as', role, its_book, answer],
                env=environment, stdout=log, stderr=log))
            if role == 'room':
                time.sleep(1)
                continue
            limit = time.time() + 15
            while not os.path.exists(answer) and time.time() < limit and \
                    programs[-1].poll() is None:
                time.sleep(0.1)
            if not os.path.exists(answer):
                log.seek(0)
                raise Exception('%s: no answer. %s' % (
                    role, log.read().strip().split('\n')[-1]))
            with open(answer) as text:
                seen.append(json.load(text))
        first, second = seen
        for who, one in ('the first', first), ('the second', second):
            assert not one['errors'], '%s: %s' % (who, one['errors'][0])
        assert second['file'], 'the second still waits for the book'
        with open(second['file'], 'rb') as arrived:
            assert arrived.read() == content, 'not the same book'
        for key in 'kind', 'pages', 'bookmarks':
            assert first[key] == second[key], '%s: %s here, %s there' % (
                key, first[key], second[key])
        assert first['bookmarks'], 'no bookmark on the first'
        assert not second['waiting'], 'the message "Please wait" stays'
        result = 'ok'
    except Exception as error:
        result = 'BUG: %s' % error
    for program in reversed(programs):
        program.kill()
        program.wait()
    log.close()
    print('%-40s %s' % (what, result), flush=True)
    return result == 'ok'


def pdf():
    """The smallest book with two pages that Evince opens."""
    parts = [b'<</Type/Catalog/Pages 2 0 R>>',
             b'<</Type/Pages/Count 2/Kids[3 0 R 4 0 R]>>'] + \
            [b'<</Type/Page/Parent 2 0 R/MediaBox[0 0 300 400]>>'] * 2
    text, places = b'%PDF-1.4\n', []
    for number, part in enumerate(parts, 1):
        places.append(len(text))
        text += b'%d 0 obj%s endobj\n' % (number, part)
    table = b'xref\n0 5\n0000000000 65535 f \n' + b''.join(
        b'%010d 00000 n \n' % place for place in places)
    return text + table + b'trailer<</Size 5/Root 1 0 R>>\n' \
        b'startxref\n%d\n%%%%EOF\n' % len(text)


def main():
    lines = ''.join(PAGE % number for number in range(6000)).encode()
    checks = [
        ('a short text', 'book.txt', lines[:4501]),
        ('exactly two pieces of 4096 bytes', 'book.txt', lines[:8192]),
        ('a long text', 'book.txt', lines),
        ('a PDF', 'book.pdf', pdf()),
        ('a name with a space and an accent', 'mi baúl.txt', lines[:4501])]
    with ThreadPoolExecutor() as together:
        good = list(together.map(lambda one: check(*one), checks))
    sys.exit(0 if all(good) else 1)


if '--as' in sys.argv:
    role, its_book, answer = sys.argv[-3:]
    if role == 'room':
        room()
    else:
        reader(os.path.abspath(sys.argv[1]), sys.argv[2], its_book, answer)
else:
    try:
        import dbus.mainloop.glib
        import gi
        for library, version in ('Gtk', '3.0'), ('SugarExt', '1.0'), \
                ('TelepathyGLib', '0.12'), ('EvinceDocument', '3.0'):
            gi.require_version(library, version)
        import sugar3
    except (ImportError, ValueError) as error:
        print('could not run: %s' % error)
        sys.exit(77)
    main()
