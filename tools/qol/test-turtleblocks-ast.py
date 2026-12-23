# SPDX-License-Identifier: GPL-2.0-or-later
# Native test of patches/global/sugar-activity-turtleart/0001 on Python 3.14 (the image's version).
# Usage: uv run --python 3.14 python tools/qol/test-turtleblocks-ast.py PATH/TO/turtleart-activity-220
# Native test (Python 3.14) of the TurtleBlocks v220 ast.Constant patch: the functions that crashed or
# would crash on 3.14 (tatype.get_type on AST nodes, taprimitive.value_to_ast, codegen.to_source).
# GTK-heavy sibling modules are stubbed; the logic under test is imported for real.
import sys, types, ast, importlib
root = sys.argv[1]; sys.path.insert(0, root)
class _Dummy:
    def __init__(self, *a, **k): pass
    def __call__(self, *a, **k): return self
    def __getattr__(self, n): return _Dummy()
class _StubModule(types.ModuleType):
    def __getattr__(self, name):
        if name.startswith('__'): raise AttributeError(name)
        c = type(name, (_Dummy,), {}); setattr(self, name, c); return c
REAL = {'TurtleArt', 'TurtleArt.tatype', 'TurtleArt.taprimitive', 'TurtleArt.util',
        'TurtleArt.util.codegen', 'TurtleArt.util.ast_extensions', 'TurtleArt.taconstants'}
class Finder:
    def find_spec(self, name, path, target=None):
        if name.startswith('TurtleArt.') and name not in REAL:
            return importlib.util.spec_from_loader(name, self)
    def create_module(self, spec): return _StubModule(spec.name)
    def exec_module(self, m):
        if m.__name__ == 'TurtleArt.taconstants': m.CONSTANTS = {}
import importlib.util; sys.meta_path.insert(0, Finder())
from TurtleArt import tatype, taprimitive
from TurtleArt.util import codegen
ok = True
def expect(name, cond):
    global ok; print(('PASS ' if cond else 'FAIL ') + name); ok &= bool(cond)
def safe(f):
    try: return f()
    except Exception as e: return e
r = safe(lambda: tatype.get_type(ast.Constant(value=360)))
expect('get_type(number node) -> (TYPE_INT, True)  [the crash site, repeat 360]', r == (tatype.TYPE_INT, True))
r = safe(lambda: tatype.get_type(ast.Constant(value=2.5)))
expect('get_type(float node) -> (TYPE_FLOAT, True)', r == (tatype.TYPE_FLOAT, True))
r = safe(lambda: tatype.get_type(ast.Constant(value='hello')))
expect('get_type(string node) -> (a string type, True)', isinstance(r, tuple) and r[1] is True)
r = safe(lambda: tatype.get_type(360))
expect('get_type(plain int) still TYPE_INT', r == (tatype.TYPE_INT, False))
r = safe(lambda: taprimitive.value_to_ast(5))
expect('value_to_ast(5) is a Constant 5', isinstance(r, ast.Constant) and r.value == 5)
r = safe(lambda: taprimitive.value_to_ast('abc'))
expect("value_to_ast('abc') is a Constant 'abc'", isinstance(r, ast.Constant) and r.value == 'abc')
r = safe(lambda: codegen.to_source(ast.parse('steps = 360\nsize = 2.5\nname = "hi"')))
expect('codegen writes numbers and strings back (no calls: visit_Call is pre-3.5, see notes)', isinstance(r, str) and '360' in r and '2.5' in r and "'hi'" in r)
print('python', sys.version.split()[0]); sys.exit(0 if ok else 1)
