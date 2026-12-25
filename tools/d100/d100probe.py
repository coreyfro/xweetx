#!/usr/bin/env python3
"""D100 phase probe — where do the other ~12 seconds of an activity launch go?

Row: workshop/TASKS.md D100 (A-265; A-267 §4: with the zygote an activity
still burns ~10.4 s of CPU before its window — the biggest prize). Direction
(A-266 §4): the launch is BUSY, not waiting (~87-94 % of wall is CPU) — the
target is work to SKIP, not something slow to answer.

WHAT THIS IS
============
A timestamped-boundary instrument for the zygote child, installed at zygote
PRELOAD time by tools/d100/zygote-d100.py (zygote.py itself is NOT modified):
the wraps below patch module attributes of the already-imported sugar3/gtk
stack, so every forked child inherits them through sys.modules (the child
never re-imports sugar3). The probe is inert in the parent — the zygote never
launches — and records only in the child (pid check at the wrapped main()).

NO PROFILER. Boundaries are function wraps plus one __import__ timing
wrapper (≈1 µs per import call; a launch does a few hundred during main() —
milliseconds total, noted in the report). The cProfile run that explains the
largest phase is a SEPARATE, later step (the row's method), never inside a
timed run.

OUTPUT
======
[D100] lines on stderr. The zygote child dup2's fd 1/2 to the per-launch log
before main() runs, so the phase log lands in that log, grep '[D100]'.
Every boundary carries:
  wall = CLOCK_MONOTONIC seconds since child entry (t0)
  cpu  = process CPU seconds since child entry (time.process_time(); ~10 ms
         resolution on this kernel — USER_HZ; wall carries the precision)
  x11/dbus/abs = whether the process NOW holds a socket to X11-unix / a dbus
         path / an abstract socket (scanned from /proc/self/fd + /proc/net/unix
         at each boundary — the A-49 hazard tables, read-only)
The external clock is tools/xlaunchtime.py: READY→MAPPED brackets the whole
launch from outside; the probe's t0 is the child's first moment in main().
The fork→main() gap inside the zygote is syscalls only (~ms, uninstrumented).

PHASES (the row's list, mapped to hooks)
========================================
  child-entry            fork done, env+stdio set, first moment in main()
  main-entry             activityinstance.main() entered
  bundle-parse-done      ActivityBundle.__init__ (activity.info + command)
  activity-import-done   the activity's own module import (name detected from
                         argv; best effort — the summary lists every import)
  icon-theme / gtk-settings   first Gtk.IconTheme/Settings.get_default (if
                         the GI class attrs allow the wrap; else the
                         activity-init bracket covers them)
  window-create-begin/done    sugar3.graphics.window.Window.__init__ — GTK
                         window object created; the fd audit shows where the
                         X connection opens (theme/CSS load falls in here or
                         at first realize — the cProfile run names it)
  xsmp-session-begin/done     _ActivitySession.__init__ (SugarExt.ClientXSMP —
                         the session-manager connect; K42's SESSION_MANAGER
                         warning lives here)
  session-bus-connect    dbus.SessionBus() — each call, duration
  activityservice-init   ActivityService.__init__ — D-Bus name + export
  datastore-<op>         sugar3.datastore.datastore get/create/write/copy/
                         find/delete — each Journal D-Bus call, duration
  icon-render            GdkPixbuf.Pixbuf.new_from_file — first 3 + total
                         (the SVG/icon render path)
  activity-base-init-done  Activity.__init__ returned
  ctor+show-done         create_activity_instance returned (subclass init +
                         show); 'shown' fires inside it (Activity.show)
  main-loop-entry        run_main_loop() — startup work done, event loop in
  main-exit + IMPORT-SUMMARY  every import: name, wall, cpu; totals + top 20
(MAPPED itself comes from xlaunchtime.py, outside.)

SAFETY: every wrap is try/except — a probe failure logs [D100] wrap-miss and
the launch proceeds exactly as without the probe. The probe never raises into
sugar3 code paths it wraps (the wraps call through to the originals).
"""

import builtins
import os
import re
import sys
import time

_INSTALL_PID = os.getpid()
_child = None            # set in the child only
_imports = []            # (name, start_rel, end_rel, cpu_s)
_icons = []              # (filename, rel_end)
_bus_connects = []       # (rel_end, cpu_s)
_counts = {}             # phase -> call count
_first = {}              # phase -> first rel_end (for "first call" marks)

_CLASS_RE = re.compile(r'^[A-Za-z_][\w.]*\.[A-Z]\w*$')


def _wall():
    return time.monotonic()


def _cpu():
    return time.process_time()


def _boot():
    return time.clock_gettime(time.CLOCK_BOOTTIME)


def _emit(phase, detail=''):
    if _child is None:
        return
    w = _wall() - _child['t0_wall']
    c = _cpu() - _child['t0_cpu']
    x11, dbus, absn = _conn_state()
    sys.stderr.write('[D100] wall=%+.3f cpu=%.3f x11=%d dbus=%d abs=%d %s'
                     ' %s\n' % (w, c, x11, dbus, absn, phase, detail))
    try:
        sys.stderr.flush()
    except Exception:
        pass


