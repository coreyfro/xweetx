#!/usr/bin/env python3
"""The data Sugar's settings pages read must be in the image.

  test-settings.py ROOT_DIR      (tools/build.sh runs it on output/*/target)

A page whose data is missing raises while it opens, and then neither Cancel nor
OK works until Sugar restarts. v0.1 had that fault in four of twelve pages:
  Language      `locale` and its table (tools/test-languages.py checks those)
  Date & Time   zoneinfo/zone.tab, and a file for every zone it offers
  Modem         zoneinfo/iso3166.tab
  Keyboard      a name for each language in the X keyboard data (libxklavier)
Exit 1 on any fault.
"""
import os
import re
import sys
import xml.etree.ElementTree as ET


def zones(root):
    where = root + '/usr/share/zoneinfo/'
    with open(where + 'zone.tab', encoding='utf-8') as f:
        names = [line.split()[2] for line in f if not line.startswith('#')]
    # what the page adds itself: UTC-12 to UTC+14, stored the POSIX way round
    names += ['Etc/GMT%+d' % -n if n else 'Etc/GMT' for n in range(-12, 15)]
    bad = [n for n in names if not os.path.isfile(where + n)]
    return len(names), ['no file for time zone ' + n for n in bad]


def countries(root):
    with open(root + '/usr/share/zoneinfo/iso3166.tab', encoding='utf-8') as f:
        rows = [line.split('\t') for line in f if not line.startswith('#')]
    return len(rows), [] if len(rows) > 200 and all(
        len(r) > 1 for r in rows) else ['iso3166.tab is not a country list']


def keyboards(root):
    with open(root + '/usr/share/X11/xkb/rules/base.xml',
              encoding='utf-8') as f:
        asked = set(re.findall(r'<iso639Id>(\w+)</iso639Id>', f.read()))
    named = {e.get('iso_639_2T_code') for e in ET.parse(
        root + '/usr/share/xml/iso-codes/iso_639.xml').iter('iso_639_entry')
        if e.get('name')}
    missing = sorted(asked - named)
    # the X data itself uses a few codes that no longer exist
    return len(asked & named), ['no name for keyboard languages: ' +
                                ' '.join(missing)] \
        if not asked or len(missing) > 5 or 'eng' not in named else []


def main():
    root = sys.argv[1].rstrip('/')
    faults, counts = [], []
    for what, check in (('time zones', zones), ('countries', countries),
                        ('keyboard languages', keyboards)):
        try:
            count, found = check(root)
        except (OSError, IndexError, ET.ParseError) as e:
            count, found = 0, ['%s: %s' % (what, e)]
        counts.append('%d %s' % (count, what))
        faults += found
    for fault in faults:
        print('test-settings: FAIL: ' + fault)
    print('test-settings: %s, %d faults' % (', '.join(counts), len(faults)))
    sys.exit(1 if faults else 0)


if __name__ == '__main__':
    main()
