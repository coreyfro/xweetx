# SPDX-License-Identifier: GPL-2.0-or-later
# Native test of patches/v0.2/sugar-toolkit-gtk3/0001 and
# patches/v0.2/sugar3/0015 (XO-1 search+frame keys bound by keycode again,
# D96). Both patches are ON HOLD (A-339): an image WITHOUT them gives 15/23, and
# that is right (A-353). It says nothing about the udev rule the v0.2 image has
# instead; that one is checked in a VM with `sendkey compose` (A-341). Usage:
#   python3 tools/qol/test-d96-xo1-keys.py \
#       PATH/TO/jarabe/view/keyhandler.py PATH/TO/sugar3/eggaccelerators.c
# Needs gcc, pkg-config (gtk+-3.0 x11 xtst) and xvfb-run; runs on the build
# host against the image's own sources, no VM and no XO required.
#
# A. static (ast, no imports): the patched table binds 0x93->frame and
#    0xDC->open_search, keeps the upstream keysym entries and the F11/F12
#    volume bindings, and KeyHandler still has handle_frame/handle_open_search.
# B. parse: compiles the toolkit's own eggaccelerators.c and, on a real X
#    server (Xvfb), parses every _actions_table entry. The five XO-1 special
#    keys must resolve to keycodes 147/220/221/224/236 (frame, search,
#    fn+search, overlay, gear); F9-F12 must still resolve in bounds so
#    brightness and volume keep working. Two entries that resolve to the
#    same keycode+modifiers with DIFFERENT actions are a FAIL (the grabber
#    would grab one and drop the other); the same action twice is only a
#    note, because sugar-key-grabber ignores XGrabKey failures and the
#    action is the same either way (0x93/XF86MenuKB are both 'frame').
# C. grab: XGrabKey on keycode 147 plus an XTEST fake press - the KeyPress
#    must arrive. That is the mechanism SugarExt.KeyGrabber uses, end to end.
import ast
import os
import re
import subprocess
import sys
import tempfile