def _conn_state():
    """(x11, dbus, abstract) socket families this process holds right now."""
    inodes = set()
    try:
        for fd in os.listdir('/proc/self/fd'):
            try:
                tgt = os.readlink('/proc/self/fd/' + fd)
            except OSError:
                continue
            if tgt.startswith('socket:['):
                inodes.add(tgt[8:-1])
    except OSError:
        return ('?', '?', '?')
    x11 = dbus = absn = 0
    try:
        with open('/proc/net/unix') as f:
            next(f, None)
            for line in f:
                parts = line.split()
                if len(parts) >= 7 and parts[6] in inodes:
                    path = parts[7] if len(parts) > 7 else ''
                    if 'X11-unix' in path:
                        x11 = 1
                    elif 'dbus' in path:
                        dbus = 1
                    elif path.startswith('@'):
                        absn = 1
    except OSError:
        pass
    return (x11, dbus, absn)


def _count(phase):
    _counts[phase] = _counts.get(phase, 0) + 1
    return _counts[phase]


def _wrap(obj, attr, phase, detail_fn=None, first_only=False):
    """Wrap obj.attr so entry/exit of phase is logged. Never breaks launch."""
    try:
        orig = getattr(obj, attr)
    except AttributeError:
        sys.stderr.write('[D100] wrap-miss %s.%s\n'
                         % (getattr(obj, '__name__', obj), attr))
        return False
    if getattr(orig, '_d100_wrapped', False):
        return True

    def wrapper(*a, **kw):
        if _child is None or (first_only and phase in _first):
            return orig(*a, **kw)
        n = _count(phase)
        t0w, t0c = _wall(), _cpu()
        det = ''
        if detail_fn is not None:
            try:
                det = detail_fn(*a, **kw) or ''
            except Exception:
                det = '<detail-failed>'
        if n == 1:
            _emit(phase + '-begin', det)
        try:
            r = orig(*a, **kw)
        except BaseException as e:
            _emit(phase + '-FAIL', 'after %.3fs: %s: %s'
                  % (_wall() - t0w, type(e).__name__, e))
            raise
        else:
            try:
                _first[phase] = _wall() - _child['t0_wall']
                _emit(phase + '-done',
                      ('%s ' % det if det else '')
                      + 'after %.3fs wall %.3fs cpu %.3fs (call %d)'
                      % (_wall() - t0w, _wall() - _child['t0_wall'],
                         _cpu() - t0c, n))
            except Exception:
                pass  # a probe formatting bug must NEVER kill the launch
            return r

    wrapper._d100_wrapped = True
    try:
        setattr(obj, attr, wrapper)
    except (AttributeError, TypeError) as e:
        sys.stderr.write('[D100] wrap-fail %s.%s: %s\n' % (obj, attr, e))
        return False
    return True


def _import_traced(name, globals=None, locals=None, fromlist=(), level=0):
    t0w, t0c = _wall(), _cpu()
    try:
        return _orig_import(name, globals, locals, fromlist, level)
    finally:
        _imports.append((name, t0w - _child['t0_wall'],
                         _wall() - _child['t0_wall'], _cpu() - t0c))


def _threads():
    """Thread count of this process (0 if unreadable)."""
    try:
        with open('/proc/self/status') as f:
            for line in f:
                if line.startswith('Threads:'):
                    return int(line.split()[1])
    except Exception:
        pass
    return -1


def _child_begin():
    global _child, _orig_import
    _child = {
        't0_wall': _wall(), 't0_cpu': _cpu(), 't0_boot': _boot(),
        'pid': os.getpid(),
    }
    # best-effort: the activity's module root from argv (calculate.Calculate)
    for a in sys.argv[1:]:
        if _CLASS_RE.match(a):
            _child['activity_module'] = a.rsplit('.', 1)[0]
            break
    _orig_import = builtins.__import__
    builtins.__import__ = _import_traced
    # D100 diag: SIGUSR1 dumps every thread's Python stack to stderr (the
    # per-launch log) — the way to see WHERE a forked child is stuck.
    try:
        import faulthandler
        import signal as _signal
        faulthandler.register(_signal.SIGUSR1, all_threads=True)
    except Exception:
        pass
    _emit('child-entry', 'pid=%d threads=%d argv=%r'
          % (os.getpid(), _threads(), sys.argv[1:]))


def _import_summary():
    n = len(_imports)
    if not n:
        return
    total_cpu = sum(i[3] for i in _imports)
    span = max(i[2] for i in _imports)
    sys.stderr.write('[D100] IMPORT-SUMMARY n=%d span=%.3f cpu_sum=%.3f '
                     '(cpu_sum double-counts nested; wall span is the phase)\n'
                     % (n, span, total_cpu))
    top = sorted(_imports, key=lambda i: -i[3])[:20]
    for name, s, e, c in top:
        sys.stderr.write('[D100] import TOP %-40s wall=%.3f->%.3f cpu=%.3f\n'
                         % (name, s, e, c))
    act = _child.get('activity_module') if _child else None
    if act:
        rows = [i for i in _imports if i[0] == act]
        for name, s, e, c in rows:
            sys.stderr.write('[D100] ACTIVITY-IMPORT %s wall=%.3f->%.3f '
                             'cpu=%.3f\n' % (name, s, e, c))


