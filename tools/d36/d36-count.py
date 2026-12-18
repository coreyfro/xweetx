#!/usr/bin/env python3
"""d36-count.py — DataStore probes inside the vxo guest (D36).

Run as the SESSION USER (olpc) with the session bus env sourced
(set -a; . /tmp/d35-ev/session.env; set +a). No DISPLAY needed.

  d36-count.py count                 -> COUNT <n> elapsed <s>
       find_ids({'limit':1000}); returns 0 while the service is still
       index-updating (carquinyol find_ids returns [] then), so polling
       this until 200 measures "index ready".
  d36-count.py find [QUERY]          -> timed find(): count returned +
       elapsed wall time (the client-side query path, page_size-less).
  d36-count.py page OFF LIMIT [QUERY]-> timed paged find (offset/limit).
"""
import sys
import time

import dbus
import dbus.mainloop.glib

dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
bus = dbus.SessionBus()
obj = bus.get_object('org.laptop.sugar.DataStore',
                     '/org/laptop/sugar/DataStore')
ds = dbus.Interface(obj, 'org.laptop.sugar.DataStore')

PROPS = ['title', 'timestamp', 'activity', 'activity_id', 'uid',
         'keep', 'icon-color', 'mime_type']

mode = sys.argv[1] if len(sys.argv) > 1 else 'count'

if mode == 'count':
    t = time.time()
    ids = ds.find_ids({'limit': 1000})
    print('COUNT %d elapsed %.3f' % (len(ids), time.time() - t))
elif mode == 'find':
    q = sys.argv[2] if len(sys.argv) > 2 else ''
    t = time.time()
    entries, count = ds.find({'query': q, 'limit': 1000, 'offset': 0},
                             PROPS)
    print('FIND q=%r count=%d returned=%d elapsed %.3f'
          % (q, count, len(entries), time.time() - t))
elif mode == 'page':
    off = int(sys.argv[2])
    lim = int(sys.argv[3])
    q = sys.argv[4] if len(sys.argv) > 4 else ''
    t = time.time()
    entries, count = ds.find({'query': q, 'limit': lim, 'offset': off},
                             PROPS)
    print('PAGE off=%d lim=%d q=%r count=%d returned=%d elapsed %.3f'
          % (off, lim, q, count, len(entries), time.time() - t))
else:
    print('unknown mode %r' % mode)
    sys.exit(2)