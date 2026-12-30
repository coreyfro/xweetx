# SPDX-License-Identifier: GPL-2.0-or-later
# Native test of patches/global/sugar3/0013 and 0018 (Sugar 0.121 sound.py == 0.122).
# Usage: GSETTINGS_BACKEND=memory python3.12 tools/qol/test-mute-restore.py PATH/TO/src/jarabe/model/sound.py
# Native test: Sugar's sound model must restore AND save the mute switch (Sugar 0.121 == 0.122 sound.py).
import sys, types, importlib.util
from gi.repository import GLib, Gio
class FakeAlsa:
    def __init__(self): self.vol, self.mute = 0, True      # the kernel's power-on state: muted
    def get_volume(self): return self.vol
    def set_volume(self, v): self.vol = v
    def get_mute(self): return self.mute
    def set_mute(self, m): self.mute = m
SE = types.SimpleNamespace(VolumeAlsa=types.SimpleNamespace(new=lambda kind: FakeAlsa()))
import gi.repository; sys.modules['gi.repository.SugarExt'] = SE; gi.repository.SugarExt = SE
sys.modules['jarabe.util'] = types.ModuleType('jarabe.util')
spec = importlib.util.spec_from_file_location('sound', sys.argv[1]); m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
st = Gio.Settings.new('org.sugarlabs.sound'); st.reset('volume'); st.reset('mute')
ok = True
def expect(name, c):
    global ok; print(('PASS ' if c else 'FAIL ') + name); ok &= bool(c)
m.sound.restore()
expect('fresh boot (defaults): unmuted after restore', m.sound.get_muted() is False)
expect('fresh boot (defaults): volume 80', m.sound.get_volume() == 80)
m.sound.set_muted(True); m.sound.save()
expect('a child mutes: saved as muted', st.get_boolean('mute') is True)
m.sound._volume.mute = True; m.sound.restore()
expect('next boot keeps the child\'s mute', m.sound.get_muted() is True)
m.sound.set_muted(False); m.sound.save(); m.sound._volume.mute = True; m.sound.restore()
expect('unmute is remembered too', m.sound.get_muted() is False)
def wait():         # saving happens half a second later
    loop = GLib.MainLoop(); GLib.timeout_add(700, loop.quit); loop.run()
wait(); st.reset('volume'); m.sound._volume.get_volume = lambda: 0      # no sound card: Sugar's C code says 0
m.sound.restore(); wait()
expect('a start without a sound card does not lose the saved volume', st.get_int('volume') == 80)
sys.exit(0 if ok else 1)
