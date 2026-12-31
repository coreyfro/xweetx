#!/usr/bin/env python3
"""Two players share Memorize: does the second one get the board?

    xvfb-run -a dbus-run-session -- python3 test-memorize-sharing.py FOLDER

FOLDER holds the source of Memorize. Needs GTK and the Sugar toolkit. Both players
are real Memorize windows in this one program; only the network between them is
a stand-in, which passes everything on as JSON text, as the real one does.
One line per check: "ok" or "BUG" and what went wrong. Exit status 0: no bug,
77: could not run, because GTK or the toolkit is missing.
"""
import json
import logging
import os
import shutil
import sys
import tempfile
import traceback


class Fake:
    def __init__(self, **values):
        self.__dict__.update(values)


HOME = tempfile.mkdtemp(prefix='memorize-')
os.environ['SUGAR_ACTIVITY_ROOT'] = HOME
os.environ['SUGAR_BUNDLE_PATH'] = os.path.abspath(sys.argv[1])
os.environ['SUGAR_BUNDLE_ID'] = 'org.laptop.Memorize'
os.environ['SUGAR_HOME'] = HOME
for folder in 'instance', 'data', 'tmp':
    os.mkdir(os.path.join(HOME, folder))
sys.path.insert(0, os.path.abspath(sys.argv[1]))

logging.disable(logging.CRITICAL)
try:
    import gi
    gi.require_version('Gtk', '3.0')
    gi.require_version('SugarExt', '1.0')
    from gi.repository import GLib, GObject, Gtk
    from sugar3.activity import activity, widgets
except (ImportError, ValueError) as error:
    print('could not run: %s' % error)
    sys.exit(77)


class Window(Gtk.Window):
    """In place of Sugar's Activity: a window that knows who opened it."""

    __gsignals__ = {'shared': (GObject.SignalFlags.RUN_FIRST, None, ()),
                    'joined': (GObject.SignalFlags.RUN_FIRST, None, ())}

    def __init__(self, handle):
        Gtk.Window.__init__(self)
        self.handle = handle
        self.metadata = {'title': 'Memorize'}

    def set_toolbar_box(self, box):
        self.toolbar_box = box

    def get_toolbar_box(self):
        return self.toolbar_box

    def set_canvas(self, canvas):
        self.add(canvas)

    def get_canvas(self):
        return self.get_child()


class Network(GObject.GObject):
    """In place of CollabWrapper: hands messages to the other player."""

    __gsignals__ = {
        'message': (GObject.SignalFlags.RUN_FIRST, None, (object, object)),
        'joined': (GObject.SignalFlags.RUN_FIRST, None, ()),
        'buddy_joined': (GObject.SignalFlags.RUN_FIRST, None, (object,)),
        'buddy_left': (GObject.SignalFlags.RUN_FIRST, None, (object,))}

    def __init__(self, window):
        GObject.GObject.__init__(self)
        self.window = window
        self.other = None
        nick, colour, leader = window.handle
        self.buddy = Fake(props=Fake(nick=nick, color=colour, key=nick))
        self.props = Fake(owner=self.buddy, leader=leader)

    def setup(self):
        pass

    def post(self, message):
        if self.other:
            self.other.emit('message', self.buddy,
                            json.loads(json.dumps(message)))


class Button(Gtk.ToolItem):
    def __init__(self, *args, **kwargs):
        Gtk.ToolItem.__init__(self)


activity.Activity = Window
widgets.ActivityToolbarButton = widgets.StopButton = Button
import collabwrapper
collabwrapper.CollabWrapper = Network
import activity as memorize

errors = []


def remember(kind, value, trace):
    where = traceback.extract_tb(trace)[-1]
    errors.append('%s: %s (%s, line %s)' % (
        kind.__name__, value, os.path.basename(where.filename), where.lineno))


def wait(seconds):
    GLib.timeout_add(int(seconds * 1000), Gtk.main_quit)
    Gtk.main()


def join(first, second):
    """What happens when the second player clicks "Join"."""
    first._collab.other, second._collab.other = second._collab, first._collab
    first._collab.emit('buddy_joined', second._collab.buddy)
    board = json.dumps(first.get_data())
    second._collab.emit('buddy_joined', first._collab.buddy)
    second.emit('joined')
    GLib.idle_add(lambda: second.set_data(json.loads(board)))
    wait(1)


def cards(player):
    """What the player sees: for each card its text or picture, and if open."""
    board = []
    for number, widget in sorted(player.table.id2cd.items()):
        card = player.game.model.grid[number]
        picture = card.get('img')
        if picture:
            path = os.path.join(player.table.data['pathimg'], picture)
            assert os.path.exists(path), 'the picture %s is missing' % picture
        assert widget.get_parent() is player.table.table, 'not on the table'
        board.append((card.get('char'), picture, card['state'],
                      widget.is_flipped()))
    assert board, 'no cards'
    return board


def turn(player):
    return player.game.current_player.props.nick


def same(first, second):
    assert cards(second) == cards(first), 'the boards differ'
    assert turn(first) == turn(second), "%s's turn here, %s's there" % (
        turn(first), turn(second))
    assert not errors, errors[0]


def open_card(player, number):
    player.game.card_flipped(None, number)
    wait(0.3)


def pair(player):
    """Two cards that belong together, one of each half."""
    grid = player.game.model.grid
    for one in range(len(grid)):
        for two in range(len(grid) - 1, one, -1):
            if grid[one].get('pairkey') == grid[two].get('pairkey'):
                return one, two


def check(what, names=('Alpha', 'Bravo'), before=None, after=None):
    del errors[:]
    first = memorize.MemorizeActivity((names[0], '#CC0000,#FCE94F', True))
    second = memorize.MemorizeActivity((names[1], '#3465A4,#73D216', False))
    result = 'ok'
    try:
        wait(0.3)
        if before:
            before(first)
            wait(1)
        join(first, second)
        same(first, second)
        if after:
            after(first, second)
            same(first, second)
    except Exception as error:
        result = 'BUG: %s' % (errors[0] if errors else error)
    print('%-52s %s' % (what, result), flush=True)
    first.destroy()
    second.destroy()
    wait(0.3)
    return result == 'ok'


def demo(name, size=4):
    path = os.path.join(sys.argv[1], 'demos', name)
    return lambda player: player.change_game(None, path, size, 'demo',
                                             'Test', '#CC0000,#FCE94F')


def play(first, second):
    one, two = pair(first)
    open_card(first, one)
    same(first, second)
    open_card(first, two)
    same(first, second)
    assert cards(first)[one][2] not in ('0', '1'), 'the pair does not count'


def main():
    sys.excepthook = remember
    good = [
        check('join the first game'),
        check('join, then the first player opens a pair', after=play),
        check('join after the first player changed the size',
              before=lambda one: one.change_game(None, None, 6, 'size')),
        check('join after "Restart"',
              before=lambda one: one.change_game(None, None, None, 'reset')),
        check('the first player changes the game later',
              after=lambda one, two: (demo('letters.zip')(one), wait(1))),
        check('the second player changes the game later',
              after=lambda one, two: (demo('letters.zip')(two), wait(1))),
        check('the first player presses "Restart" later',
              after=lambda one, two: (
                  one.change_game(None, None, None, 'reset'), wait(1))),
        check('the name of the second comes first', names=('Zoe', 'Bob')),
        check('and then a pair', names=('Zoe', 'Bob'), after=play),
    ]
    return 0 if all(good) else 1


try:
    status = main()
finally:
    shutil.rmtree(HOME)
sys.exit(status)
