#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""vm.py QEMU FWDIR NAME SECONDS[,SECONDS...] [--type LINE]... [--klog] [--mon COMMAND]... [-- QEMU ARGS]
Start the virtual XO-4 with OLPC's firmware. Writes NAME-SECONDS.png (the screen), NAME.ser (serial), NAME.log (chip accesses),
with --klog also NAME.klog (the kernel's message buffer, read out of memory; works for the 3.5.7 kernel).
--type: stop the automatic start and type this line at the firmware's "ok" prompt (repeatable).
--mon: at the end, print the answer of this emulator monitor command, e.g. 'xp /48xw 0xd4014000' (timers).
Disks: -drive if=sd,index=0,file=X,format=raw,snapshot=on (SD slot), index=1 (internal storage),
       -drive if=none,id=u,file=X,format=raw,snapshot=on -device usb-storage,drive=u (USB).
Environment: XO4_SEE=1 looks behind the frozen display; XO4_UART3=1 makes serial port 3 answer; XO4_POKE=addr=value,... changes memory once."""
import json, os, re, shutil, socket, subprocess, sys, tempfile, time
a = sys.argv[1:]; q = []
if '--' in a: q = a[a.index('--')+1:]; a = a[:a.index('--')]
if len(a) < 4: sys.exit(__doc__)
qemu, fw, name, times = a[:4]; rest = a[4:]; klog = '--klog' in rest; lines = [rest[i+1] for i, x in enumerate(rest) if x == '--type']
tmp = tempfile.mkdtemp(prefix='xo4vm'); S, Q = tmp + '/s', tmp + '/q'; shutil.copy(fw + '/flash.bin', tmp + '/flash')
p = subprocess.Popen([qemu, '-M', 'xo4', '-display', 'none', '-qmp', 'unix:%s,server=on,wait=off' % Q, '-serial', 'unix:%s,server=on,wait=off' % S,
    '-d', 'unimp,guest_errors', '-D', name + '.log', '-device', 'loader,addr=0,force-raw=on,file=%s/stub.bin' % fw,
    '-device', 'loader,addr=0x9000000,force-raw=on,file=%s/dropins.bin' % fw, '-drive', 'if=mtd,format=raw,file=%s/flash' % tmp] + q)
t0 = time.time(); out = ''
def con(path):
    for _ in range(50):
        try: s = socket.socket(socket.AF_UNIX); s.connect(path); return s
        except OSError: time.sleep(.1)
    sys.exit('the emulator did not start')
ser = con(S); ser.setblocking(False); mon = con(Q).makefile('rw'); mon.readline()
def qmp(c, **k):
    mon.write(json.dumps({'execute': c, 'arguments': k}) + '\n'); mon.flush()
    while True:
        r = json.loads(mon.readline())
        if 'return' in r or 'error' in r: return r
def read(t, pat=None):
    global out
    e = time.time() + t; got = ''
    while time.time() < e and p.poll() is None:
        try: d = ser.recv(65536).decode('latin1'); got += d; out += d
        except BlockingIOError: time.sleep(.03)
        if pat and re.search(pat, got): break
qmp('qmp_capabilities')
if lines:
    read(30, 'interrupt automatic'); ser.send(b'\x1b'); read(5, 'ok *$'); time.sleep(.5); read(.3)
    for l in lines:
        for ch in l + '\r': ser.send(ch.encode()); read(.25, re.escape(ch) if ch != '\r' else '\n')
        read(6, 'ok *$')
    t0 = time.time()
for x in times.split(','):
    read(float(x) - (time.time() - t0))
    if p.poll() is not None: print('the emulator ended by itself:', p.returncode); break
    qmp('screendump', filename=os.path.abspath('%s-%s.png' % (name, x)), format='png')
for i, x in enumerate(rest):
    if x == '--mon' and p.poll() is None: print(x, rest[i+1]); print(qmp('human-monitor-command', **{'command-line': rest[i+1]}).get('return'))
if klog and p.poll() is None:
    qmp('pmemsave', val=0, size=0x2000000, filename=tmp + '/mem'); m = open(tmp + '/mem', 'rb').read()
    for x in re.finditer(rb'Booting Linux on physical CPU [0-9]', m):
        t = b'\n'.join(l for l in re.sub(rb'[^ -~\n]+', b'\n', m[x.start():x.start()+200000]).split(b'\n') if len(l) > 6)
        if t.count(b'\n') > 8: open(name + '.klog', 'wb').write(t); break
if p.poll() is None: qmp('quit'); p.wait(15)
shutil.rmtree(tmp); out = re.sub(r'\x1b\[[0-9;]*[a-zA-Z]', '', out).replace('\r', ''); open(name + '.ser', 'w').write(out); print(out[-700:])
