#!/usr/bin/env python3
# d117.py — interactive driver for the D117 session (A-367): the virtual
# XO-4 past the first screen, FROM THE SD SLOT, with clicks.
# d116.py's shape, but the system boots from the SD slot
# (-drive if=sd,index=0) on a 2 GiB copy (truncate -s 2G; the virtual
# card wants a power of two), no USB disk, and -device usb-tablet on
# the board's one free high-speed port. D116 proved a tablet attaches
# clean alone; the port count, not the device, was the blocker there.
#
#   d117.py boot            start qemu (detached) + serial reader
#   d117.py serd            serial reader daemon (spawned by boot)
#   d117.py ser [N]         print last N lines of the serial log (ANSI stripped)
#   d117.py screen FILE     screendump -> FILE.png (QEMU writes it)
#   d117.py click X Y       move tablet pointer to screen (X,Y), left click
#   d117.py move X Y        move pointer only
#   d117.py key KEY         HMP sendkey (X keysym name; no kbd device -- expect a miss)
#   d117.py type TEXT       sendkey per character (space -> spc)
#   d117.py hmp LINE        raw human monitor command
#   d117.py qmp CMD [JSON]  raw QMP command
#   d117.py memsave FILE    pmemsave 0..64M -> FILE
#   d117.py status          HMP info status
#   d117.py chip [N]        print last N lines of the chip log (d117.log; EC commands here)
#   d117.py quit            QMP quit
import json, os, re, shutil, socket, subprocess, sys, time

RUN = os.path.expanduser("~/xo4vm/run")
FW = os.path.expanduser("~/xo4vm/fw")
QMP = RUN + "/d117.qmp"
SERSOCK = RUN + "/d117.s"
SERLOG = RUN + "/d117.ser"
CHIPLOG = RUN + "/d117.log"
QEMUOUT = RUN + "/d117.qemu.out"
QEMU = os.path.expanduser("~/xo4vm/build/qemu-system-arm")
IMG = RUN + "/d117.img"
FLASH = RUN + "/d117-flash"
SW, SH = 1200, 900  # virtual XO-4 panel (D114 screendumps are 1200x900)
ABSMAX = 0x7fff     # input-send-event abs range (qapi/ui.json)


def connect(path, tries=80):
    for _ in range(tries):
        try:
            s = socket.socket(socket.AF_UNIX)
            s.connect(path)
            return s
        except OSError:
            time.sleep(0.1)
    sys.exit("cannot connect to " + path)


def boot():
    if os.path.exists(QMP):
        os.remove(QMP)
    if os.path.exists(SERSOCK):
        os.remove(SERSOCK)
    shutil.copy(FW + "/flash.bin", FLASH)
    args = [QEMU, "-M", "xo4", "-display", "none",
            "-qmp", "unix:%s,server=on,wait=off" % QMP,
            "-serial", "unix:%s,server=on,wait=off" % SERSOCK,
            "-d", "unimp,guest_errors", "-D", CHIPLOG,
            "-device", "loader,addr=0,force-raw=on,file=%s/stub.bin" % FW,
            "-device", "loader,addr=0x9000000,force-raw=on,file=%s/dropins.bin" % FW,
            "-drive", "if=mtd,format=raw,file=%s" % FLASH,
            # D117 (A-367): the SD slot, a power-of-two copy, snapshot=on.
            "-drive", "if=sd,index=0,file=%s,format=raw,snapshot=on" % IMG,
            # The chipidea port the USB disk held in D114/D116 is free now:
            # the tablet attaches to it directly. No hub (full-speed hub on
            # a high-speed-only bus is fatal), no kbd (clicks only).
            "-device", "usb-tablet"]
    print(" ".join(args))
    out = open(QEMUOUT, "ab")
    p = subprocess.Popen(args, stdout=out, stderr=out, start_new_session=True)
    print("qemu pid", p.pid)
    r = subprocess.Popen([sys.executable, os.path.abspath(__file__), "serd"],
                         start_new_session=True,
                         stdout=open(RUN + "/d117.serd.out", "ab"), stderr=subprocess.STDOUT)
    print("serd pid", r.pid)


