#!/usr/bin/env python3
"""A friend shares an activity: does the Neighborhood still show the friend?

    xvfb-run -a dbus-run-session -- python3 test-neighborhood-shares.py \\
        [JARABE_FOLDER [PRESENCESERVICE.PY]]

JARABE_FOLDER is the "src" folder of Sugar, which holds jarabe; without it the
installed Sugar is tested. The Neighborhood screen and the list behind it are
the real ones; only the network is a stand-in, which says what the real one
would say. One line per check: "ok" or "BUG" and what went wrong. Exit status
0: no bug, 1: a bug, 77: could not run, because GTK or Sugar is missing.
"""
import atexit
import logging
import os
import sys
import tempfile
import types

HOME = tempfile.mkdtemp(prefix='neighborhood-')
os.environ.update(HOME=HOME, GSETTINGS_BACKEND='memory')
if len(sys.argv) > 1:
    sys.path.insert(0, os.path.abspath(sys.argv[1]))
logging.disable(logging.CRITICAL)
try:
    import gi
    for name, version in (('Gtk', '3.0'), ('Gdk', '3.0'),
                          ('TelepathyGLib', '0.12'), ('SugarExt', '1.0')):
        gi.require_version(name, version)
    from gi.repository import GObject, Gtk
    from dbus.mainloop.glib import DBusGMainLoop
    DBusGMainLoop(set_as_default=True)
    from jarabe.model import buddy, bundleregistry, neighborhood, shell
    from jarabe.desktop import homewindow   # noqa: F401 (must come first)
    from jarabe.desktop import meshbox
except (ImportError, ValueError) as error:
    print('could not run: %s' % error)
    sys.exit(77)

ICON = os.path.join(HOME, 'icon.svg')
with open(ICON, 'w') as svg:
    svg.write('<svg xmlns="http://www.w3.org/2000/svg" width="55" '
              'height="55"><path d="M9 9h30v30z"/></svg>')
KNOWN = 'org.laptop.sugar.ReadActivity'
ALPHA = 'alpha@xo'


class Bundle:
    def get_name(self): return 'Read'
    def get_icon(self): return ICON
    def get_bundle_id(self): return KNOWN
    def get_max_participants(self): return 0


class Network(neighborhood._Account):
    """In place of the connection to the other XOs."""

    def __init__(self):
        GObject.GObject.__init__(self)
        self.object_path = '/salut/test'


class Shell(GObject.GObject):
    def add_shared_activity(self, activity_id, color): pass
    def remove_shared_activity(self, activity_id): pass


class Observer:
    def __init__(self, box): pass
    def listen(self): pass


class Owner(buddy.BaseBuddyModel):
    def is_owner(self): return True


the_shell = Shell()
shell.get_model = lambda: the_shell
bundleregistry.get_registry = lambda: types.SimpleNamespace(
    get_bundle=lambda name: Bundle() if name == KNOWN else None)
meshbox.NetworkManagerObserver = Observer
owner = Owner(nick='Bravo')
owner.props.color = neighborhood.XoColor('#3465A4,#73D216')
neighborhood.get_owner_instance = meshbox.get_owner_instance = lambda: owner


