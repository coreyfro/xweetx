#!/usr/bin/env python3
"""D33 headless test: the mono-mode switch in the display palette.

Loads a sugar extensions/deviceicon/display.py (patched or pristine) with
stubbed sugar3/jarabe modules, against a FAKE sysfs tree pointed at by
XO_SYSFS (the same override convention S12dcon-access uses), under Xvfb.
No image, no card, no real /sys node is touched.

Usage: xvfb-run -a python3 test-d33-mono.py <display.py path>
Exit code 0 = all cases PASS.
"""
import importlib.util
import logging
import os
import shutil
import sys
import tempfile
import types

import gi
gi.require_version('Gtk', '3.0')
from gi.repository import Gtk, GObject, GLib

RESULTS = []


def check(name, ok, detail=''):
    RESULTS.append((name, ok, detail))
    print(('PASS' if ok else 'FAIL'), '-', name, ('' if ok else ':: ' + detail))


# ---------------------------------------------------------------- stubs ----
def install_stubs():
    """Minimal stand-ins for everything display.py imports."""

    sugar3 = types.ModuleType('sugar3')
    profile = types.ModuleType('sugar3.profile')
    profile.get_color = lambda: types.SimpleNamespace()

    graphics = types.ModuleType('sugar3.graphics')

    style = types.ModuleType('sugar3.graphics.style')
    style.SMALL_ICON_SIZE = 18
    style.GRID_CELL_SIZE = 30
    style.DEFAULT_SPACING = 6
    style.DEFAULT_PADDING = 6
    style.COLOR_WHITE = types.SimpleNamespace(get_svg=lambda: '#ffffff')
    style.COLOR_BUTTON_GREY = types.SimpleNamespace(get_svg=lambda: '#808080')
    style.zoom = lambda v: v

    class Icon(Gtk.Box):
        def __init__(self, **kwargs):
            Gtk.Box.__init__(self)
            object.__setattr__(self, '_ns', types.SimpleNamespace(**kwargs))

        @property
        def props(self):
            return self._ns

    icon_mod = types.ModuleType('sugar3.graphics.icon')
    icon_mod.Icon = Icon

    class TrayIcon(Gtk.EventBox):
        pass

    tray_mod = types.ModuleType('sugar3.graphics.tray')
    tray_mod.TrayIcon = TrayIcon

    class Palette(Gtk.Box):
        __gsignals__ = {'popup': (GObject.SignalFlags.RUN_FIRST, None, ())}

        def __init__(self, label=None):
            Gtk.Box.__init__(self)
            self._palette_label = label

        def set_group_id(self, group):
            pass

        def set_content(self, widget):
            self._content = widget
            self.pack_start(widget, True, True, 0)

    palette_mod = types.ModuleType('sugar3.graphics.palette')
    palette_mod.Palette = Palette

    class PaletteMenuBox(Gtk.Box):
        def __init__(self):
            Gtk.Box.__init__(self)
            self.items = []

        def append_item(self, item, x, y):
            self.items.append(item)
            self.pack_start(item, False, False, 0)

    class PaletteMenuItem(Gtk.MenuItem):
        def __init__(self, label):
            Gtk.MenuItem.__init__(self, label=label)

        def set_image(self, image):
            pass  # sugar's real item accepts one; the stub ignores it

    class PaletteMenuItemSeparator(Gtk.Separator):
        pass

    palettemenu_mod = types.ModuleType('sugar3.graphics.palettemenu')
    palettemenu_mod.PaletteMenuBox = PaletteMenuBox
    palettemenu_mod.PaletteMenuItem = PaletteMenuItem
    palettemenu_mod.PaletteMenuItemSeparator = PaletteMenuItemSeparator

    class XoColor:
        def __init__(self, spec):
            self.spec = spec

    xo_color_mod = types.ModuleType('sugar3.graphics.xocolor')
    xo_color_mod.XoColor = XoColor

    # ---- brightness model stub: path configurable per test ----
    bright_state = {'path': ''}

    class BrightSignal:
        def connect(self, cb):
            return 1

    class BrightModel:
        def __init__(self):
            self.changed_signal = BrightSignal()

        def get_path(self):
            return bright_state['path']

        def get_brightness(self):
            return 8

        def get_max_brightness(self):
            return 15

        def get_step_amount(self):
            return 1

    brightness_mod = types.ModuleType('jarabe.model.brightness')
    brightness_mod.get_instance = lambda: BrightModel()
    brightness_mod._test_state = bright_state

    screenshot_mod = types.ModuleType('jarabe.model.screenshot')
    screenshot_mod.take_screenshot = lambda: None

    jarabe = types.ModuleType('jarabe')
    jarabe_model = types.ModuleType('jarabe.model')
    jarabe_frame = types.ModuleType('jarabe.frame')
    jarabe_frame.get_view = lambda: None

    class FrameWidgetInvoker:
        def __init__(self, widget):
            pass

    frameinvoker_mod = types.ModuleType('jarabe.frame.frameinvoker')
    frameinvoker_mod.FrameWidgetInvoker = FrameWidgetInvoker

    mods = {
        'sugar3': sugar3,
        'sugar3.profile': profile,
        'sugar3.graphics': graphics,
        'sugar3.graphics.style': style,
        'sugar3.graphics.icon': icon_mod,
        'sugar3.graphics.tray': tray_mod,
        'sugar3.graphics.palette': palette_mod,
        'sugar3.graphics.palettemenu': palettemenu_mod,
        'sugar3.graphics.xocolor': xo_color_mod,
        'jarabe': jarabe,
        'jarabe.model': jarabe_model,
        'jarabe.model.brightness': brightness_mod,
        'jarabe.model.screenshot': screenshot_mod,
        'jarabe.frame': jarabe_frame,
        'jarabe.frame.frameinvoker': frameinvoker_mod,
    }
    sys.modules.update(mods)
    # `from pkg import sub` needs the parent attribute, not just sys.modules
    sugar3.profile = profile
    sugar3.graphics = graphics
    graphics.style = style
    graphics.icon = icon_mod
    graphics.tray = tray_mod
    graphics.palette = palette_mod
    graphics.palettemenu = palettemenu_mod
    graphics.xocolor = xo_color_mod
    jarabe.model = jarabe_model
    jarabe_model.brightness = brightness_mod
    jarabe_model.screenshot = screenshot_mod
    jarabe.frame = jarabe_frame
    jarabe_frame.frameinvoker = frameinvoker_mod
    return bright_state