HARNESS_C = r'''
/* D96 native test harness. Parses every keyhandler table entry with the
 * toolkit's own eggaccelerators.c on a real X server, then proves the grab
 * mechanism (XGrabKey + XTEST) for the frame key's keycode, 147. */
#include <gdk/gdk.h>
#include <gdk/gdkx.h>
#include <X11/Xlib.h>
#include <X11/extensions/XTest.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>
#include "eggaccelerators.h"

int main(int argc, char **argv)
{
    gdk_init(&argc, &argv);
    GdkDisplay *gd = gdk_display_get_default();
    if (!gd) { printf("FAIL no display\n"); return 1; }
    Display *d = GDK_DISPLAY_XDISPLAY(gd);

    struct { const char *e; int kc; } t[] = {
        /* the fix: XO-1 frame and search keys, by keycode */
        {"0x93", 147}, {"0xDC", 220},
        /* the other three XO-1 special keys, for the record (D96 step 1) */
        {"0xDD", 221}, {"0xE0", 224}, {"0xEC", 236},
        /* brightness/volume keys must keep resolving */
        {"F9", 0}, {"F10", 0}, {"F11", 0}, {"F12", 0},
        /* everything else in the patched table (collision pool) */
        {"F1", 0}, {"F2", 0}, {"F3", 0}, {"F4", 0}, {"F5", 0}, {"F6", 0},
        {"XF86AudioMute", 0}, {"XF86AudioLowerVolume", 0},
        {"XF86AudioRaiseVolume", 0}, {"XF86MenuKB", 0}, {"XF86WebCam", 0},
        {"XF86Search", 0}, {"<alt>F11", 0}, {"<alt>F12", 0}, {"<alt>Tab", 0},
        {"<alt><shift>Tab", 0}, {"<alt>Escape", 0}, {"<alt><shift>f", 0},
        {"<alt><shift>m", 0}, {"<alt><shift>o", 0}, {"<alt><shift>q", 0},
        {"<alt><shift>d", 0},
        {NULL, 0}
    };
    int fails = 0;

    for (int i = 0; t[i].e; i++) {
        guint keyval = 0, keycode = 0;
        EggVirtualModifierType mods = 0;
        gboolean ok = egg_accelerator_parse_virtual(t[i].e, &keyval,
                                                    &keycode, &mods);
        printf("PARSE %s ok=%d keysym=%u keycode=%u mods=0x%x\n",
               t[i].e, ok, keyval, keycode, (unsigned)mods);
        if (t[i].kc > 0) {
            if (ok && (int)keycode == t[i].kc)
                printf("PASS %s -> keycode %d\n", t[i].e, t[i].kc);
            else {
                printf("FAIL %s -> want %d got %u ok=%d\n",
                       t[i].e, t[i].kc, keycode, ok);
                fails++;
            }
        }
    }

    /* F9-F12 must resolve to in-bounds keycodes (brightness/volume) */
    const char *fkeys[] = {"F9", "F10", "F11", "F12"};
    for (int i = 0; i < 4; i++) {
        guint keyval = 0, keycode = 0;
        EggVirtualModifierType mods = 0;
        gboolean ok = egg_accelerator_parse_virtual(fkeys[i], &keyval,
                                                    &keycode, &mods);
        if (ok && keycode >= 8 && keycode <= 255)
            printf("PASS %s resolves (keycode %u, brightness/volume intact)\n",
                   fkeys[i], keycode);
        else {
            printf("FAIL %s does not resolve (keycode %u ok=%d)\n",
                   fkeys[i], keycode, ok);
            fails++;
        }
    }

    /* C: grab keycode 147, fake a press with XTEST, expect the KeyPress */
    Window root = RootWindow(d, DefaultScreen(d));
    XGrabKey(d, 147, 0, root, False, GrabModeAsync, GrabModeAsync);
    XSync(d, False);
    XTestFakeKeyEvent(d, 147, True, CurrentTime);
    XTestFakeKeyEvent(d, 147, False, CurrentTime);
    XFlush(d);
    int got = 0;
    for (int i = 0; i < 200 && !got; i++) {
        while (XPending(d)) {
            XEvent ev;
            XNextEvent(d, &ev);
            if (ev.type == KeyPress && ev.xkey.keycode == 147) got = 1;
        }
        if (!got) usleep(10000);
    }
    if (got) printf("PASS grab+XTEST: KeyPress keycode 147 delivered\n");
    else { printf("FAIL grab+XTEST: no KeyPress within 2s\n"); fails++; }

    if (fails) printf("HARNESS-FAIL %d\n", fails);
    else printf("HARNESS-OK\n");
    return fails ? 1 : 0;
}
'''

PARSE_RE = re.compile(r'^PARSE (\S+) ok=(\d) keysym=(\d+) keycode=(\d+) mods=0x([0-9a-f]+)$')