class Screen:
    """A new Neighborhood with one friend, Alpha."""

    def __init__(self):
        no_accounts = types.SimpleNamespace(Get=lambda *a, **k: None)
        real = neighborhood.dbus.Interface
        neighborhood.dbus.Interface = lambda *a, **k: no_accounts
        bus = neighborhood.dbus.Bus
        neighborhood.dbus.Bus = lambda: types.SimpleNamespace(
            get_object=lambda *a: None)
        try:
            self.model = neighborhood.Neighborhood()
        finally:
            neighborhood.dbus.Interface, neighborhood.dbus.Bus = real, bus
        self.network = Network()
        self.model._connect_to_account(self.network)
        neighborhood._model = self.model
        toolbar = types.SimpleNamespace(
            connect=lambda *a: None,
            search_entry=types.SimpleNamespace(connect=lambda *a: None))
        self.box = meshbox.MeshBox(toolbar)
        self.window = Gtk.Window()
        self.window.add(self.box)
        self.network.emit('buddy-added', ALPHA, 'Alpha', 2)
        self.network.emit('buddy-updated', ALPHA,
                          {'key': b'alpha', 'color': '#CC0000,#FCE94F'})

    def share(self, kind, *order, **more):
        """The parts of the message may arrive in any order."""
        parts = {
            'added': ('activity-added', 1, 'room'),
            'current': ('current-activity-updated', ALPHA, 'room'),
            'properties': ('activity-updated', 'room', dict(
                {'type': kind, 'name': 'A book', 'private': False}, **more))}
        for part in order or ('added', 'properties', 'current'):
            self.network.emit(*parts[part])

    def sees(self):
        """Who and what can be seen, besides the owner."""
        found = []

        def look(widget):
            if isinstance(widget, meshbox.BuddyIcon):
                if widget._buddy is not owner:
                    found.append(widget._buddy.props.nick)
            elif isinstance(widget, meshbox._ActivityIcon):
                found.append('activity')
            elif isinstance(widget, Gtk.Container):
                widget.forall(look)

        look(self.box)
        return sorted(found)


errors = []
sys.excepthook = lambda kind, error, trace: errors.append(
    '%s: %s' % (kind.__name__, error))
atexit.register(lambda: errors and print('stopped: ' + '; '.join(errors)))
result = 0


def check(what, want, got):
    global result
    good = got == want and not errors
    seen = ', '.join(got) if isinstance(got, list) else ''
    result |= not good
    print('%s  %s%s' % ('ok ' if good else 'BUG', what, '' if good else
                        ' -- seen: %s%s' % (seen or 'nothing', ''.join(
                            '; ' + error for error in errors))))
    errors.clear()


BOTH = ['Alpha', 'activity']
COLOR = {'color': '#CC0000,#FCE94F'}

screen = Screen()
check('a friend is there', ['Alpha'], screen.sees())
screen.share(KNOWN, **COLOR)
check('the friend shares an activity', BOTH, screen.sees())
screen.network.emit('current-activity-updated', ALPHA, '')
check('and goes on with something else', BOTH, screen.sees())

screen = Screen()
screen.share(KNOWN, 'added', 'current', 'properties', **COLOR)
check('the same, told in another order', BOTH, screen.sees())
screen.network.emit('buddy-removed', ALPHA)
screen.network.emit('activity-removed', 'room')
check('the friend switches off while sharing', [], screen.sees())

screen = Screen()
screen.share(KNOWN, 'added', 'current', 'properties')
check('a shared activity without a color', BOTH, screen.sees())

screen = Screen()
screen.share('org.example.NotHere')
check('an activity that is not installed here', ['Alpha'], screen.sees())
screen.share('org.example.NotHere', 'current')
screen.network.emit('current-activity-updated', ALPHA, '')
check('and after the friend has left it', ['Alpha'], screen.sees())

if len(sys.argv) > 2:                       # the sending side
    import importlib.util
    spec = importlib.util.spec_from_file_location('presence', sys.argv[2])
else:
    import importlib.util
    spec = importlib.util.find_spec('sugar3.presence.presenceservice')
service = importlib.util.module_from_spec(spec)
spec.loader.exec_module(service)
sent = {}


class Shared(GObject.GObject):
    joined = False

    def __init__(self, account, connection, properties):
        GObject.GObject.__init__(self)
        sent.update(properties)
        self.props = types.SimpleNamespace(joined=False)

    def share(self, *callbacks): pass


service.Activity = Shared
service.get_connection_manager = lambda: types.SimpleNamespace(
    get_preferred_connection=lambda: ('/account', 'connection'))
service.PresenceService().share_activity(types.SimpleNamespace(
    metadata={'title': 'A book'}, get_id=lambda: 'room',
    get_bundle_id=lambda: KNOWN))
check('a Journal entry without a color is shared with one', True,
      bool(sent.get('color')))
sys.exit(result)
