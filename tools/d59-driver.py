#!/usr/bin/python3
"""D59 driver — run the session's jarabe under cProfile and dump the
profile at the first window. Throwaway vxo COPY only (harness; no image,
recipe or source change). Lineage: D42's PATH-shim pattern + D43's
"normal-path dump" lesson (signals did NOT produce a dump in the guest —
an explicit disable + dump_stats from a GLib callback is the proven-safe
shape; the session is NOT terminated, it keeps running for the
screenshot legs).

Design notes (report §method):
- cProfile is enabled AFTER this driver's own gi/Gtk bootstrap, so the
  profile covers jarabe's execution from ~session-exec without
  double-counting the driver's typelib load (D42 already characterised
  the import phase at module level; D59 is the function-level view).
- First-window anchor: the FIRST Gtk.Window construction (in a D40-seeded
  boot that is homewindow — jarabe/main.py _begin_desktop_startup).
  cProfile is disabled AT that instant (stats frozen exactly at the
  anchor); the dump file is written 1 s later (GLib timeout) so the
  host-side watcher still sees the window map normally.
- stdout/stderr: early prints land in the session log, later ones in
  ~/.sugar/default/logs/shell.log (sugar3.logger dup2, the D42 finding);
  the run script collects both halves.
"""
import cProfile
import os
import runpy
import sys
import time

T0 = time.monotonic()
DUMP_PATH = '/tmp/d59-profile.bin'
DUMP_DELAY_MS = 1000


def _up():
    try:
        with open('/proc/uptime') as f:
            return float(f.read().split()[0])
    except OSError:
        return -1.0


# --- driver bootstrap OUTSIDE the profile --------------------------------
import gi  # noqa: E402

gi.require_version('Gtk', '3.0')
from gi.repository import GLib, Gtk  # noqa: E402

FIRST = {'t': None}

_orig_win_init = Gtk.Window.__init__


def _win_init(self, *a, **kw):
    _orig_win_init(self, *a, **kw)
    if FIRST['t'] is None:
        FIRST['t'] = time.monotonic()
        try:
            print('D59-FIRSTWINDOW t=%.3f uptime=%.3f class=%s'
                  % (FIRST['t'] - T0, _up(), type(self).__name__), flush=True)
            prof.disable()          # stats frozen exactly at the anchor
            GLib.timeout_add(DUMP_DELAY_MS, _dump_soon)
        except BaseException:       # never fail silently inside a hook
            import traceback
            traceback.print_exc()
            print('D59-HOOK-ERROR', flush=True)


Gtk.Window.__init__ = _win_init


def _dump_soon():
    try:
        prof.dump_stats(DUMP_PATH)
        os.chmod(DUMP_PATH, 0o644)   # guest umask is 077 (D40 ledger)
        print('D59-DUMPED t=%.3f uptime=%.3f path=%s size=%d'
              % (time.monotonic() - T0, _up(), DUMP_PATH,
                 os.path.getsize(DUMP_PATH)), flush=True)
    except BaseException:
        import traceback
        traceback.print_exc()
        print('D59-DUMP-FAILED', flush=True)
    return False


# --- argv fidelity: `python3 -m jarabe.main [extras]` — the interpreter
# consumes -m and the module spec; reconstruct what jarabe itself would
# see (Gst.init(sys.argv) must not receive the -m machinery).
_args = sys.argv[1:]
_extras = []
if 'jarabe.main' in _args:
    _i = _args.index('jarabe.main')
    _extras = _args[_i + 1:]
sys.argv = ['jarabe.main'] + _extras

prof = cProfile.Profile()
print('D59-PROFILE-START t=0.000 uptime=%.3f argv=%r' % (_up(), sys.argv),
      flush=True)
prof.enable()
try:
    runpy.run_module('jarabe.main', run_name='__main__')
except SystemExit:
    raise
except BaseException:
    import traceback
    traceback.print_exc()
    if FIRST['t'] is None:
        prof.disable()
        try:
            prof.dump_stats(DUMP_PATH)
            os.chmod(DUMP_PATH, 0o644)
            print('D59-DUMPED-ON-ERROR path=%s' % DUMP_PATH, flush=True)
        except BaseException:
            pass
    raise