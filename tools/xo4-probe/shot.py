"""Test helper: run a start stub + payload in QEMU and save the emulated screen (0x7fc00000, 1200x900x16) as PNG."""
import subprocess,sys,time,os
from PIL import Image
# shot.py NAME SECONDS[,SECONDS..] KERNEL PAYLOAD_OR_- : run, dump the screen memory at the given times
name,secs,kern,pay=sys.argv[1:5]
cmd=['qemu-system-arm','-M','virt,highmem=off','-cpu','cortex-a15','-m','1024','-smp','2','-kernel',kern,'-dtb','v2.dtb','-display','none','-serial','file:%s.ser'%name,'-monitor','stdio']
if pay!='-': cmd+=['-device','loader,file=%s,addr=0x44000000,force-raw=on'%pay]
if os.environ.get('BOARD')=='midway':   # memory at 0: PAYLOAD is the XO-4's own zimage.xo4, KERNEL is fakeofw-low.bin, z.dtb any device tree
    cmd=['qemu-system-arm','-M','midway','-m','2048','-smp','1','-display','none','-serial','null','-monitor','stdio']
    for x in ('file=%s,addr=0x7e000000,force-raw=on'%kern,'addr=0x7e000000,cpu-num=0','file=%s,addr=0x100000,force-raw=on'%pay,'file=z.dtb,addr=0x0bff0000,force-raw=on'): cmd+=['-device','loader,'+x]
p=subprocess.Popen(cmd,stdin=subprocess.PIPE,stdout=subprocess.DEVNULL,stderr=open(name+'.err','w'),text=True)
t=0
for s in secs.split(','):
    time.sleep(float(s)-t); t=float(s)
    f=f'{name}-{s}.raw'
    p.stdin.write(f'pmemsave 0x7fc00000 2160000 {f}\n'); p.stdin.flush(); time.sleep(1)
    d=open(f,'rb').read(); im=Image.frombytes('RGB',(1200,900),d,'raw','BGR;16'); im.save(f'{name}-{s}.png'); os.remove(f)
p.stdin.write('quit\n'); p.stdin.flush(); p.wait(20); print(open(name+'.err').read()[-300:])
