#!/usr/bin/env python3
"""capture-xo4-serial.py — XO-4 first-boot serial capture (A-56, 2026-12-14).

Reads the XO-4's USB-serial console (115200 8N1 — the spec in
workshop/history/XO4-BOOT-CHECKLIST.md), timestamps every line, and tees it to stdout and
to a log file under ~/Build/Apps/artifacts/xo4-boot/. Run it BEFORE powering
the XO-4 on; the kernel console starts talking once USB + usb-serial are up,
so early boot (OFW / firmware framebuffer stage) shows on screen only — film
the screen too (checklist).

Usage:
  capture-xo4-serial.py                        # first /dev/ttyUSB*, then ttyACM*, ttyUS*
  capture-xo4-serial.py -d /dev/ttyUSB0        # explicit device
  capture-xo4-serial.py -b 115200 -o DIR       # baud / output dir overrides

Ctrl-C (or SIGTERM) ends the capture cleanly: the log is closed and its path,
line count and byte count printed. A missing device fails clean (exit 2,
nothing written); a device that vanishes mid-capture ends the log cleanly.

Exit codes:
  0  capture ended (EOF, Ctrl-C, or device gone — the file is complete)
  2  no usable serial device found / cannot open it (clean failure)
  3  bad arguments, unsupported baud, or port configuration failed
"""

import argparse
import glob
import os
import signal
import sys
import termios
import tty
from datetime import datetime

DEFAULT_OUTDIR = os.path.expanduser("~/Build/Apps/artifacts/xo4-boot")
DEVICE_GLOBS = ("/dev/ttyUSB*", "/dev/ttyACM*", "/dev/ttyUS*")
BAUD_CONSTS = {
    9600: termios.B9600, 19200: termios.B19200, 38400: termios.B38400,
    57600: termios.B57600, 115200: termios.B115200, 230400: termios.B230400,
}


def find_device(explicit):
    """Return the device path to use, or None."""
    if explicit:
        return explicit
    for pattern in DEVICE_GLOBS:
        matches = sorted(glob.glob(pattern))
        if matches:
            return matches[0]
    return None


def configure_port(fd, baud):
    """Raw mode, 8N1, no flow control; VMIN=0/VTIME=1 so reads return every
    ~100 ms even with no data (that is what makes Ctrl-C latency bounded).

    Platform note (verified 2026-12-14, Pi/Python 3.13): tcgetattr returns
    7 items — [iflag, oflag, cflag, lflag, ispeed, ospeed, cc]; the control
    chars (VMIN/VTIME) live in cc, i.e. attrs[6].
    """
    speed = BAUD_CONSTS.get(baud)
    if speed is None:
        raise ValueError(f"unsupported baud rate: {baud}")
    tty.setraw(fd)  # clears ICANON/ECHO/ISIG/OPOST/IXON/ICRNL/... (raw console)
    a = termios.tcgetattr(fd)  # re-read: setraw changed flags and VMIN/VTIME
    a[4] = speed  # ispeed
    a[5] = speed  # ospeed
    # 8N1, ignore modem lines, no hangup on close.
    a[2] = ((a[2] & ~(termios.CSIZE | termios.PARENB | termios.CSTOPB
                      | termios.CLOCAL | termios.HUPCL))
            | termios.CS8 | termios.CREAD)
    a[6][termios.VMIN] = 0
    a[6][termios.VTIME] = 1
    termios.tcsetattr(fd, termios.TCSANOW, a)


def now_stamp():
    return datetime.now().strftime("%Y-%m-%d %H:%M:%S.%f")[:-3]


