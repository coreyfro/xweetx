#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""
xo_serial_broker.py -- WP-04: the only process allowed to talk to an XO's serial
console.  The build agent (Hermes) talks to the broker, never to the tty.

  * logs every byte from the XO, line by line, with UTC timestamps
  * at the Open Firmware "ok" prompt: every word of a command line must be on an
    allowlist (strings and numbers are always fine) -- flashing, security and
    memory-poke words can never get through, even inside an expression
  * at a Linux shell: best-effort block of writes to internal storage and
    firmware updates
  * refusals are logged and returned to the caller

Run:     xo_serial_broker.py --port /dev/ttyUSB0 --sock /tmp/xo-serial.sock --log-dir workshop/logs/
Client:  xo_serial_client.py send 'printenv'      (see that file)

Protocol (UNIX socket, one JSON object per line, one reply per request):
  {"cmd": "send", "line": "..."}                 -> {"ok": true} | {"ok": false, "refused": "..."}
  {"cmd": "read", "until": "regex", "timeout": s} -> {"ok": true|false, "text": "...", "matched": bool}
  {"cmd": "status"}                              -> {"ok": true, "mode": "ofw|linux|unknown", ...}
  {"cmd": "break"}                               -> sends ESC (interrupt OFW auto-boot)
"""
import argparse
import datetime as dt
import json
import os
import re
import shlex
import socket
import sys
import threading
import time

# ----------------------------------------------------------------- policy

# Open Firmware words that may appear in a command line.  Anything else is
# refused.  Read-only inspection words plus booting.
OFW_ALLOWED_WORDS = {
    # inspection
    "printenv", "devalias", ".version", ".properties", "show-devs", "dev", "dend",
    "device-end", "ls", "dir", "see", "sifting", "words", "pwd", ".speed",
    "find-package", "get-package-property", "get-encoded-string", "decode-string",
    "type", "cr", ".", ".d", ".h", "$=", "compare", "drop", "2drop", "dup",
    "swap", "rot", "over", "nip", "0=", "not", "if", "else", "then", "true", "false",
    # booting / control
    "boot", "reset-all", "bye", "setenv", "resume",
}
# Words that take the rest of the line as arguments (paths, patterns).
OFW_REST_IS_ARGS = {"boot", "ls", "dir", "see", "sifting", "dev", "setenv", "printenv"}
# The only variables setenv may change.
OFW_SETENV_ALLOWED = {"boot-device", "auto-boot?", "boot-file", "auto-boot-countdown"}
# Never allowed anywhere, including as "arguments".  Belt and braces.
OFW_DENY = {
    "flash", "flash!", "reflash", "fs-update", "fs-verify", "nand-update",
    "copy-nand", "save-nand", "update-nand", "ec-update", "update-ec",
    "enable-security", "disable-security", "wp", "ww", "$setwp", "setwp",
    "clear-wp", "set-wp", "mfg-data", "store-mfg", "put-tag", "set-tag",
    "delete-tag", "change-tag", "nvramrc", "set-defaults", "!", "c!", "w!", "l!",
    "x!", "2!", "+!", "fill", "move", "erase", "blank", "spi-reprogram",
    "security-lock", "lock", "unlock", "write-blocks", "write-block",
}

# Linux shell: refuse commands that could touch internal storage or firmware.
LINUX_DENY_PATTERNS = [
    r"\bmmcblk0(?!boot)\w*",               # XO-4 internal eMMC (stock and our DT)
    r"\bmtd(block)?\d",                    # XO-1 internal NAND
    r"\b(flash_erase|flash_eraseall|nandwrite|ubiformat|ubiattach|ubimkvol)\b",
    r"\bflashrom\b", r"\bolpc-update\b", r"\bolpc-netinstall\b",
    r"/sys/class/power_supply/.*/(charge_|eeprom)", r"/dev/mem\b", r"\bdevmem\b",
    r"\bec-update\b", r"/sys/.*olpc-ec.*/cmd",
]

STR_TOKEN = re.compile(r'(?:\.|s|c)?"\s[^"]*"|\$"\s[^"]*"')
NUM_TOKEN = re.compile(r"^-?(?:0x)?[0-9a-fA-F]+$")


def ofw_tokens(line):
    """Split an OFW line into tokens; string literals (" ...", ." ...") are one token."""
    out, pos = [], 0
    for m in STR_TOKEN.finditer(line):
        out += line[pos:m.start()].split()
        out.append(("STR", m.group(0)))
        pos = m.end()
    out += line[pos:].split()
    return out


def check_ofw(line):
    """Return None if allowed, else a reason string."""
    toks = ofw_tokens(line)
    words = [t for t in toks if isinstance(t, str)]
    for w in words:                       # deny list wins everywhere
        if w.lower() in OFW_DENY:
            return f"firmware word '{w}' is never allowed"
    i = 0
    while i < len(toks):
        t = toks[i]
        if isinstance(t, tuple):          # string literal
            i += 1
            continue
        lw = t.lower()
        if NUM_TOKEN.match(t):
            i += 1
            continue
        if lw not in OFW_ALLOWED_WORDS:
            return f"firmware word '{t}' is not on the allowlist"
        if lw == "setenv":
            var = toks[i + 1] if i + 1 < len(toks) and isinstance(toks[i + 1], str) else ""
            if var.lower() not in OFW_SETENV_ALLOWED:
                return f"setenv of '{var}' is not allowed"
            return None
        if lw in OFW_REST_IS_ARGS:
            return None                   # remaining tokens are arguments
        i += 1
    return None


def check_linux(line):
    for pat in LINUX_DENY_PATTERNS:
        if re.search(pat, line):
            return f"Linux command matches protected pattern {pat!r}"
    return None


# ----------------------------------------------------------------- broker

class Broker:
    OFW_PROMPT = re.compile(r"(^|\n)\s*ok\s*$")
    LINUX_PROMPT = re.compile(r"(\$|#)\s*$|login:\s*$")

    def __init__(self, port, baud, log_dir):
        import serial                      # pyserial
        self._serial_mod = serial
        self.port, self.baud = port, baud
        self.ser = serial.Serial(port, baud, timeout=0.1)
        os.makedirs(log_dir, exist_ok=True)
        stamp = dt.datetime.now(dt.timezone.utc).strftime("%Y%m%dT%H%M%SZ")
        self.log = open(os.path.join(log_dir, f"serial-{stamp}.log"), "a", buffering=1)
        self.buf = ""                      # everything received (for read cursors)
        self.cursor = 0
        self.partial = ""
        self.mode = "unknown"
        self.lock = threading.Condition()
        self.stop = False
        threading.Thread(target=self._reader, daemon=True).start()

    def _ts(self):
        return dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%S.%fZ")[:-4] + "Z"

    def note(self, msg):
        self.log.write(f"{self._ts()} [broker] {msg}\n")

    def _reopen(self):
        """USB null-modem unplugged or the XO power-cycled: wait, then reopen."""
        try:
            self.ser.close()
        except Exception:
            pass
        while not self.stop:
            time.sleep(1.0)
            try:
                self.ser = self._serial_mod.Serial(self.port, self.baud, timeout=0.1)
                self.note("serial port reopened")
                return
            except Exception:
                continue

    def _reader(self):
        while not self.stop:
            try:
                data = self.ser.read(4096)
            except Exception as e:         # cable pulled / port vanished
                if self.stop:
                    return
                self.note(f"serial port lost: {e}")
                self._reopen()
                continue
            if not data:
                continue
            text = data.decode("utf-8", errors="replace").replace("\r", "")
            with self.lock:
                self.buf += text
                tail = self.buf[-200:]
                if self.OFW_PROMPT.search(tail):
                    self.mode = "ofw"
                elif self.LINUX_PROMPT.search(tail):
                    self.mode = "linux"
                self.lock.notify_all()
            self.partial += text
            *lines, self.partial = self.partial.split("\n")
            for ln in lines:
                self.log.write(f"{self._ts()} < {ln}\n")
            # prompts have no trailing newline: log them as their own line
            if self.OFW_PROMPT.search(self.partial) or self.LINUX_PROMPT.search(self.partial):
                self.log.write(f"{self._ts()} < {self.partial}\n")
                self.partial = ""

    def close(self):
        self.stop = True
        try:
            self.ser.close()
        finally:
            self.log.close()

    def send(self, line):
        line = line.rstrip("\n")
        reason = check_ofw(line) if self.mode in ("ofw", "unknown") else None
        if reason is None:
            reason = check_linux(line)
        if reason:
            self.note(f"REFUSED ({self.mode}): {line!r}: {reason}")
            return {"ok": False, "refused": reason, "mode": self.mode}
        self.note(f"> {line}")
        self.ser.write((line + "\r").encode())
        return {"ok": True, "mode": self.mode}

    def read(self, until=None, timeout=10.0):
        pat = re.compile(until) if until else None
        deadline = time.monotonic() + timeout
        with self.lock:
            while True:
                text = self.buf[self.cursor:]
                m = pat.search(text) if pat else None
                if m:
                    self.cursor += m.end()
                    return {"ok": True, "matched": True, "text": text[:m.end()]}
                left = deadline - time.monotonic()
                if left <= 0:
                    self.cursor = len(self.buf)
                    return {"ok": pat is None, "matched": False, "text": text}
                self.lock.wait(left)

    def handle(self, req):
        cmd = req.get("cmd")
        if cmd == "send":
            return self.send(str(req.get("line", "")))
        if cmd == "read":
            return self.read(req.get("until"), float(req.get("timeout", 10)))
        if cmd == "status":
            return {"ok": True, "mode": self.mode, "received_bytes": len(self.buf)}
        if cmd == "break":
            self.note("> <ESC> (break)")
            self.ser.write(b"\x1b")
            return {"ok": True}
        return {"ok": False, "error": f"unknown cmd {cmd!r}"}


def serve(broker, sock_path):
    if os.path.exists(sock_path):
        os.unlink(sock_path)
    srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    srv.bind(sock_path)
    os.chmod(sock_path, 0o600)
    srv.listen(4)

    def client(conn):
        with conn, conn.makefile("rw", buffering=1) as f:
            for raw in f:
                try:
                    reply = broker.handle(json.loads(raw))
                except Exception as e:     # report, never crash the broker
                    reply = {"ok": False, "error": str(e)}
                f.write(json.dumps(reply) + "\n")

    while True:
        conn, _ = srv.accept()
        threading.Thread(target=client, args=(conn,), daemon=True).start()


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--port", default="/dev/ttyUSB0")
    ap.add_argument("--baud", type=int, default=115200)
    ap.add_argument("--sock", default="/tmp/xo-serial.sock")
    ap.add_argument("--log-dir", default="serial-logs")
    a = ap.parse_args()
    b = Broker(a.port, a.baud, a.log_dir)
    b.note(f"broker started on {a.port} @ {a.baud}")
    print(f"xo_serial_broker: {a.port} -> {a.sock}, logging to {a.log_dir}", file=sys.stderr)
    serve(b, a.sock)


if __name__ == "__main__":
    main()