def main():
    if len(sys.argv) != 3:
        print("usage: test-d96-xo1-keys.py KEYHANDLER_PY EGGACCELERATORS_C")
        return 2
    kh_path, egg_path = sys.argv[1], os.path.abspath(sys.argv[2])
    egg_dir = os.path.dirname(egg_path)
    fails = 0
    total = 0

    def report(ok, label):
        nonlocal fails, total
        total += 1
        if not ok:
            fails += 1
        print(("PASS " if ok else "FAIL ") + label)

    # --- A. static table checks (ast, no imports needed) ---
    with open(kh_path) as fh:
        tree = ast.parse(fh.read())
    table, handlers = None, set()
    for node in ast.walk(tree):
        if isinstance(node, ast.Assign):
            for tgt in node.targets:
                if isinstance(tgt, ast.Name) and tgt.id == '_actions_table':
                    table = ast.literal_eval(node.value)
        if isinstance(node, ast.ClassDef) and node.name == 'KeyHandler':
            for item in node.body:
                if isinstance(item, ast.FunctionDef):
                    handlers.add(item.name)
    report(table is not None, "found _actions_table")
    if table:
        report(table.get('0x93') == 'frame', "table binds 0x93 -> frame")
        report(table.get('0xDC') == 'open_search',
               "table binds 0xDC -> open_search")
        report(table.get('XF86MenuKB') == 'frame',
               "keeps XF86MenuKB -> frame")
        report(table.get('XF86WebCam') == 'open_search',
               "keeps XF86WebCam -> open_search")
        report(table.get('XF86Search') == 'open_search',
               "keeps XF86Search -> open_search")
        report(table.get('F11') == 'volume_down', "keeps F11 -> volume_down")
        report(table.get('F12') == 'volume_up', "keeps F12 -> volume_up")
    report('handle_frame' in handlers, "KeyHandler.handle_frame exists")
    report('handle_open_search' in handlers,
           "KeyHandler.handle_open_search exists")

    # --- B+C. compile the harness against the image's eggaccelerators.c ---
    parsed = {}
    with tempfile.TemporaryDirectory() as td:
        harness = os.path.join(td, 'harness.c')
        with open(harness, 'w') as fh:
            fh.write(HARNESS_C)
        pk_cflags = subprocess.run(
            ['pkg-config', '--cflags', 'gtk+-3.0', 'x11', 'xtst'],
            capture_output=True, text=True).stdout.split()
        pk_libs = subprocess.run(
            ['pkg-config', '--libs', 'gtk+-3.0', 'x11', 'xtst'],
            capture_output=True, text=True).stdout.split()
        binary = os.path.join(td, 'harness')
        cc = subprocess.run(
            ['gcc', '-o', binary, harness, egg_path] + pk_cflags +
            ['-I' + egg_dir] + pk_libs, capture_output=True, text=True)
        report(cc.returncode == 0, "harness compiles against eggaccelerators.c")
        if cc.returncode != 0:
            print(cc.stderr[-2000:])
        else:
            run = subprocess.run(['xvfb-run', '-a', binary],
                                 capture_output=True, text=True, timeout=180)
            for line in run.stdout.splitlines():
                m = PARSE_RE.match(line)
                if m:
                    entry, ok, _ks, kc, mods = m.groups()
                    parsed[entry] = (int(kc), int(mods, 16), ok == '1')
                    continue
                if line.startswith(('PASS', 'FAIL')):
                    print("  harness: " + line)
                    total += 1
                    if line.startswith('FAIL'):
                        fails += 1
            report('HARNESS-OK' in run.stdout,
                   "harness finished (parse + grab + XTEST)")
            if run.stderr.strip():
                print("  harness stderr: " + run.stderr.strip()[-500:])

    # --- cross-check: same keycode+mods grabbed by different actions? ---
    if table and parsed:
        by_key = {}
        bad = False
        for entry, (kc, mods, ok) in parsed.items():
            if ok and 8 <= kc <= 255 and entry in table:
                by_key.setdefault((kc, mods), []).append(entry)
        for (kc, mods), entries in sorted(by_key.items()):
            if len(entries) < 2:
                continue
            actions = {table[e] for e in entries}
            if len(actions) > 1:
                report(False, "keycode %d+mods 0x%x grabbed by different "
                       "actions: %s" % (kc, mods, ", ".join(entries)))
                bad = True
            else:
                print("note: keycode %d+mods 0x%x bound twice (%s), same "
                      "action '%s' - grabber ignores the second grab"
                      % (kc, mods, "+".join(entries), actions.pop()))
        if not bad:
            report(True, "no keycode+modifier grabbed by different actions")

    print("%d/%d pass" % (total - fails, total))
    return 1 if fails else 0


if __name__ == '__main__':
    sys.exit(main())