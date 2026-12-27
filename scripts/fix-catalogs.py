#!/usr/bin/env python3
"""Make every translation in the image safe to load (called by post-build.sh).

  fix-catalogs.py TARGET_DIR

Three faults in published translations stop a Python program, not just look wrong:
- a header still saying "plural=EXPRESSION": gettext raises ValueError on the
  first lookup, so Sugar or the activity can't start in that language;
- no header at all: Buildroot's msgfmt (gettext-tiny) drops one marked "fuzzy",
  and Python then reads the file as ASCII and fails on the first accent;
- a translated string whose %s or %(name)s markers differ from the English
  one: the "%" that follows raises.
The header is restored or given the common plural rule; a bad string goes back to English
(or, for one bad plural form, to a good form of the same string). Files without
a fault are not touched. English, the count per file, is printed.

It also does two things Sugar's own installer does for an activity and ours
(package/olpc-install-activity.sh) doesn't. Without them every activity is in
English, whatever the language:
- its texts can be found in /usr/share/locale, where Sugar looks for those of
  an activity outside the user's home (sugar3/activity/activityfactory.py).
  Here they are links to the files in the activity's own folder;
- locale/<lang>/activity.linfo has its name and summary in that language, which
  Home, the Journal and the menus show.
"""
import collections
import configparser
import gettext
import glob
import io
import os
import re
import struct
import sys

SPEC = re.compile(r'%(?:\((\w+)\))?[#0\- +]*(?:\*|\d+)?(?:\.(?:\*|\d+))?'
                  r'[hlL]?([diouxXeEfFgGcrsa%])')
FIELD = re.compile(r'\{(\w*)[^{}]*\}')
SAFE_PLURAL = 'nplurals=2; plural=(n != 1);'


def read(data):
    """The (msgid, msgstr) byte pairs of a .mo file, in file order."""
    order = '<' if data[:4] == b'\xde\x12\x04\x95' else '>'
    count, ids, strs = struct.unpack(order + '3I', data[8:20])
    pairs = []
    for i in range(count):
        n, at = struct.unpack_from(order + '2I', data, ids + 8 * i)
        m, to = struct.unpack_from(order + '2I', data, strs + 8 * i)
        pairs.append((data[at:at + n], data[to:to + m]))
    return pairs


def write(pairs):
    pairs = sorted(pairs)
    start = 28 + 16 * len(pairs)
    table, blob = [[], []], b''
    for column in (0, 1):
        for pair in pairs:
            table[column].append((len(pair[column]), start + len(blob)))
            blob += pair[column] + b'\0'
    out = struct.pack('<7I', 0x950412de, 0, len(pairs), 28,
                      28 + 8 * len(pairs), 0, 28 + 16 * len(pairs))
    for column in table:
        for entry in column:
            out += struct.pack('<2I', *entry)
    return out + blob


def shape(text):
    """What `text % value` needs: names, or the kinds in order. None = broken."""
    names, kinds = set(), []
    for match in SPEC.finditer(text):
        if match[2] == '%':
            continue
        if match[1]:
            names.add(match[1])
        else:
            # %d and %s both take a number; only a text can't go into %d.
            kinds.append('s' if match[2] in 'sra' else 'd')
    if '%' in SPEC.sub('', text):
        return None
    return names, kinds


def fits(source, translation):
    want, got = shape(source), shape(translation)
    if not set(FIELD.findall(translation)) <= set(FIELD.findall(source)):
        return False
    if want is None or want == (set(), []):
        return True  # never formatted, so any "%" in it is only text
    if got is None or not got[0] <= want[0] or len(got[1]) != len(want[1]):
        return False
    return all(g == 's' or w == 'd' for w, g in zip(want[1], got[1]))


def fix_entry(domain, msgid, msgstr):
    """The msgstr to ship, or None to leave the string in English."""
    sources = msgid.split('\4')[-1].split('\0')
    forms = msgstr.split('\0')
    if domain == 'sugar-toolkit-gtk3' and sources[0].startswith('%d '):
        return msgstr  # "one hour" without a number: sugar3.util copes
    good = [f for f in forms if fits(sources[-1], f)]
    if len(good) == len(forms):
        return msgstr
    if not good:
        return None
    return '\0'.join(f if f in good else good[-1] for f in forms)


def loads(data):
    try:
        catalog = gettext.GNUTranslations(io.BytesIO(data))
        for n in (0, 1, 2, 5, 11, 100):
            catalog.ngettext('a', 'b', n)
        return True
    except Exception:
        return False


