"""Look at Sugar from the inside, in one language. Loaded by every Python program of the session.

language-test.py (one folder up) puts this folder on PYTHONPATH; Python then loads a file of this name by itself. In the
shell it goes through the first questions, Home, the other views, the Journal and every settings page, and starts
every activity. In an activity it opens every toolbar and closes the activity again. Everywhere it writes down the
texts on the screen and what is wrong with them. Nothing in the image is changed for this.

Results: ~/out/shell.json and ~/out/<activity>.json, with a picture of each step if LANGUAGE_TEST_PICTURES is set.
"""
import json
import os
import sys
import threading
import time
import traceback
import unicodedata

OUT = os.path.expanduser('~/out')
PICTURES = os.environ.get('LANGUAGE_TEST_PICTURES')
LONGEST_START = 60              # seconds an activity may take


def catalogue(domain, folder='/usr/share/locale'):
    """{English: translation} of one program, for the language of this session."""
    import gettext
    path = gettext.find(domain, folder)
    if not path:
        return {}
    with open(path, 'rb') as f:
        strings = gettext.GNUTranslations(f)._catalog
    return {key: text for key, text in strings.items()
            if isinstance(key, str) and key and text and text != key}


def english_of(domain):
    """Every English text of a program that somebody has translated into some language."""
    import gettext
    import glob
    found = set()
    for path in glob.glob('/usr/share/locale/*/LC_MESSAGES/%s.mo' % domain):
        with open(path, 'rb') as f:
            found.update(key for key in gettext.GNUTranslations(f)._catalog
                         if isinstance(key, str) and key)
    return found


def written_from_the_right(strings):
    right = left = 0
    for text in strings:
        for c in text:
            kind = unicodedata.bidirectional(c)
            right += kind in ('R', 'AL')
            left += kind == 'L'
    return right > left


