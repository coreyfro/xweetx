#!/usr/bin/env python3
"""Import one module; report where it came from + GType census. Usage: probe_import.py <module>"""
import sys, importlib, traceback

def census(mod):
    """Count GObject subclasses defined in mod and their registered type ids."""
    from gi.repository import GObject
    n = 0
    names = []
    for name in dir(mod):
        try:
            obj = getattr(mod, name)
        except Exception:
            continue
        if isinstance(obj, type) and issubclass(obj, GObject.Object) and obj is not GObject.Object:
            n += 1
            names.append(name)
    return n, names

modname = sys.argv[1]
try:
    m = importlib.import_module(modname)
except Exception:
    traceback.print_exc()
    print(f"RESULT IMPORT_FAIL {modname}")
    sys.exit(1)
origin = getattr(m, "__file__", "?")
kind = "SO" if origin.endswith(".so") else "PY"
extra = ""
if kind == "SO":
    try:
        n, names = census(m)
        extra = f" gtypes={n} [{','.join(sorted(names)[:12])}]"
    except Exception as e:
        extra = f" census_err={e}"
print(f"RESULT IMPORT_OK {modname} via {kind}{extra}")
