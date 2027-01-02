#!/usr/bin/env python3
"""Show each Sugar bug, or show that it is gone.

    python3 test-fixes.py FOLDER [BUG ...]

FOLDER holds the source of sugar, sugar-toolkit-gtk3, calculate-activity,
turtleart-activity, memorize-activity and read-activity, each in a folder of
that name. No Sugar and no screen are needed: the test takes single functions out of the source and calls them with
simple stand-ins. One line per bug: "ok" or "BUG" and what went wrong.
Exit status: 0 if there is no bug. With names of bugs, only those are tried.
"""

import ast
import locale
import logging
import os
import re
import subprocess
import sys
import tempfile
import zipfile
from types import SimpleNamespace as Fake
from unittest.mock import MagicMock

FOLDER = sys.argv[1]
logging.disable(logging.CRITICAL)


def source(path):
    with open(os.path.join(FOLDER, path), encoding='utf-8') as f:
        return f.read()


def function(path, name, **names):
    """Take the function called NAME out of a file; NAMES is what it can see."""
    for node in ast.walk(ast.parse(source(path))):
        if isinstance(node, ast.FunctionDef) and node.name == name:
            names['logging'] = logging
            names['os'] = os
            exec(ast.unparse(node), names)
            return names[name]
    raise LookupError('%s has no function %s' % (path, name))


def test_network():
    path = 'sugar-toolkit-gtk3/src/sugar3/network.py'
    for line in source(path).splitlines():
        if line.startswith('from http.server'):
            exec(line)


def test_key():
    """Make a key exactly as the intro does, then read it as the profile does."""
    for line in source('sugar/src/jarabe/intro/window.py').splitlines():
        if 'ssh-keygen' in line:
            command = line.split('"')[1]
    with tempfile.TemporaryDirectory() as folder:
        subprocess.run(command % os.path.join(folder, 'owner.key'),
                       shell=True, check=True, capture_output=True)
        read_key = function('sugar-toolkit-gtk3/src/sugar3/profile.py',
                            '_load_pubkey',
                            env=Fake(get_profile_path=lambda: folder))
        assert read_key(None), 'the profile cannot read the key'


def test_unknown_bundle():
    registry = Fake(get_bundle=lambda bundle_id: None)
    get_bundle = function('sugar/src/jarabe/journal/bundlelauncher.py',
                          'get_bundle',
                          bundleregistry=Fake(get_registry=lambda: registry))
    assert get_bundle(bundle_id='org.example.Missing') is None


def test_open_twice():
    starting = Fake(get_window=lambda: None)
    model = Fake(get_activity_by_id=lambda activity_id: starting)
    launch = function('sugar/src/jarabe/journal/misc.py', 'launch',
                      shell=Fake(get_model=lambda: model),
                      ContentBundle=type(None), Gtk=MagicMock(),
                      # only in XWEETX's longer version of the fix
                      _pending_key=MagicMock(), _pending_launches={})
    launch(MagicMock(), activity_id='1')


def digits(language, text):
    old = os.environ.get('LANG')
    os.environ['LANG'] = language
    try:
        names = {}
        exec(source('calculate-activity/numerals.py'), names)
        return names['standard'](text)
    finally:
        os.environ['LANG'] = old or 'C'


def test_digits():
    for language, first in (('ar_EG.utf8', 0x660), ('fa_IR.utf8', 0x6f0),
                            ('kn_IN.utf8', 0xce6)):
        typed = ''.join(chr(first + i) for i in range(10))
        read = digits(language, typed)
        assert read == '0123456789', '%s: %s is read as %s' % (
            language, typed, read)


def test_times():
    """The keys for times and divided by, in every translation."""
    operators = next(
        ast.literal_eval(node.value)
        for node in ast.walk(ast.parse(source('calculate-activity/astparser.py')))
        if isinstance(node, ast.Assign) and
        getattr(node.targets[0], 'id', '') == 'DIADIC_OPS')
    wrong = []
    folder = os.path.join(FOLDER, 'calculate-activity/po')
    for name in sorted(os.listdir(folder)):
        if not name.endswith('.po'):
            continue
        texts = dict(re.findall(r'^msgid "(.*)"\nmsgstr "(.*)"$',
                                source('calculate-activity/po/' + name), re.M))
        keys = MagicMock()
        function('calculate-activity/mathlib.py', '_setup_i18n',
                 locale=locale, _=lambda text: texts.get(text) or text)(keys)
        for sign in (keys.mul_sym, keys.div_sym):
            if sign not in operators:
                wrong.append('%s %s' % (name[:-3], sign))
    assert not wrong, 'not understood: ' + ', '.join(wrong)


