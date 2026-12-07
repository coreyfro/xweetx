# SPDX-License-Identifier: GPL-2.0-or-later
# hello-window-breakdown.py: hello-window.py with per-stage marks for the Instruction 9
# startup breakdown: process start (from /proc/self/stat), after the imports, after
# Gtk.Window(), after show_all(), at the first draw. All marks are ms from process start
# (uptime-based, i.e. monotonic); the process-start anchor comes from /proc/self/stat so
# interpreter startup is included. Prints one line, then RSS one second after the first
# draw, then quits. Same window as hello-window.py (a label and a button).
#   python3 hello-window-breakdown.py   -> GTK 3 through PyGObject (run with GDK_GL=disable)
#   python2 hello-window-breakdown.py   -> GTK 2 through PyGTK (classic Sugar's stack)
import os, sys

def since_start_ms():
    hz = os.sysconf('SC_CLK_TCK')
    start = int(open('/proc/self/stat').read().rsplit(')', 1)[1].split()[19]) / float(hz)
    return (float(open('/proc/uptime').read().split()[0]) - start) * 1000.0

def status(key):
    for l in open('/proc/self/status'):
        if l.startswith(key + ':'):
            return int(l.split()[1])

def gl_maps():
    return sum(1 for l in open('/proc/self/maps') if 'libGL' in l or 'libEGL' in l or '_dri' in l)

marks = {'entry': since_start_ms()}

if sys.version_info[0] >= 3:
    import gi
    gi.require_version('Gtk', '3.0')
    from gi.repository import Gtk, GLib
    tk, add_timeout, draw_sig = 'gtk3', GLib.timeout_add, 'draw'
else:
    import gtk, gobject
    Gtk, tk, add_timeout, draw_sig = gtk, 'gtk2', gobject.timeout_add, 'expose-event'
    Gtk.Orientation = None
marks['imports'] = since_start_ms()

def drawn(*a):
    if 'draw' not in marks:
        marks['draw'] = since_start_ms()
        add_timeout(1000, report)
    return False

def report():
    print('toolkit=%s python=%d.%d entry=%.0f imports=%.0f window=%.0f show_all=%.0f draw=%.0f '
          'rss_kb=%d gl_maps=%d GDK_GL=%s GTK_THEME=%s GDK_BACKEND=%s' % (
              tk, sys.version_info[0], sys.version_info[1],
              marks['entry'], marks['imports'], marks['window'], marks['show_all'], marks['draw'],
              status('VmRSS'), gl_maps(),
              os.environ.get('GDK_GL', '-'), os.environ.get('GTK_THEME', '-'),
              os.environ.get('GDK_BACKEND', '-')))
    sys.stdout.flush()
    Gtk.main_quit()
    return False

w = Gtk.Window()
marks['window'] = since_start_ms()
box = Gtk.VBox(spacing=4) if tk == 'gtk2' else Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4)
box.add(Gtk.Label('Hello, XO-1') if tk == 'gtk2' else Gtk.Label(label='Hello, XO-1'))
box.add(Gtk.Button('Button') if tk == 'gtk2' else Gtk.Button(label='Button'))
w.add(box)
w.connect(draw_sig, drawn)
w.show_all()
marks['show_all'] = since_start_ms()
Gtk.main()