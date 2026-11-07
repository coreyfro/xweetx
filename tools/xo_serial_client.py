#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""
xo_serial_client.py -- talk to xo_serial_broker.py.

  xo_serial_client.py status
  xo_serial_client.py break                         # ESC: stop OFW auto-boot
  xo_serial_client.py send 'printenv boot-device'
  xo_serial_client.py read --until 'ok\\s*$' --timeout 20
  xo_serial_client.py run 'printenv' --until 'ok\\s*$'   # send + read

Exit status: 0 ok, 1 refused/timeout, 2 broker error.
"""
import argparse
import json
import socket
import sys


def call(sock_path, req):
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.connect(sock_path)
    with s, s.makefile("rw", buffering=1) as f:
        f.write(json.dumps(req) + "\n")
        return json.loads(f.readline())


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--sock", default="/tmp/xo-serial.sock")
    sub = ap.add_subparsers(dest="cmd", required=True)
    sub.add_parser("status")
    sub.add_parser("break")
    p = sub.add_parser("send"); p.add_argument("line")
    p = sub.add_parser("read"); p.add_argument("--until"); p.add_argument("--timeout", type=float, default=10)
    p = sub.add_parser("run"); p.add_argument("line"); p.add_argument("--until", default=r"ok\s*$|[#$]\s*$")
    p.add_argument("--timeout", type=float, default=20)
    a = ap.parse_args()
    try:
        if a.cmd == "run":
            r = call(a.sock, {"cmd": "send", "line": a.line})
            if not r.get("ok"):
                print(json.dumps(r)); sys.exit(1)
            r = call(a.sock, {"cmd": "read", "until": a.until, "timeout": a.timeout})
        elif a.cmd == "send":
            r = call(a.sock, {"cmd": "send", "line": a.line})
        elif a.cmd == "read":
            r = call(a.sock, {"cmd": "read", "until": a.until, "timeout": a.timeout})
        else:
            r = call(a.sock, {"cmd": a.cmd})
    except OSError as e:
        print(json.dumps({"ok": False, "error": str(e)})); sys.exit(2)
    if "text" in r:
        sys.stdout.write(r["text"])
        if not r.get("matched", True):
            print("\n[xo_serial_client: timeout]", file=sys.stderr)
    else:
        print(json.dumps(r))
    sys.exit(0 if r.get("ok") else 1)


if __name__ == "__main__":
    main()
