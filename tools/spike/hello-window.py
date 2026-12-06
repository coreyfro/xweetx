# SPDX-License-Identifier: GPL-2.0-or-later
# hello-window.py: the same small window (a label and a button) on Python 3 / GTK 3 or Python 2 / GTK 2, measured
# from inside: time from process start (incl. interpreter start and imports) to the window's first draw, and RSS
# one second after it. WP-18 step 1. Prints one line, then quits.
#   python3 hello-window.py      -> GTK 3 through PyGObject (run with GDK_GL=disable)
#   python2 hello-window.py      -> GTK 2 through PyGTK (classic Sugar's stack)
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

if sys.version_info[0] >= 3:
    import gi
    gi.require_version('Gtk', '3.0')
    from gi.repository import Gtk, GLib
    tk, add_timeout, draw_sig = 'gtk3', GLib.timeout_add, 'draw'
else:
    import gtk, gobject
    Gtk, tk, add_timeout, draw_sig = gtk, 'gtk2', gobject.timeout_add, 'expose-event'
    Gtk.Orientation = None

t = {}
def drawn(*a):
    if 'draw' not in t:
        t['draw'] = since_start_ms()
        add_timeout(1000, report)
    return False

def report():
    print('toolkit=%s python=%d.%d first_draw_ms=%.0f rss_kb=%d gl_maps=%d GDK_GL=%s' % (
        tk, sys.version_info[0], sys.version_info[1], t['draw'], status('VmRSS'), gl_maps(),
        os.environ.get('GDK_GL', '-')))
    sys.stdout.flush()
    Gtk.main_quit()
    return False

w = Gtk.Window()
box = Gtk.VBox(spacing=4) if tk == 'gtk2' else Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4)
box.add(Gtk.Label('Hello, XO-1') if tk == 'gtk2' else Gtk.Label(label='Hello, XO-1'))
box.add(Gtk.Button('Button') if tk == 'gtk2' else Gtk.Button(label='Button'))
w.add(box)
w.connect(draw_sig, drawn)
w.show_all()
Gtk.main()
