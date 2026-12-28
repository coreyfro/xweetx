# SPDX-License-Identifier: GPL-2.0-or-later
# Native test of patches/v0.2/sugar-activity-turtleart/0003 (D107, A-316).
# Usage: python3 tools/qol/test-move-palettes-startup-scroll.py PATH/TO/turtleart-activity-220
# Loads TurtleArt/tawindow.py for real (the GTK/sugar siblings stubbed) and
# calls move_palettes the way the startup scroll does: status_spr is still
# None. The unpatched v220 raises AttributeError; the patched one returns.
import sys, os, types, warnings, importlib, importlib.util

warnings.simplefilter('ignore', SyntaxWarning)  # the 2019 source uses 'is' with literals

if len(sys.argv) != 2:
    print(__doc__ or 'usage: test-move-palettes-startup-scroll.py PATH/TO/turtleart-activity-220')
    sys.exit(2)
root = sys.argv[1]
turtle_dir = os.path.join(root, 'TurtleArt')
if not os.path.isfile(os.path.join(turtle_dir, 'tawindow.py')):
    print('no TurtleArt/tawindow.py under ' + root)
    sys.exit(2)

# A synthetic package so the relative imports resolve without running
# TurtleArt/__init__.py (which pulls in the whole activity).
pkg = types.ModuleType('TA_pkg')
pkg.__path__ = [turtle_dir]
sys.modules['TA_pkg'] = pkg

REAL = {'TA_pkg', 'TA_pkg.tawindow'}


class _Dummy:
    def __init__(self, *a, **k):
        pass

    def __call__(self, *a, **k):
        return self

    def __getattr__(self, n):
        return _Dummy()


class _StubModule(types.ModuleType):
    def __getattr__(self, name):
        if name.startswith('__'):
            raise AttributeError(name)
        c = type(name, (_Dummy,), {})
        setattr(self, name, c)
        return c


class Finder:
    def find_spec(self, name, path, target=None):
        if name in REAL:
            return None
        if (name == 'gi' or name.startswith('gi.') or name == 'cairo'
                or name.startswith('TA_pkg.')):
            return importlib.util.spec_from_loader(name, self)
        return None

    def create_module(self, spec):
        m = _StubModule(spec.name)
        m.__path__ = []  # stub packages: submodule imports go through this Finder
        return m

    def exec_module(self, m):
        pass


sys.meta_path.insert(0, Finder())
tw = importlib.import_module('TA_pkg.tawindow')
TAWindow = tw.TurtleArtWindow

ok = True


def expect(name, cond):
    global ok
    print(('PASS ' if cond else 'FAIL ') + name)
    ok &= bool(cond)


# 1. the startup scroll in a right-to-left window: status_spr is None.
w = TAWindow.__new__(TAWindow)
w.status_spr = None
w.palette_views = []
try:
    w.move_palettes(3, 4)
    expect('move_palettes with status_spr None returns cleanly (the startup scroll)', True)
except AttributeError as e:
    expect('move_palettes with status_spr None returns cleanly (the startup scroll): %r' % (e,), False)

# 2. the normal path is untouched: palettes and sprite both move.
class FakeSpr:
    save_xy = (10, 20)

    def __init__(self):
        self.moved = None

    def move(self, xy):
        self.moved = xy


class FakePal:
    def __init__(self):
        self.moved = None

    def move(self, x, y):
        self.moved = (x, y)


w2 = TAWindow.__new__(TAWindow)
spr, pal = FakeSpr(), FakePal()
w2.status_spr = spr
w2.palette_views = [pal]
w2.move_palettes(5, 7)
expect('palette moved to (5, 7)', pal.moved == (5, 7))
expect('status sprite moved to save_xy + (5, 7)', spr.moved == (15, 27))

print('python', sys.version.split()[0])
sys.exit(0 if ok else 1)