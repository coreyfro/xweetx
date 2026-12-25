#!/usr/bin/env python3
"""Write the table behind /usr/bin/locale (see that script).

musl has no `locale` program and no list of languages, but Sugar's Language
panel gets its list from `locale -av`. This takes the names glibc uses (the
LC_IDENTIFICATION block of its locale sources) for every country variant of the
languages Sugar is translated into.

  mk-locale-table.py SUGAR_SOURCE_DIR [GLIBC_LOCALES_DIR] > board/common/rootfs-overlay/usr/share/xweetx/locales

Output, one line each, tab-separated: locale, title, language, territory.
A language is listed when at least MIN_PERCENT of Sugar itself is translated.
"""
import ast
import glob
import os
import re
import subprocess
import sys

MIN_PERCENT = 5
NO_FONT = ('ko',)  # package/xweetx-fonts has no Hangul (Sugar: 6% translated)


def percent(po):
    out = subprocess.run(['msgfmt', '--statistics', '-o', os.devnull, po],
                         stderr=subprocess.PIPE, text=True, check=True,
                         env=dict(os.environ, LC_ALL='C')).stderr
    n = {k: int(v) for v, k in
         re.findall(r'(\d+) (translated|fuzzy|untranslated)', out)}
    return 100 * n.get('translated', 0) / max(1, sum(n.values()))


def identification(path):
    text = open(path, encoding='utf-8').read()
    block = text.split('LC_IDENTIFICATION', 1)[1]
    got = dict(re.findall(r'^(title|language|territory)\s+"([^"]*)"', block,
                          re.M))
    return [re.sub(r'<U([0-9A-F]{4,8})>', lambda m: chr(int(m[1], 16)),
                   got.get(k, '')) for k in ('title', 'language', 'territory')]


def main():
    sugar = sys.argv[1]
    glibc = sys.argv[2] if len(sys.argv) > 2 else '/usr/share/i18n/locales'
    model = open(sugar + '/extensions/cpsection/language/model.py',
                 encoding='utf-8').read()
    known = next(ast.literal_eval(n.value) for n in ast.parse(model).body
                 if isinstance(n, ast.Assign)
                 and n.targets[0].id == 'LANGUAGES')
    linguas = [word for line in open(sugar + '/po/LINGUAS')
               if not line.startswith('#') for word in line.split()]
    done = {lang for lang in linguas if lang not in NO_FONT
            and percent('%s/po/%s.po' % (sugar, lang)) >= MIN_PERCENT}
    listed = set()
    for path in sorted(glob.glob(glibc + '/*_*')):
        name = os.path.basename(path)
        if '@' in name:
            continue  # the panel only takes names that end in utf8
        lang = name if name in done else name.split('_')[0]
        if lang not in done:
            continue
        title, language, territory = identification(path)
        if language not in known:  # the panel would stop with a KeyError
            print('not in LANGUAGES: %s %r' % (name, language),
                  file=sys.stderr)
            continue
        listed.add(lang)
        print('\t'.join((name, title, language, territory)))
    print('translated, but glibc has no locale: %s'
          % ' '.join(sorted(done - listed)), file=sys.stderr)


if __name__ == '__main__':
    main()
