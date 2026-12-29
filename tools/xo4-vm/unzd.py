#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
# unzd.py IN.zd OUT.img: unpack an OLPC .zd image, every block checked against its sha256
import sys,zlib,hashlib
from concurrent.futures import ThreadPoolExecutor
f=open(sys.argv[1],'rb'); out=open(sys.argv[2],'wb')
h=f.readline().split(); assert h[0]==b'zblocks:'; bs=int(h[1],16); n=int(h[2],16); out.truncate(bs*n); print(bs,n,bs*n)
def job(a):
    i,z,want=a; d=zlib.decompress(z); assert hashlib.sha256(d).hexdigest()==want,i; return i,d
def rd():
    while True:
        l=f.readline()
        if not l: return
        l=l.split()
        if not l or l[0]!=b'zblock:':
            if l and l[0]==b'zblocks-end:': return
            continue
        yield int(l[1],16),f.read(int(l[2],16)),l[4].decode()
k=0; g=rd(); ex=ThreadPoolExecutor(4)
while True:
    b=[x for _,x in zip(range(64),g)]
    if not b: break
    for i,d in ex.map(job,b): out.seek(i*bs); out.write(d); k+=1
print('blocks ok',k)
