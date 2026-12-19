#!/usr/bin/env python3
"""D51 headless test: the "Switch to Desktop" control-panel section.

Loads the patched sugar v0.122 extensions tree (cpsection/switchsession)
plus the REAL jarabe/controlpanel/{sectionview,toolbar,gui}.py with
stubbed sugar3/jarabe-model modules, under Xvfb. No image, no card, no
real session is touched; the choice file is a temp file via
XWEETX_SESSION_FILE (the override convention D33's XO_SYSFS established).

Usage: xvfb-run -a python3 test-d51-switch-session.py <ext-parent-dir> <controlpanel-dir>
  <ext-parent-dir>   the directory CONTAINING cpsection/ (patched tree)
  <controlpanel-dir> the directory containing gui.py, toolbar.py,
                     sectionview.py (pristine v0.122)
Exit code 0 = all cases PASS.
"""
import importlib.util
import os
import sys
import tempfile
import types

import gi
gi.require_version('Gtk', '3.0')
from gi.repository import Gtk, Gdk

RESULTS = []


def check(name, ok, detail=''):
    RESULTS.append((name, ok, detail))
    print(('PASS' if ok else 'FAIL'), '-', name, ('' if ok else ':: ' + str(detail)))


# ---------------------------------------------------------------- stubs ----
def _gdk_color():
    try:
        return Gdk.Color(red=0, green=0, blue=0)
    except Exception:
        return Gdk.RGBA(red=0.0, green=0.0, blue=0.0, alpha=1.0)


class _Color:
    @staticmethod
    def get_gdk_color():
        return _gdk_color()

    @staticmethod
    def get_svg():
        return '#000000'


def install_stubs(ext_parent, cp_dir):
    """Minimal stand-ins for everything gui.py/toolbar.py/view.py import."""
    sugar3 = types.ModuleType('sugar3')
    graphics = types.ModuleType('sugar3.graphics')

    style = types.ModuleType('sugar3.graphics.style')
    style.LINE_WIDTH = 1
    style.GRID_CELL_SIZE = 30
    style.DEFAULT_SPACING = 6
    style.DEFAULT_PADDING = 6
    style.XLARGE_ICON_SIZE = 72
    style.zoom = lambda v: v
    for name in ('COLOR_BLACK', 'COLOR_WHITE', 'COLOR_SELECTION_GREY',
                 'COLOR_BUTTON_GREY'):
        setattr(style, name, _Color())

    class Icon(Gtk.Box):
        def __init__(self, *args, **kwargs):
            Gtk.Box.__init__(self)
            self._ns = types.SimpleNamespace(**kwargs)

        @property
        def props(self):
            return self._ns

        def set_from_icon_name(self, *a):
            pass

    icon_mod = types.ModuleType('sugar3.graphics.icon')
    icon_mod.Icon = Icon

    class ToolButton(Gtk.Button):
        def __init__(self, *args, **kwargs):
            Gtk.Button.__init__(self)
            self._ns = types.SimpleNamespace()

        @property
        def props(self):
            return self._ns

    toolbutton_mod = types.ModuleType('sugar3.graphics.toolbutton')
    toolbutton_mod.ToolButton = ToolButton

    class IconEntry(Gtk.Entry):
        def set_icon_from_name(self, *a):
            pass

        def add_clear_button(self):
            pass

        def set_placeholder_text(self, *a):
            pass

    iconentry = types.ModuleType('sugar3.graphics.iconentry')
    iconentry.IconEntry = IconEntry
    iconentry.ICON_ENTRY_PRIMARY = 0

    class Alert(Gtk.Box):
        def __init__(self, *a, **k):
            Gtk.Box.__init__(self)
            self._ns = types.SimpleNamespace()

        @property
        def props(self):
            return self._ns

        def add_button(self, *a):
            pass

    class TimeoutAlert(Alert):
        def __init__(self, seconds=0, *a, **k):
            Alert.__init__(self)

    alert_mod = types.ModuleType('sugar3.graphics.alert')
    alert_mod.Alert = Alert
    alert_mod.TimeoutAlert = TimeoutAlert

    for name, mod in [('sugar3', sugar3), ('sugar3.graphics', graphics),
                      ('sugar3.graphics.style', style),
                      ('sugar3.graphics.icon', icon_mod),
                      ('sugar3.graphics.toolbutton', toolbutton_mod),
                      ('sugar3.graphics.iconentry', iconentry),
                      ('sugar3.graphics.alert', alert_mod)]:
        sys.modules[name] = mod
    sugar3.graphics = graphics
    graphics.style = style
    graphics.icon = icon_mod
    graphics.toolbutton = toolbutton_mod
    graphics.iconentry = iconentry
    graphics.alert = alert_mod

    # jarabe hierarchy: the controlpanel package is REAL (loaded below);
    # the model/config bits the control panel pulls in are stubs.
    jarabe = types.ModuleType('jarabe')
    jarabe.__path__ = []
    controlpanel = types.ModuleType('jarabe.controlpanel')
    controlpanel.__path__ = [cp_dir]
    model_pkg = types.ModuleType('jarabe.model')
    model_pkg.__path__ = []
    session_mod = types.ModuleType('jarabe.model.session')

    def _no_session():
        raise RuntimeError('no session manager in the headless rig')

    session_mod.get_session_manager = _no_session
    shell_mod = types.ModuleType('jarabe.model.shell')
    shell_mod.get_model = lambda: None
    config_mod = types.ModuleType('jarabe.config')
    config_mod.ext_path = ext_parent

    sys.modules.update({
        'jarabe': jarabe, 'jarabe.controlpanel': controlpanel,
        'jarabe.model': model_pkg, 'jarabe.model.session': session_mod,
        'jarabe.model.shell': shell_mod, 'jarabe.config': config_mod})
    jarabe.controlpanel = controlpanel
    jarabe.model = model_pkg
    jarabe.config = config_mod
    model_pkg.session = session_mod
    model_pkg.shell = shell_mod

    def load(name, path):
        spec = importlib.util.spec_from_file_location(name, path)
        mod = importlib.util.module_from_spec(spec)
        sys.modules[name] = mod
        spec.loader.exec_module(mod)
        return mod

    sv = load('jarabe.controlpanel.sectionview',
              os.path.join(cp_dir, 'sectionview.py'))
    controlpanel.sectionview = sv
    tb = load('jarabe.controlpanel.toolbar', os.path.join(cp_dir, 'toolbar.py'))
    controlpanel.toolbar = tb
    gui = load('jarabe.controlpanel.gui', os.path.join(cp_dir, 'gui.py'))
    controlpanel.gui = gui
    return gui


