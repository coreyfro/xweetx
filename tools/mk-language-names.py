#!/usr/bin/env python3
"""Write iso_639.xml, the language names libxklavier needs.

Sugar's Keyboard settings lists the languages the X keyboard data mentions, and
libxklavier drops every one it has no name for. Its names come from
/usr/share/xml/iso-codes/iso_639.xml, a file the iso-codes project no longer
releases. This makes it from the project's JSON (Debian/Ubuntu: iso-codes), for
the languages in the X keyboard data only.

  mk-language-names.py XKB_RULES_DIR [ISO_JSON_DIR] \\
      > board/common/rootfs-overlay/usr/share/xml/iso-codes/iso_639.xml
"""
import glob
import json
import re
import sys
from xml.sax.saxutils import quoteattr

rules = sys.argv[1]
where = sys.argv[2] if len(sys.argv) > 2 else '/usr/share/iso-codes/json'

asked = set()
for path in glob.glob(rules + '/base*.xml*'):
    with open(path, encoding='utf-8') as f:
        asked.update(re.findall(r'<iso639Id>(\w+)</iso639Id>', f.read()))
if not asked:
    sys.exit('no languages found in ' + rules)

names = {}
for part in ('639-3', '639-2'):  # 639-2 last: its names are the usual ones
    with open('%s/iso_%s.json' % (where, part), encoding='utf-8') as f:
        for entry in json.load(f)[part]:
            for code in (entry['alpha_3'], entry.get('bibliographic')):
                if code:
                    names[code] = entry.get('common_name', entry['name'])

print('<?xml version="1.0" encoding="UTF-8" ?>')
print('<!-- Language names from iso-codes (LGPL-2.1-or-later),')
print('     written by tools/mk-language-names.py -->')
print('<iso_639_entries>')
for code in sorted(asked & set(names)):
    print('\t<iso_639_entry iso_639_2T_code="%s" name=%s />'
          % (code, quoteattr(names[code])))
print('</iso_639_entries>')
print('%d of %d languages named' % (len(asked & set(names)), len(asked)),
      file=sys.stderr)