def test_right_to_left():
    move = function('turtleart-activity/TurtleArt/tawindow.py',
                    'move_palettes')
    move(Fake(status_spr=None, palette_views=[]), 0, 0)


def test_numbers():
    """Only Python 3.14 and newer show this bug."""
    make = function('turtleart-activity/TurtleArt/taprimitive.py',
                    'value_to_ast', ast=ast, Primitive=type(None))
    get_type = function('turtleart-activity/TurtleArt/tatype.py', 'get_type',
                        ast=ast, TYPE_INT='int', Color=type(None),
                        Media=type(None), Vector=type(None))
    assert get_type(make(360)) == ('int', True)


def test_second_player():
    """The joining side of Memorize opens the game that was shared."""
    path = 'memorize-activity/activity.py'
    receive = function(path, '_change_game_receiver',
                       __file__=os.path.join(FOLDER, path))
    model = Fake(data={}, read=lambda name: zipfile.ZipFile(name).close())
    receive(Fake(game=Fake(model=model, load_remote=MagicMock())),
            'demo', [], {'game_file': '/home/alpha/addition.zip'}, None)


def test_second_reader():
    """The joining side of Read asks where the shared book is."""
    def accept(*args, **kwargs):    # as dbus-python does in Python 3
        if 'utf8_strings' in kwargs:
            raise TypeError("unexpected keyword argument 'utf8_strings'")
        return Struct(('127.0.0.1', 8080))

    class Struct(tuple):
        pass

    ask = function('read-activity/readactivity.py', '_get_connection_params',
                   TelepathyGLib=MagicMock(), _logger=logging,
                   dbus=Fake(Struct=Struct))
    tubes = MagicMock()
    tubes.__getitem__.return_value.AcceptStreamTube = accept
    room = Fake(telepathy_tubes_chan=tubes)
    assert ask(Fake(shared_activity=room), 1) == ('127.0.0.1', 8080)


def test_urllib_request():
    """The imports of a file load what the file uses."""
    for name in 'network.py', 'bundle/contentbundle.py':
        path = 'sugar-toolkit-gtk3/src/sugar3/' + name
        imports = [line for line in source(path).splitlines()
                   if line.startswith('import urllib')]
        subprocess.run([sys.executable, '-S', '-c', '\n'.join(
            imports + ['urllib.request'])], check=True, capture_output=True)


def test_share_with_a_color():
    """A Journal entry without a color is shared; what do the others hear?"""
    heard = {}

    def shared(account, connection, properties):
        heard.update(properties)
        return MagicMock(props=Fake(joined=False))

    share = function('sugar-toolkit-gtk3/src/sugar3/presence/'
                     'presenceservice.py', 'share_activity', Activity=shared,
                     get_color=lambda: Fake(to_string=lambda: '#1,#2'),
                     get_connection_manager=lambda: Fake(
                         get_preferred_connection=lambda: ('a', 'c')))
    share(MagicMock(_activity_cache=None),
          MagicMock(metadata={'title': 'A book'}))
    assert heard['color'], 'it is shared without a color'


def test_friend_without_a_color():
    """Somebody shares an activity without a color."""
    update = function('sugar/src/jarabe/model/neighborhood.py',
                      '__activity_updated_cb', bundleregistry=MagicMock(),
                      XoColor=str)
    activity = MagicMock(props=Fake(bundle=None))
    screen = MagicMock(_activities={'room': activity})
    update(screen, None, 'room',
           {'type': 'org.laptop.Read', 'name': 'A book', 'private': False})
    assert screen.emit.called


def test_process_title():
    """What Linux shows in ps and top; asked in a process of its own."""
    set_proc_title = function('sugar-toolkit-gtk3/src/sugar3/util.py',
                              'set_proc_title')
    child = os.fork()
    if child == 0:
        set_proc_title('Paint <1234>')
        with open('/proc/self/comm') as name:
            os._exit(name.read().strip() != 'Paint <1234>')
    assert os.waitpid(child, 0)[1] == 0, 'only the first letter arrives'


bugs = 0
for name, test in list(globals().items()):
    if name.startswith('test_') and name[5:] in (sys.argv[2:] or [name[5:]]):
        try:
            test()
            print('ok  ', name[5:])
        except Exception as error:
            print('BUG ', name[5:], '-', type(error).__name__, error)
            bugs += 1
sys.exit(bugs > 0)