def collect_labels(widget, out):
    if isinstance(widget, Gtk.Label):
        out.append(widget.get_text() or '')
        return
    try:
        children = widget.get_children()
    except AttributeError:
        return
    for child in children:
        collect_labels(child, out)


def main():
    ext_parent = os.path.abspath(sys.argv[1])
    cp_dir = os.path.abspath(sys.argv[2])
    gui = install_stubs(ext_parent, cp_dir)

    sys.path.insert(0, ext_parent)

    # T1: section metadata (what ControlPanel._get_options reads)
    import cpsection.switchsession as sect
    check('T1 __init__: CLASS/ICON/TITLE/KEYWORDS',
          sect.CLASS == 'SwitchSession'
          and sect.ICON == 'image-x-generic'
          and sect.TITLE == 'Switch to Desktop'
          and 'desktop' in sect.KEYWORDS,
          (sect.CLASS, sect.ICON, sect.TITLE, sect.KEYWORDS))

    # T2: the REAL control-panel discovery code finds the section
    opts = gui.ControlPanel._get_options(object())
    o = opts.get('switchsession')
    # gui stores options[item]['view'] = the CLASS *string*; the view module
    # itself is imported later by show_section_view (same as every section).
    check('T2 ControlPanel._get_options discovers switchsession',
          o is not None and o.get('title') == 'Switch to Desktop'
          and o.get('view') == 'SwitchSession'
          and o.get('icon') == 'image-x-generic',
          sorted(opts.keys()))

    # T3: model round-trip against a temp choice file
    tmpdir = tempfile.mkdtemp(prefix='d51-')
    choice_file = os.path.join(tmpdir, 'session')
    os.environ['XWEETX_SESSION_FILE'] = choice_file
    import cpsection.switchsession.model as smodel
    check('T3a missing file -> launcher default',
          smodel.get_session() == 'xweetx')
    smodel.set_session('desktop')
    check('T3b set_session writes "desktop\\n"',
          open(choice_file).read() == 'desktop\n')
    check('T3c get_session reads it back', smodel.get_session() == 'desktop')
    with open(choice_file, 'w') as f:
        f.write('nonsense\n')
    check('T3d unknown value -> launcher default',
          smodel.get_session() == 'xweetx')
    try:
        smodel.set_session('bogus')
        ok = False
    except ValueError:
        ok = True
    check('T3e set_session rejects unknown values', ok)

    # T4: the REAL ModelWrapper snapshot/undo over the model module
    smodel.set_session('xweetx')
    mw = gui.ModelWrapper(smodel)
    mw.set_session('desktop')
    written = open(choice_file).read()
    mw.undo()
    restored = open(choice_file).read()
    check('T4 ModelWrapper set_session/undo round-trip',
          written == 'desktop\n' and restored == 'xweetx\n',
          (written, restored))

    # T5/T6: the view builds under Xvfb, shows the current choice, and
    # apply()/undo() move the choice file through the real model.
    import cpsection.switchsession.view as sview
    smodel.set_session('xweetx')
    mw2 = gui.ModelWrapper(smodel)
    view = sview.SwitchSession(mw2)
    view.setup()
    labels = []
    collect_labels(view, labels)
    check('T5 view shows the current session',
          any('XWEETX' in t for t in labels), labels)
    check('T5b needs_restart + restart_msg set (logout path offered)',
          view.needs_restart is True and bool(view.restart_msg),
          (view.needs_restart, view.restart_msg))
    view.apply()
    check('T6a apply() writes desktop',
          open(choice_file).read() == 'desktop\n')
    view.undo()
    check('T6b undo() restores the previous choice',
          open(choice_file).read() == 'xweetx\n')

    failed = [n for n, ok, _ in RESULTS if not ok]
    print()
    if failed:
        print('FAIL:', ', '.join(failed))
    else:
        print('ALL PASS (%d checks)' % len(RESULTS))
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main())