def install():
    """Install every wrap. Called at zygote preload time (parent + children).
    Returns the number of wraps installed (for the zygote's log line)."""
    ok = 0
    try:
        import sugar3.activity.activityinstance as ai
        import sugar3.activity.activity as act_mod
        import sugar3.graphics.window as win_mod
        import sugar3.activity.activityservice as asvc
        import sugar3.bundle.activitybundle as abundle
        import sugar3.datastore.datastore as ds
        import dbus as dbus_mod
        ok += 1
    except Exception as e:
        sys.stderr.write('[D100] install-fatal: %s: %s\n'
                         % (type(e).__name__, e))
        return 0

    # 1. the entry itself: child detection + t0
    _orig_main = ai.main

    def main_traced(*a, **kw):
        if os.getpid() != _INSTALL_PID:
            if _child is None:
                _child_begin()
            _emit('main-entry')
        try:
            return _orig_main(*a, **kw)
        finally:
            if _child is not None and os.getpid() != _INSTALL_PID:
                try:
                    _emit('main-exit')
                    _import_summary()
                except Exception:
                    pass  # probe bug must NEVER mask the launch's own result

    main_traced._d100_wrapped = True
    ai.main = main_traced
    ok += 1

    # 2. bundle parse
    ok += _wrap(abundle.ActivityBundle, '__init__', 'bundle-parse')

    # 3. GTK window creation (GTK init + X connection candidate)
    ok += _wrap(win_mod.Window, '__init__', 'window-create')

    # 4. XSMP session (session manager)
    ok += _wrap(act_mod._ActivitySession, '__init__', 'xsmp-session')

    # 5. D-Bus service registration (name acquisition + export)
    ok += _wrap(asvc.ActivityService, '__init__', 'activityservice-init')

    # 6. session bus connections
    ok += _wrap(dbus_mod, 'SessionBus', 'session-bus-connect')

    # 7. Journal datastore calls (each is a D-Bus round trip)
    for fname in ('get', 'create', 'write', 'copy', 'find', 'delete'):
        fn = getattr(ds, fname, None)
        if fn is not None:
            def mk(name, f):
                def dwrap(*a, **kw):
                    if _child is None:
                        return f(*a, **kw)
                    t0w, t0c = _wall(), _cpu()
                    try:
                        return f(*a, **kw)
                    finally:
                        try:
                            _emit('datastore-' + name,
                                  'after %.3fs wall %.3fs cpu %.3f'
                                  % (_wall() - t0w,
                                     _wall() - _child['t0_wall'],
                                     _cpu() - t0c))
                        except Exception:
                            pass  # probe bug must NEVER kill the launch
                return dwrap
            ds.__dict__[fname] = mk(fname, fn)
            ok += 1

    # 8. icon/SVG render path (first 3, then a count at the end)
    try:
        from gi.repository import GdkPixbuf
        _orig_nff = GdkPixbuf.Pixbuf.new_from_file

        def nff_traced(filename, *a, **kw):
            if _child is None:
                return _orig_nff(filename, *a, **kw)
            t0w, t0c = _wall(), _cpu()
            try:
                return _orig_nff(filename, *a, **kw)
            finally:
                try:
                    n = _count('icon-render')
                    if n <= 3:
                        _emit('icon-render', '%s after %.3fs cpu %.3f'
                              % (filename, _wall() - t0w, _cpu() - t0c))
                    else:
                        _icons.append((str(filename),
                                       _wall() - _child['t0_wall']))
                except Exception:
                    pass  # probe bug must NEVER kill the launch

        nff_traced._d100_wrapped = True
        GdkPixbuf.Pixbuf.new_from_file = nff_traced
        ok += 1
    except Exception:
        pass  # icon phase optional; the cProfile run covers it anyway

    # 9. GI statics (best effort — if the class refuses the attr, the
    #    activity-init bracket still covers them)
    try:
        from gi.repository import Gtk
        ok += _wrap(Gtk.IconTheme, 'get_default', 'icon-theme',
                    first_only=True)
        ok += _wrap(Gtk.Settings, 'get_default', 'gtk-settings',
                    first_only=True)
    except Exception:
        pass

    # 10. base activity init + the instance bracket + show + main loop
    ok += _wrap(act_mod.Activity, '__init__', 'activity-base-init')
    ok += _wrap(act_mod.Activity, 'show', 'shown')
    ok += _wrap(act_mod.Activity, 'run_main_loop', 'main-loop-entry',
                first_only=True)
    ok += _wrap(ai, 'create_activity_instance', 'ctor+show')

    sys.stderr.write('[D100] probe installed: %d wraps (pid %d threads=%d)\n'
                     % (ok, os.getpid(), _threads()))
    return ok


if __name__ == '__main__':
    # native smoke: install() must survive importing whatever is present
    n = install()
    print('installed %d wraps' % n)