def main():
    ap = argparse.ArgumentParser(
        description="XO-4 first-boot serial capture: timestamped tee of a "
                    "USB-serial console to stdout and a log file.")
    ap.add_argument("-d", "--device", help="serial device (default: first "
                    + ", then ".join(DEVICE_GLOBS) + ")")
    ap.add_argument("-b", "--baud", type=int, default=115200,
                    help="baud rate (default 115200)")
    ap.add_argument("-o", "--outdir", default=DEFAULT_OUTDIR,
                    help=f"log directory (default {DEFAULT_OUTDIR})")
    args = ap.parse_args()

    dev = find_device(args.device)
    if dev is None:
        print("[capture] FAIL CLEAN: no serial device found (looked for "
              + ", ".join(DEVICE_GLOBS) + "). Plug in the XO-4's USB-serial "
              "adapter, or pass -d. Nothing was written.", file=sys.stderr)
        return 2
    if not os.path.exists(dev):
        print(f"[capture] FAIL CLEAN: device {dev} does not exist. "
              "Nothing was written.", file=sys.stderr)
        return 2

    try:
        fd = os.open(dev, os.O_RDWR | os.O_NOCTTY)
    except OSError as e:
        print(f"[capture] FAIL CLEAN: cannot open {dev}: {e}", file=sys.stderr)
        return 2

    try:
        configure_port(fd, args.baud)
    except (ValueError, OSError, termios.error) as e:
        os.close(fd)
        print(f"[capture] FAIL CLEAN: cannot configure {dev}: {e}",
              file=sys.stderr)
        return 3

    stamp = datetime.now().strftime("%Y%m%d-%H%M%S")
    logfile = os.path.join(args.outdir, f"xo4-serial-{stamp}.log")
    try:
        os.makedirs(args.outdir, exist_ok=True)
        f = open(logfile, "w", buffering=1, encoding="utf-8", errors="replace")
    except OSError as e:
        os.close(fd)
        print(f"[capture] FAIL CLEAN: cannot write log {logfile}: {e}",
              file=sys.stderr)
        return 3

    state = {"stop": False}

    def on_signal(signum, _frame):
        state["stop"] = True
        print(f"\n[capture] signal {signum} received — ending capture cleanly.",
              file=sys.stderr)

    signal.signal(signal.SIGINT, on_signal)
    signal.signal(signal.SIGTERM, on_signal)

    n_lines = n_bytes = 0
    start = datetime.now()
    pending = ""
    try:
        f.write(f"# XO-4 serial capture — device={dev} baud={args.baud} 8N1 "
                f"started={now_stamp()} host={os.uname().nodename} "
                f"pid={os.getpid()}\n")
        print(f"[capture] recording {dev} @ {args.baud} 8N1 -> {logfile} "
              "(Ctrl-C to stop)", flush=True)
        while not state["stop"]:
            try:
                chunk = os.read(fd, 4096)
            except OSError as e:
                # Device vanished (unplug) or pty closed: end the log cleanly.
                note = f"[capture] READ ERROR on {dev}: {e} — ending."
                f.write(f"{now_stamp()} {note}\n")
                print(note, file=sys.stderr)
                break
            if not chunk:
                continue
            n_bytes += len(chunk)
            text = chunk.decode("utf-8", errors="replace")
            # The OLPC console mixes \r\n, bare \r (progress repaints) and \n;
            # treat all three as line boundaries, keep the tail as partial.
            buf = (pending + text).replace("\r\n", "\n").replace("\r", "\n")
            parts = buf.split("\n")
            pending = parts.pop()
            for line in parts:
                n_lines += 1
                stamped = f"{now_stamp()} {line}".rstrip()
                f.write(stamped + "\n")
                f.flush()
                print(stamped, flush=True)
    finally:
        elapsed = (datetime.now() - start).total_seconds()
        if pending:
            # Never lose a partial last line: the console may have hung or the
            # device vanished mid-line, and that fragment is forensics too.
            n_lines += 1
            stamped = f"{now_stamp()} {pending}".rstrip()
            f.write(stamped + "\n")
            print(stamped, flush=True)
        f.write(f"# capture ended={now_stamp()} elapsed={elapsed:.1f}s "
                f"lines={n_lines} bytes={n_bytes}\n")
        f.close()
        os.close(fd)
        print(f"[capture] log: {logfile} ({n_lines} lines, {n_bytes} bytes, "
              f"{elapsed:.1f}s)", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