def fix(path):
    """Repair one file; return what was done, '' for nothing."""
    data = open(path, 'rb').read()
    domain = os.path.basename(path)[:-3]
    try:
        notes, pairs = [], read(data)
    except struct.error:
        os.remove(path)
        return 'removed, not a translation file'
    if not loads(data) and b'' not in dict(pairs):
        pairs.append((b'', b'Content-Type: text/plain; charset=UTF-8\n'))
        data = write(pairs)
        notes.append('header restored')
    if not loads(data):
        pairs = [(k, re.sub(rb'(?m)^Plural-Forms:.*$',
                            b'Plural-Forms: ' + SAFE_PLURAL.encode(), v)
                  if not k else v) for k, v in pairs]
        if not loads(write(pairs)):
            os.remove(path)
            return 'removed, it cannot be loaded'
        notes.append('plural rule replaced')
    header = dict(pairs).get(b'', b'').decode('ascii', 'replace')
    charset = re.search(r'charset=([\w-]+)', header)
    charset = charset[1] if charset else 'utf-8'
    kept, english, forms = [], 0, 0
    for key, value in pairs:
        if key:
            old = value.decode(charset)
            new = fix_entry(domain, key.decode(charset), old)
            if new is None:
                english += 1
                continue
            forms += new != old
            value = new.encode(charset)
        kept.append((key, value))
    if english:
        notes.append('%d back to English' % english)
    if forms:
        notes.append('%d plural forms' % forms)
    if notes:
        new = write(kept)
        assert loads(new), path
        with open(path, 'wb') as out:
            out.write(new)
    return ', '.join(notes)


def activities(target):
    """Link the texts, write the activity.linfo files. Returns how many."""
    count = linked = 0
    share = os.path.join(target, 'usr/share')
    for link in glob.glob(share + '/locale/*/LC_MESSAGES/*.mo'):
        if os.path.islink(link) and 'sugar/activities' in os.readlink(link):
            os.remove(link)     # made by an earlier build: made anew below
    for info in sorted(glob.glob(
            target + '/usr/share/sugar/activities/*/activity/activity.info')):
        bundle = os.path.dirname(os.path.dirname(info))
        parser = configparser.ConfigParser(interpolation=None, strict=False)
        parser.read(info, encoding='utf-8')
        fields = parser['Activity']
        domain = fields.get('bundle_id') or fields.get('service_name')
        for folder in sorted(glob.glob(bundle + '/locale/*/')):
            out = folder + 'activity.linfo'
            if os.path.exists(out):
                os.remove(out)
            text = folder + 'LC_MESSAGES/%s.mo' % domain
            if not os.path.exists(text):
                continue
            link = os.path.join(share, 'locale', folder.split('/')[-2],
                                'LC_MESSAGES', domain + '.mo')
            os.makedirs(os.path.dirname(link), exist_ok=True)
            if not os.path.exists(link):
                os.symlink(os.path.relpath(text, os.path.dirname(link)), link)
            linked += 1
            with open(text, 'rb') as f:
                texts = gettext.GNUTranslations(f)._catalog
            # Not translated: no file, so that Sugar tries the next language.
            name = ' '.join(texts.get(fields['name'], '').split())
            if not name:
                continue
            summary = ' '.join(texts.get(fields.get('summary', ''), '').split()
                               if fields.get('summary') else [])
            with open(out, 'w', encoding='utf-8') as f:
                # Sugar's parser reads "%" as a reference, "%%" as a percent sign.
                f.write('[Activity]\nname = %s\n' % name.replace('%', '%%'))
                if summary:
                    f.write('summary = %s\n' % summary.replace('%', '%%'))
            os.chmod(out, 0o644)
            count += 1
    return linked, count


def main():
    target = sys.argv[1]
    seen, done = 0, collections.OrderedDict()
    for top in ('usr/share/locale', 'usr/share/sugar/activities'):
        for folder, dirs, files in os.walk(os.path.join(target, top)):
            dirs.sort()
            for name in sorted(files):
                # GTK, GLib and the rest are read by C code, not Python.
                python = top != 'usr/share/locale' or name.startswith('sugar')
                if name.endswith('.mo') and python:
                    seen += 1
                    path = os.path.join(folder, name)
                    note = fix(path)
                    if note:
                        done[os.path.relpath(path, target)] = note
    for path, note in done.items():
        print('fix-catalogs: %s: %s' % (path, note))
    print('fix-catalogs: %d translations checked, %d repaired'
          % (seen, len(done)))
    print('fix-catalogs: %d activity texts linked, %d activity names'
          % activities(target))


if __name__ == '__main__':
    main()
