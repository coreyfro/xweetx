#!/usr/bin/env python3
# D38: display reachability probe (runs IN THE GUEST). Exit 0 when a TCP
# connect to HOST:PORT is accepted within 3 s, else 1. Injected as a file
# (no `python3 -c` in this environment).
import socket
import sys

host = sys.argv[1] if len(sys.argv) > 1 else "10.0.2.2"
port = int(sys.argv[2]) if len(sys.argv) > 2 else 6017
try:
    s = socket.create_connection((host, port), 3)
    s.close()
    sys.exit(0)
except OSError:
    sys.exit(1)
