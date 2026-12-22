#!/usr/bin/python3
"""D59 parser — analyse the guest's cProfile dump (session exec -> first
window). Prints: header, raw top-25 by cumulative and by tottime, an
import-vs-runtime classification (heuristic, disclosed), the top-25
runtime functions by cumulative, and the named startup functions of
interest. Usage: d59-parse.py <profile.bin>

Classification heuristic (cProfile has no phase info):
- IMPORT class: '<module>' frames (module bodies), importlib/frozen
  machinery, zipimport, codecs/encodings, and the GI loader surface
  (gi.repository.__getattr__, _gi.*, require_version, GType/typelib
  registration helpers). Some _gi.* calls are runtime object creation
  and get counted here — disclosed as a heuristic.
- RUNTIME class: everything else.
Subtotals use tottime (additive); cum shown per-function with the
caveat that a function called from both phases carries both.
"""
import pstats
import re
import sys

IMPORT_RE = re.compile(
    r'(importlib|_bootstrap|frozen_importlib|zipimport|^_imp$|encodings|'
    r'codecs|__import__|exec_module|_find_and_load|_load_unlocked|'
    r'module_from_spec|module_from_spec|gi\.repository|^_gi\.|'
    r'require_version|_typeinfo|_check_sizes|g_type_register|'
    r'RegisteredMethod|__getattr__|^load_typelib|_pygobject)'
)


def is_import(fc):
    fname, lname, name = fc
    if name == '<module>':
        return True
    if 'importlib' in fname or 'frozen_importlib' in fname:
        return True
    if IMPORT_RE.search(name):
        return True
    return False


def main():
    path = sys.argv[1]
    s = pstats.Stats(path)
    stats = s.stats

    total_calls = sum(v[1] for v in stats.values())
    total_tt = sum(v[2] for v in stats.values())
    print('== HEADER ==')
    print('profile: %s' % path)
    print('unique (func,line) entries: %d' % len(stats))
    print('primitive calls: %d' % total_calls)
    print('sum of tottime over all entries: %.3f s' % total_tt)
    print()

    def fmt(key, v):
        cc, nc, tt, ct, callers = v
        return ('%8.3f cum %8.3f self %7d nc  %-45s %s:%d'
                % (ct, tt, nc, key[2], key[0], key[1]))

    print('== TOP 25 BY CUMULATIVE (raw) ==')
    for k, v in sorted(stats.items(), key=lambda kv: -kv[1][3])[:25]:
        print(fmt(k, v))
    print()

    print('== TOP 25 BY TOTTIME (raw) ==')
    for k, v in sorted(stats.items(), key=lambda kv: -kv[1][2])[:25]:
        print(fmt(k, v))
    print()

    imp_tt = sum(v[2] for k, v in stats.items() if is_import(k))
    run_tt = total_tt - imp_tt
    print('== PHASE SPLIT (tottime, heuristic) ==')
    print('import-class tottime: %.3f s (%.1f%%)'
          % (imp_tt, 100.0 * imp_tt / total_tt if total_tt else 0))
    print('runtime-class tottime: %.3f s (%.1f%%)'
          % (run_tt, 100.0 * run_tt / total_tt if total_tt else 0))
    print()

    print('== TOP 25 RUNTIME (non-import-class) BY CUMULATIVE ==')
    n = 0
    for k, v in sorted(stats.items(), key=lambda kv: -kv[1][3]):
        if is_import(k):
            continue
        print(fmt(k, v))
        n += 1
        if n >= 25:
            break
    print()

    print('== TOP 25 RUNTIME (non-import-class) BY TOTTIME ==')
    n = 0
    for k, v in sorted(stats.items(), key=lambda kv: -kv[1][2]):
        if is_import(k):
            continue
        print(fmt(k, v))
        n += 1
        if n >= 25:
            break
    print()

    print('== NAMED STARTUP FUNCTIONS ==')
    pats = ['main', '_begin_desktop_startup', 'homewindow', 'get_instance',
            'UIService', 'session_manager', 'setup_frame', 'unfreeze',
            'launcher', 'keyhandler', 'gesturehandler', 'journalactivity',
            'setup_journal', 'show', 'start']
    for k, v in sorted(stats.items(), key=lambda kv: -kv[1][3]):
        name = k[2]
        if any(p.lower() in name.lower() for p in pats):
            print(fmt(k, v))


if __name__ == '__main__':
    main()