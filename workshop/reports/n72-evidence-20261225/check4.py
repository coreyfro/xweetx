import gettext, sys
base = sys.argv[1]
files = [
  'usr/share/sugar/activities/Maze.activity/locale/km/LC_MESSAGES/vu.lux.olpc.Maze.mo',
  'usr/share/sugar/activities/Maze.activity/locale/sr/LC_MESSAGES/vu.lux.olpc.Maze.mo',
  'usr/share/sugar/activities/Paint.activity/locale/pseudo/LC_MESSAGES/org.laptop.Oficina.mo',
  'usr/share/sugar/activities/TurtleBlocks.activity/locale/tr/LC_MESSAGES/org.laptop.TurtleArtActivity.mo',
]
for rel in files:
    with open(base + '/' + rel, 'rb') as f:
        cat = gettext.GNUTranslations(f)
    items = [(k, v) for k, v in cat._catalog.items() if k]
    header = cat._catalog.get(b'', b'')
    sample = ''
    for k, v in items:
        s = v if isinstance(v, str) else v.decode('utf-8', 'replace')
        if any(ord(c) > 127 for c in s):
            sample = s.replace('\n', ' ')[:70]
            break
    print('%s: %d strings, header=%r, non-ascii sample=%r' % (rel.split('activities/')[1], len(items), header[:60], sample))
