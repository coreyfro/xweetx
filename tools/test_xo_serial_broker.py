#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""Tests for xo_serial_broker.py: policy checks + end-to-end over a fake serial port (pty)."""
import os
import pty
import select
import sys
import tempfile
import threading
import time
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import xo_serial_broker as xb  # noqa: E402

M0_LINES = [  # the exact commands from docs/M0-BOOT-TEST.md must be allowed
    '" /" find-package drop " compatible" rot get-package-property drop get-encoded-string type',
    '" olpc,xo-cl4" " olpc,xo-cl4" $= .',
    '" /chosen" find-package drop " bootpath" rot get-package-property drop get-encoded-string type',
    "printenv boot-device",
]


class OfwPolicy(unittest.TestCase):
    def allowed(self, line):
        self.assertIsNone(xb.check_ofw(line), line)

    def refused(self, line):
        self.assertIsNotNone(xb.check_ofw(line), line)

    def test_m0_commands_allowed(self):
        for line in M0_LINES:
            self.allowed(line)

    def test_inspection_and_boot_allowed(self):
        for line in ["printenv", ".version", "devalias", "dev / .properties dend",
                     "dev /display .properties dend", "see boot", "sifting telnet",
                     r"boot http:\\192.168.1.10\zImage-xo4", "boot", "reset-all",
                     r"setenv boot-device ext:\boot\olpc.fth", "setenv auto-boot? false"]:
            self.allowed(line)

    def test_dangerous_words_refused(self):
        for line in [r"flash u:\q7c08.rom", r"fs-update u:\os.zd", "enable-security",
                     "disable-security", "copy-nand u:\\x", "nvramrc", "wp", "ww",
                     '" /" find-package drop flash',          # hidden in an expression
                     "12345678 87654321 !", "1000 2000 ff fill",  # memory pokes
                     "boot flash",                              # deny word as an argument
                     "setenv security-mode on",                # variable not allowed
                     "wipe-everything"]:                       # not on the allowlist
            self.refused(line)

    def test_strings_may_contain_anything(self):
        # a deny word inside a string literal is data, not a command
        self.allowed('" flash" type')


class LinuxPolicy(unittest.TestCase):
    def test_internal_storage_refused(self):
        for line in ["dd if=img of=/dev/mmcblk0", "mkfs.ext4 /dev/mmcblk0p2",
                     "ubiformat /dev/mtd0", "flash_erase /dev/mtd0 0 0", "olpc-update 13.2.11",
                     "flashrom -w x.rom", "echo 1 > /sys/kernel/debug/olpc-ec/cmd", "devmem 0xd4019000"]:
            self.assertIsNotNone(xb.check_linux(line), line)

    def test_sd_card_and_normal_commands_allowed(self):
        for line in ["dd if=img of=/dev/mmcblk1 bs=4M", "cat /proc/cpuinfo", "dmesg | tail",
                     "ls /dev/mmcblk0boot0", "free -m", "sh /media/sd/xo-recon.sh"]:
            self.assertIsNone(xb.check_linux(line), line)


class EndToEnd(unittest.TestCase):
    """Run the real Broker on a pty; the test plays the XO on the master side."""

    def setUp(self):
        self.master, slave = pty.openpty()
        self.slave_path = os.ttyname(slave)
        os.close(slave)
        self.logdir = tempfile.mkdtemp()
        self.b = xb.Broker(self.slave_path, 115200, self.logdir)

    def tearDown(self):
        self.b.close()
        time.sleep(0.2)            # let the reader thread notice
        os.close(self.master)

    def xo_says(self, text):
        os.write(self.master, text.encode())
        time.sleep(0.3)

    def xo_hears(self, timeout=1.0):
        out = b""
        end = time.time() + timeout
        while time.time() < end:
            r, _, _ = select.select([self.master], [], [], 0.05)
            if r:
                out += os.read(self.master, 4096)
        return out.decode(errors="replace")

    def test_ofw_session(self):
        self.xo_says("Type the Esc key to interrupt automatic startup\r\nok ")
        self.assertEqual(self.b.handle({"cmd": "status"})["mode"], "ofw")
        self.b.handle({"cmd": "read", "timeout": 0.1})          # drain
        self.assertTrue(self.b.handle({"cmd": "send", "line": "printenv boot-device"})["ok"])
        self.assertIn("printenv boot-device", self.xo_hears())
        r = self.b.handle({"cmd": "send", "line": r"flash u:\bad.rom"})
        self.assertFalse(r["ok"])
        self.assertEqual(self.xo_hears(0.5), "", "refused command must not reach the XO")
        threading.Timer(0.3, lambda: self.xo_says("boot-device  ext:\\boot\\olpc.fth\r\nok ")).start()
        r = self.b.handle({"cmd": "read", "until": r"ok\s*$", "timeout": 3})
        self.assertTrue(r["matched"])
        self.assertIn("ext:\\boot\\olpc.fth", r["text"])
        with open(os.path.join(self.logdir, os.listdir(self.logdir)[0])) as fh:
            log = fh.read()
        self.assertIn("REFUSED", log)
        self.assertIn("> printenv boot-device", log)
        self.assertIn("< boot-device  ext:", log)

    def test_linux_session(self):
        self.xo_says("Welcome to OLPC Modern\r\nxo login: ")
        self.assertEqual(self.b.handle({"cmd": "status"})["mode"], "linux")
        self.assertTrue(self.b.handle({"cmd": "send", "line": "root"})["ok"])
        self.xo_says("# ")
        self.assertTrue(self.b.handle({"cmd": "send", "line": "cat /proc/cpuinfo"})["ok"])
        self.assertFalse(self.b.handle({"cmd": "send", "line": "dd if=x of=/dev/mmcblk0"})["ok"])
        heard = self.xo_hears()
        self.assertIn("cat /proc/cpuinfo", heard)
        self.assertNotIn("mmcblk0", heard)

    def test_unknown_mode_is_strict(self):
        # before any prompt is seen, the firmware rules apply
        self.assertEqual(self.b.handle({"cmd": "status"})["mode"], "unknown")
        self.assertFalse(self.b.handle({"cmd": "send", "line": "enable-security"})["ok"])


if __name__ == "__main__":
    unittest.main(verbosity=2)