class Look:
    """The texts of this program's windows, step by step."""

    def __init__(self, name, domains):
        from gi.repository import Gdk, Gtk
        self.Gdk, self.Gtk = Gdk, Gtk
        self.name = name
        toolkit, own = domains
        self.strings = catalogue(toolkit)
        everywhere = english_of(own)
        for text in everywhere:         # the program's own texts come from
            self.strings.pop(text, None)        # its own catalogue only
        mine = catalogue(own)
        bundle = os.environ.get('SUGAR_BUNDLE_PATH')
        if bundle:      # what the activity brings along has to be used
            mine.update(catalogue(own, bundle + '/locale'))
        # Words the toolkit writes itself, such as "Stop" on its button, may have
        # no translation there, although the program has one for its own "Stop".
        theirs = english_of(toolkit) - set(catalogue(toolkit))
        mine_only = {text: words for text, words in mine.items()
                     if text not in theirs}
        self.strings.update(mine_only)
        self.report = {
            'name': name, 'translated': len(mine), 'of': len(everywhere),
            'steps': {},
            'faults': [], 'done': False,
            'from the right': Gtk.Widget.get_default_direction() ==
            Gtk.TextDirection.RTL,
            'should be from the right':
                written_from_the_right(self.strings.values())}
        self.all_translations = set(self.strings.values())
        self.no_texts = set()           # names nobody translates

    def fault(self, step, kind, text):
        if [kind, text] not in [f[1:] for f in self.report['faults']]:
            self.report['faults'].append([step, kind, text])

    def texts(self, widget, scrolls=False):
        """(widget, text, is it on the screen, may it scroll) for a widget and everything inside it."""
        Gtk = self.Gtk
        if not widget.get_mapped():
            return
        if isinstance(widget, Gtk.Label):
            yield widget, widget.get_text(), True, scrolls
        elif isinstance(widget, Gtk.Entry):
            yield (widget, widget.get_text() or
                   widget.get_placeholder_text() or '', True, True)
        tip = widget.get_tooltip_text()
        palette = getattr(widget.props, 'palette', None) \
            if hasattr(widget.props, 'palette') else None
        if palette is not None:
            tip = getattr(palette.props, 'primary_text', None) or tip
        if tip:
            yield widget, tip, False, True
        if isinstance(widget, Gtk.TreeView):
            yield from self.rows(widget)
        scrolls = scrolls or isinstance(widget, Gtk.ScrolledWindow)
        if isinstance(widget, Gtk.Container):
            children = []
            widget.forall(children.append)
            for child in children:
                yield from self.texts(child, scrolls)

    def rows(self, tree):
        """The texts of a list: GTK draws them without a widget of their own."""
        model = tree.get_model()
        if model is None:
            return
        for number, row in enumerate(model):
            if number == 50:
                break
            for column in tree.get_columns():
                column.cell_set_cell_data(model, row.iter, False, False)
                for cell in column.get_cells():
                    if isinstance(cell, self.Gtk.CellRendererText) and \
                            cell.props.visible and cell.props.text:
                        yield tree, cell.props.text, False, True

    def step(self, step):
        """Write down and check everything that can be seen now."""
        seen, keys = [], []
        for window in self.Gtk.Window.list_toplevels():
            if window.get_mapped():
                self.size(step, window)
                for found in self.texts(window):
                    seen.append(found[1])
                    self.check(step, window, *found)
                    if found[1].isdigit() and len(found[1]) == 1 and \
                            found[0].get_ancestor(self.Gtk.Button):
                        keys.append((found[1], found[0].translate_coordinates(
                            window, 0, 0)))
        self.digits(step, keys)
        self.report['steps'][step] = sorted(set(filter(None, seen)))
        if PICTURES:
            root = self.Gdk.get_default_root_window()
            picture = self.Gdk.pixbuf_get_from_window(
                root, 0, 0, root.get_width(), root.get_height())
            number = len(self.report['steps'])
            picture.savev('%s/%s-%02d-%s.png' % (
                OUT, self.name, number, step.replace(' ', '-')), 'png',
                [], [])
        self.write()

    def digits(self, step, seen):
        """Keys with digits run 7 8 9 in every language, also where the writing runs from the right. Their signs are
        those of this language's writing, or 0 to 9."""
        def script(c):
            return unicodedata.name(c).partition(' DIGIT')[0] \
                .partition(' LETTER')[0]
        scripts = {script(text) for text, _ in seen if not text.isascii()}
        if scripts and any(text.isascii() for text, _ in seen):
            scripts.add('0 to 9')
        if len(scripts) > 1:
            self.fault(step, 'number keys from two kinds of writing',
                       ', '.join(sorted(scripts)))
        letters = {script(c).split()[0] for text in self.strings.values()
                   for c in text if c.isalpha()}
        for name in scripts - {'0 to 9'}:
            if name.replace('EXTENDED ', '').split('-')[0] not in letters:
                self.fault(step, 'number keys of another writing', name)
        keys = sorted((place[1], int(text), place[0])
                      for text, place in seen if int(text))
        for (y1, digit1, x1), (y2, digit2, x2) in zip(keys, keys[1:]):
            if y1 == y2 and digit2 == digit1 + 1 and x2 < x1:
                self.fault(step, 'number keys in the wrong order',
                           '%d is left of %d' % (digit2, digit1))

    def size(self, step, window):
        screen = window.get_screen()
        for what, needs, has in (
                ('wide', window.get_preferred_width()[0], screen.get_width()),
                ('high', window.get_preferred_height()[0],
                 screen.get_height())):
            if needs > has:
                self.fault(step, 'too ' + what + ' for the screen',
                           '%d of %d' % (needs, has))

    def check(self, step, window, widget, text, visible, scrolls):
        layout = widget.create_pango_layout(text)
        if layout.get_unknown_glyphs_count():
            self.fault(step, 'a letter has no font', text)
        if text in self.strings and text not in self.all_translations and \
                text != os.environ['LANGUAGE_TEST_NAME'] and \
                text not in self.no_texts:
            self.fault(step, 'in English, and there is a translation', text)
        size = widget.get_allocation()
        if not visible or not text or size.width <= 1:
            return
        if isinstance(widget, self.Gtk.Label) and \
                widget.get_layout().is_ellipsized():
            self.fault(step, 'shortened', text)
        if scrolls:
            return
        place = widget.translate_coordinates(window, 0, 0)
        if place and (place[0] < 0 or place[1] < 0 or
                      place[0] + size.width >
                      window.get_allocated_width() or
                      place[1] + size.height >
                      window.get_allocated_height()):
            self.fault(step, 'outside its window', text)

    def write(self):
        path = '%s/%s.json' % (OUT, self.name)
        with open(path + '.new', 'w') as f:
            json.dump(self.report, f, ensure_ascii=False, indent=1)
        os.rename(path + '.new', path)


def pointer_away():
    """The mouse pointer starts in the middle, where it opens the menu of whatever lies there."""
    from gi.repository import Gdk
    display = Gdk.Display.get_default()
    display.get_default_seat().get_pointer().warp(
        display.get_default_screen(), 1199, 450)