def serd():
    s = connect(SERSOCK)
    s.setblocking(False)
    with open(SERLOG, "ab") as f:
        while True:
            try:
                d = s.recv(65536)
                if not d:
                    break
                f.write(d)
                f.flush()
            except BlockingIOError:
                time.sleep(0.05)
            except OSError:
                break


def qmp_conn():
    s = connect(QMP)
    s.settimeout(30)
    f = s.makefile("rw")
    f.readline()  # greeting
    f.write(json.dumps({"execute": "qmp_capabilities"}) + "\n")
    f.flush()
    while True:
        r = json.loads(f.readline())
        if "return" in r or "error" in r:
            break
    return s, f


def do(op, *a):
    s, f = qmp_conn()

    def send(cmd, **kw):
        f.write(json.dumps({"execute": cmd, "arguments": kw}) + "\n")
        f.flush()
        while True:
            r = json.loads(f.readline())
            if "return" in r or "error" in r:
                return r

    if op == "screen":
        r = send("screendump", filename=os.path.abspath(a[0]), format="png")
        print(r)
    elif op == "move":
        x, y = int(a[0]), int(a[1])
        r = send("input-send-event", events=[
            {"type": "abs", "data": {"axis": "x", "value": int(x * ABSMAX / (SW - 1))}},
            {"type": "abs", "data": {"axis": "y", "value": int(y * ABSMAX / (SH - 1))}}])
        print(r)
    elif op == "click":
        x, y = int(a[0]), int(a[1])
        xt, yt = int(x * ABSMAX / (SW - 1)), int(y * ABSMAX / (SH - 1))
        # Measured 2026-12-29: usb-hid keeps ONE pending report per endpoint,
        # and the guest polls the FS interrupt endpoint every 10 ms -- so a
        # press+release batched into one input-send-event delivers only the
        # final (released) state and the click never lands. The cursor moves
        # (abs reports are separate), but nothing clicks. Fix: position, then
        # press, then release as three separate reports with pauses between
        # (>= one poll interval each). Verified: the wizard advanced only
        # with this shape (d117-after.png, "Select grade:" step).
        r = send("input-send-event", events=[
            {"type": "abs", "data": {"axis": "x", "value": xt}},
            {"type": "abs", "data": {"axis": "y", "value": yt}}])
        print(r)
        time.sleep(0.2)
        r = send("input-send-event", events=[
            {"type": "btn", "data": {"button": "left", "down": True}}])
        print(r)
        time.sleep(0.2)
        r = send("input-send-event", events=[
            {"type": "btn", "data": {"button": "left", "down": False}}])
        print(r)
    elif op == "key":
        print(send("human-monitor-command", **{"command-line": "sendkey " + a[0]}))
    elif op == "type":
        for ch in a[0]:
            ks = "spc" if ch == " " else ch
            print(send("human-monitor-command", **{"command-line": "sendkey " + ks}))
            time.sleep(0.05)
    elif op == "hmp":
        print(send("human-monitor-command", **{"command-line": a[0]}))
    elif op == "qmp":
        kw = json.loads(a[1]) if len(a) > 1 else {}
        print(send(a[0], **kw))
    elif op == "memsave":
        r = send("pmemsave", val=0, size=0x4000000, filename=os.path.abspath(a[0]))
        print(r)
    elif op == "status":
        print(send("human-monitor-command", **{"command-line": "info status"}))
    elif op == "quit":
        print(send("quit"))
    s.close()


def tail(path, n, strip=False):
    try:
        data = open(path, "rb").read().decode("latin1")
    except OSError as e:
        print("no", path, e)
        return
    if strip:
        data = re.sub(r"\x1b\[[0-9;]*[a-zA-Z]", "", data).replace("\r", "")
    lines = data.splitlines()
    print("\n".join(lines[-n:]) if n else data)


if __name__ == "__main__":
    op = sys.argv[1] if len(sys.argv) > 1 else "status"
    if op == "boot":
        boot()
    elif op == "serd":
        serd()
    elif op == "ser":
        tail(SERLOG, int(sys.argv[2]) if len(sys.argv) > 2 else 20, strip=True)
    elif op == "chip":
        tail(CHIPLOG, int(sys.argv[2]) if len(sys.argv) > 2 else 20)
    else:
        do(op, *sys.argv[2:])