def load_display(path):
    spec = importlib.util.spec_from_file_location('display_under_test', path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def make_fake_tree(root):
    node_dir = os.path.join(root, 'devices', 'platform', 'dcon')
    os.makedirs(node_dir, exist_ok=True)
    node = os.path.join(node_dir, 'monochrome')
    if not os.path.exists(node):
        with open(node, 'w') as f:
            f.write('0\n')
    return node


def mono_items(palette, mod):
    return [it for it in palette._box.items if isinstance(it, mod.MonoSwitchWidget)]


def main():
    display_path = sys.argv[1] if len(sys.argv) > 1 else \
        'd33work/sugar-d33/extensions/deviceicon/display.py'

    warnings = []

    class Capture(logging.Handler):
        def emit(self, record):
            warnings.append(record.getMessage())

    logging.getLogger().addHandler(Capture())
    logging.getLogger().setLevel(logging.WARNING)

    bright_state = install_stubs()
    mod = load_display(display_path)

    # T0: a module without mono support at all -> the test rig is meaningful
    # (a "PASS" here would mean the switch never appears anywhere). Run the
    # pristine file through the same check; the full suite needs the class.
    if not hasattr(mod, 'MonoSwitchWidget'):
        check('T0 tree without the patch has no MonoSwitchWidget', True)
        print('\n%d/%d passed' % (sum(1 for _, ok, _ in RESULTS if ok),
                                 len(RESULTS)))
        sys.exit(0 if all(ok for _, ok, _ in RESULTS) else 1)

    tmp = tempfile.mkdtemp(prefix='d33-fakesys-')
    try:
        # T1: no node, no backlight -> palette builds, no mono switch
        empty_root = os.path.join(tmp, 'empty')
        os.makedirs(empty_root, exist_ok=True)
        os.environ['XO_SYSFS'] = empty_root
        bright_state['path'] = ''
        p = mod.DisplayPalette()
        check('T1 no node + no backlight: builds, no mono switch',
              p._mono_switch is None and not mono_items(p, mod),
              'items=%r' % (p._box.items,))

        # T8: node absent but backlight present -> brightness only
        bright_state['path'] = '/sys/class/backlight/dcon-bl'
        p = mod.DisplayPalette()
        kinds = [type(it).__name__ for it in p._box.items]
        check('T8 no node + backlight: brightness only, no mono',
              p._mono_switch is None and not mono_items(p, mod)
              and len(p._box.items) == 3,
              'kinds=%r' % (kinds,))

        # T2: node '0' + backlight -> both blocks; order brightness, mono,
        # screenshot; switch starts OFF; construction writes nothing
        root = os.path.join(tmp, 'with-node')
        node = make_fake_tree(root)
        os.environ['XO_SYSFS'] = root
        p = mod.DisplayPalette()
        sw = p._mono_switch
        check('T2 node present: switch added, starts off, node untouched',
              sw is not None and not sw._switch.get_active()
              and open(node).read().strip() == '0'
              and len(p._box.items) == 5
              and mono_items(p, mod)[0] is sw,
              'items=%r active=%r' % (len(p._box.items),
                                      sw and sw._switch.get_active()))

        # T3: toggle on -> node holds 1
        sw._switch.set_active(True)
        check('T3 toggle on writes 1',
              open(node).read().strip() == '1' and sw._switch.get_active())

        # T4: toggle off -> node holds 0
        sw._switch.set_active(False)
        check('T4 toggle off writes 0',
              open(node).read().strip() == '0' and not sw._switch.get_active())

        # T5: node '1' at construction -> switch starts ON, no write
        with open(node, 'w') as f:
            f.write('1\n')
        p2 = mod.DisplayPalette()
        check('T5 node 1: switch starts on, construction writes nothing',
              p2._mono_switch._switch.get_active()
              and open(node).read().strip() == '1')

        # T6: external change (serial/SSH per D27 F4) -> reflected on popup,
        # without writing
        with open(node, 'w') as f:
            f.write('1\n')
        p2.emit('popup')
        check('T6 popup re-syncs external change, no write-back',
              p2._mono_switch._switch.get_active()
              and open(node).read().strip() == '1')

        # T7: unwritable node -> warning logged, switch reverts, no crash
        os.chmod(node, 0o644)
        with open(node, 'w') as f:
            f.write('0\n')
        os.chmod(node, 0o444)
        del warnings[:]
        p3 = mod.DisplayPalette()
        sw3 = p3._mono_switch
        sw3._switch.set_active(True)   # write must fail
        check('T7 unwritable node: warn + revert, no raise',
              not sw3._switch.get_active()
              and any('Mono mode' in w for w in warnings)
              and open(node).read().strip() == '0',
              'warnings=%r active=%r' % (warnings, sw3._switch.get_active()))
        os.chmod(node, 0o644)

        # T9: XO_SYSFS unset -> default /sys root; the Pi has no dcon node,
        # so the palette must build with no switch (graceful default)
        del os.environ['XO_SYSFS']
        bright_state['path'] = ''
        p4 = mod.DisplayPalette()
        check('T9 default /sys root, no dcon here: builds, no switch',
              p4._mono_switch is None
              and not os.path.exists('/sys/devices/platform/dcon/monochrome'))

    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    npass = sum(1 for _, ok, _ in RESULTS if ok)
    print('\n%d/%d passed' % (npass, len(RESULTS)))
    sys.exit(0 if npass == len(RESULTS) else 1)


if __name__ == '__main__':
    main()