def run(steps, look):
    """Go through a list of steps; each one says how many milliseconds to wait before the next."""
    from gi.repository import GLib

    def go():
        try:
            GLib.timeout_add(next(steps), go)
        except StopIteration:
            look.report['done'] = True
            look.write()
        except Exception:
            look.fault('-', 'the test itself stopped',
                       traceback.format_exc()[-600:])
            look.write()
        return False
    GLib.timeout_add(100, go)


def wait_for(found, seconds):
    """Steps that wait until found() is true, and give what it returned."""
    end = time.time() + seconds
    while time.time() < end:
        value = found()
        if value:
            return value
        yield 100
    return None


def inside(widget, kind):
    """Every widget of a kind inside another one, hidden ones too."""
    from gi.repository import Gtk
    if isinstance(widget, kind):
        yield widget
    if isinstance(widget, Gtk.Container):
        children = []
        widget.forall(children.append)
        for child in children:
            yield from inside(child, kind)


def shell_steps(look):
    from gi.repository import Gtk
    from jarabe import intro
    from jarabe.intro import window as intro_window
    pointer_away()

    # the first questions: name, colour, gender, age
    if not intro.check_profile():
        window = yield from wait_for(lambda: next(
            (w for w in Gtk.Window.list_toplevels()
             if isinstance(w, intro_window.IntroWindow) and w.get_mapped()),
            None), 20)
        box = next(inside(window, intro_window._IntroBox))
        yield 400
        name = os.environ['LANGUAGE_TEST_NAME']
        box._name_page.set_name(name)
        yield 200
        for page in range(len(box.PAGES)):
            look.step('question %d' % (page + 1))
            last = box._page == box.PAGE_LAST
            if last:
                box._age_page._ap._button_activate_cb(None, 3)
            box._next_button.clicked()
            yield 400
            if last:
                break

    from jarabe.desktop import homewindow
    yield from wait_for(lambda: homewindow.get_instance().get_mapped(), 20)
    yield 1500
    from jarabe.model import shell
    look.step('Home')
    home = homewindow.get_instance().get_home_box()
    home._set_view(home._list_view_index)
    yield 600
    look.step('Home as a list')
    home._set_view(home._favorites_views_indicies[0])
    for name, level in (('Group', shell.ShellModel.ZOOM_GROUP),
                        ('Neighborhood', shell.ShellModel.ZOOM_MESH)):
        shell.get_model().set_zoom_level(level)
        yield 900
        look.step(name)
    shell.get_model().set_zoom_level(shell.ShellModel.ZOOM_HOME)
    yield 500

    yield from settings_steps(look)
    yield from activity_steps(look)
    yield from journal_steps(look)


def journal_steps(look):
    """Keep something under a name in this language, find it again, and look at the list."""
    from jarabe.journal import journalactivity
    from sugar3.datastore import datastore
    words = sorted((text for text in look.strings.values()
                    if 8 < len(text) < 40 and text.split()),
                   key=lambda text: (text.isascii(), text))
    title = words[0] if words else 'An English title'
    entry = datastore.create()
    entry.metadata['title'] = title
    entry.metadata['mime_type'] = 'text/plain'
    datastore.write(entry)
    object_id = entry.object_id
    entry.destroy()
    yield 500
    word = max(title.split(), key=len)
    found, _ = datastore.find({'query': word})
    if [object_id, title] not in [[e.object_id, e.metadata['title']]
                                  for e in found]:
        look.fault('Journal', 'an entry is not found by its name', word)
    for entry in found:
        entry.destroy()
    journalactivity.get_journal().show_journal()
    yield 1500
    look.step('Journal')
    if title not in look.report['steps']['Journal']:
        look.fault('Journal', 'an entry is not in the list', title)


def settings_steps(look):
    from jarabe.controlpanel import gui
    # two things only an XO has: a serial number and NetworkManager
    from cpsection.aboutcomputer import model as computer
    computer._serial_no = 'TEST'
    from cpsection.modemconfiguration import model as modem
    modem.get_connection = lambda: None
    # countries are in English in every language; "Vietnam" is a voice as well
    from cpsection.language import model as language
    look.no_texts = {country for _, country, _ in
                     language.read_all_languages()}
    panel = gui.ControlPanel()
    panel.show()
    yield 700
    look.step('Settings')
    for option in sorted(panel._options):
        panel.show_section_view(option)
        yield 700
        if panel._section_view is None:
            look.fault('Settings ' + option, 'the page does not open', option)
        else:
            look.step('Settings ' + option)
            panel._show_main_view()
        yield 100
    panel.destroy()
    yield 300


