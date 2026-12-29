# SPDX-License-Identifier: GPL-2.0-or-later
# Native test of patches/v0.2/sugar3/0013 (Sugar 0.121 battery.py == 0.122). Needs Ubuntu 24.04 sugar-session, xvfb.
# Or in a VM of the image itself, as olpc with the session's DISPLAY: python3 test-low-battery.py /usr/share/sugar/extensions/deviceicon/battery.py
# Usage: xvfb-run -a python3.12 tools/qol/test-low-battery.py PATH/TO/extensions/deviceicon/battery.py
# Native test of the patched low-battery logic (Sugar 0.121 = 0.122 battery.py).
import sys, time, importlib.util
import dbus, dbus.service, dbus.mainloop.glib
sys.path.insert(0, '/usr/share/sugar/extensions')
import types
from gi.repository import GLib, UPowerGlib
# stub the shell modules battery.py imports (in the real shell jarabe.main loads them in order)
for name, attrs in {'jarabe.frame.frameinvoker': {'FrameWidgetInvoker': object},
                    'jarabe.model.session': {'get_session_manager': None}}.items():
    mod = types.ModuleType(name); mod.__dict__.update(attrs); sys.modules[name] = mod
spec = importlib.util.spec_from_file_location('battery', sys.argv[1])
b = importlib.util.module_from_spec(spec); spec.loader.exec_module(b)
notes, shut = [], []
b._notify = lambda s, body, icon: notes.append((s, icon))
class SM:
    def shutdown(self): shut.append('shutdown')
    def shutdown_completed(self): shut.append('completed'); return False
b.get_session_manager = lambda: SM()
b._SHUTDOWN_DELAY = 1
D, C = UPowerGlib.DeviceState.DISCHARGING, UPowerGlib.DeviceState.CHARGING
from gi.repository import GObject
class T(b.DeviceModel):
    def __init__(self):
        GObject.GObject.__init__(self)
m = T()
m.warning_capacity, m._minimum_capacity, m._grace_time = 15, 5, 90
m._grace = time.time() - 1000; m._warned = False; m._shutdown_sid = None
state = {'level': 50, 'state': D}
def fetch():
    m._level, m._state = state['level'], state['state']
m._fetch_properties_from_upower = fetch
check = m._DeviceModel__check_capacity
def at(level, st):
    state.update(level=level, state=st); fetch(); check()
def spin(sec):
    ctx = GLib.MainContext.default(); end = time.time() + sec
    while time.time() < end: ctx.iteration(False); time.sleep(0.02)
ok = True
def expect(name, cond):
    global ok; print(('PASS ' if cond else 'FAIL ') + name); ok &= bool(cond)
at(50, D); expect('no notice at 50%', notes == [])
at(14, D); at(13, D); expect('one "Battery low" notice at 14% and 13%', [n[0] for n in notes] == ['Battery low'])
at(20, C); at(14, D); expect('warns again after a charge', [n[0] for n in notes].count('Battery low') == 2)
notes.clear(); at(5, D); expect('"almost empty" notice at 5%', notes and notes[-1][0] == 'Battery almost empty')
at(4, D); expect('only one countdown', [n[0] for n in notes].count('Battery almost empty') == 1)
state['state'] = C; at(4, C); spin(1.5)
expect('charger cancels the shutdown', shut == [] and notes[-1][0] == 'Charger connected')
notes.clear(); at(4, D); spin(1.5)
expect('shutdown after the delay when still on battery', shut[:1] == ['shutdown'])
shut.clear(); m._grace = time.time(); m._shutdown_sid = None; at(3, D); spin(1.5)
expect('no shutdown inside the boot grace period', shut == [])
sys.exit(0 if ok else 1)