def activity_steps(look):
    from jarabe.journal import misc
    from jarabe.model import bundleregistry, shell
    only = os.environ.get('LANGUAGE_TEST_ACTIVITIES')
    for bundle in sorted(bundleregistry.get_registry(),
                         key=lambda b: b.get_bundle_id()):
        name = bundle.get_bundle_id()
        if name == 'org.laptop.JournalActivity' or \
                only is not None and name not in only.split():
            continue
        result = '%s/%s.json' % (OUT, name)
        log = os.path.expanduser('~/.sugar/default/logs/%s-1.log' % name)
        misc.launch(bundle)

        def finished():
            try:
                with open(log, errors='replace') as f:
                    if 'Exited with status' in f.read():
                        return 'died'
            except OSError:
                pass
            try:
                with open(result) as f:
                    report = json.load(f)
            except (OSError, ValueError):
                return False
            return report['done'] or any(
                fault[1] == 'the test itself stopped'
                for fault in report['faults'])

        if (yield from wait_for(finished, LONGEST_START)) is not True:
            look.fault('start', 'the activity does not start', name)
        yield from wait_for(lambda: not any(
            a.get_bundle_id() == name and not a.is_journal()
            for a in shell.get_model()), 10)
        yield 200


def activity_look_steps(look):
    from gi.repository import Gtk
    from sugar3.activity import activity
    from sugar3.graphics.toolbarbox import ToolbarButton
    window = yield from wait_for(lambda: next(
        (w for w in Gtk.Window.list_toplevels()
         if isinstance(w, activity.Activity) and w.get_mapped()), None),
        LONGEST_START)
    if window is None:
        return
    yield 1500
    look.step('start')
    for number, button in enumerate(inside(window, ToolbarButton)):
        if not button.get_mapped() or button.get_page() is None:
            continue
        button.set_expanded(True)
        yield 300
        look.step('toolbar %d' % (number + 1))
        button.set_expanded(False)
        yield 100
    if look.name == 'org.laptop.Calculate':
        yield from sum_steps(look, window)
    look.report['done'] = True
    look.write()
    window.close()


def sum_steps(look, window):
    """Calculate something with each kind of key. The signs of the keys are translations too."""
    keys = window.layout.buttons
    signs = window.ml
    for name, sign in (('times', signs.mul_sym), ('divided by', signs.div_sym),
                       ('equals', signs.equ_sym)):
        if len(sign) != 1:
            look.fault('start', 'a key with more than its sign',
                       '%s: %s' % (name, sign))
    for first, sign, second, answer in (
            (7, '+', 8, 15), (9, '-', 5, 4), (7, signs.mul_sym, 8, 56),
            (8, signs.div_sym, 2, 4)):
        digits = [key for key in keys if key.isdigit()]
        for key in (next(k for k in digits if int(k) == first), sign,
                    next(k for k in digits if int(k) == second),
                    signs.equ_sym):
            keys[key].clicked()
            yield 50
        yield 200
        last = str(window.old_eqs[-1].result) if window.old_eqs else ''
        if not last.isdigit() or int(last) != answer:
            look.fault('sums', 'the calculator is wrong', '%d %s %d = %s' % (
                first, sign, second, last))
    look.step('sums')


def program():
    """(name, text domains, its steps) for the program Python is starting, or None."""
    words = sys.orig_argv
    if 'jarabe.main' in words:
        return ('shell', ['sugar-toolkit-gtk3', 'sugar'], shell_steps)
    if '-b' in words and '-a' in words:
        bundle = words[words.index('-b') + 1]
        return bundle, ['sugar-toolkit-gtk3', bundle], activity_look_steps
    return None


def start():
    """Wait until the program has loaded GTK; then the steps run in the program's own loop, like any timer of it."""
    what = program()
    if what is None:
        return
    name, domains, steps = what

    def wait():
        end = time.time() + 30
        while time.time() < end:
            gtk = sys.modules.get('gi.repository.Gtk')
            ready = sys.modules.get(
                'jarabe.desktop.homewindow' if name == 'shell'
                else 'sugar3.activity.activity')
            if gtk is not None and ready is not None:
                break
            time.sleep(0.05)
        from gi.repository import GLib

        def begin():
            look = Look(name, domains)
            run(steps(look), look)
            return False
        GLib.timeout_add(300, begin)
    threading.Thread(target=wait, daemon=True).start()


if os.path.isdir(OUT):
    start()
