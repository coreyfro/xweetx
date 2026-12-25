#!/usr/bin/env python3
"""D100 measurement variant of the WP-13 zygote (A-267 order: D100 first).

zygote.py is NOT touched. This thin wrapper imports it and wraps preload(),
so the D100 phase probe (tools/d100/d100probe.py) installs at the end of
preload. Every wrap patches attributes of the already-imported sugar3/gtk
modules, so each forked child inherits them through sys.modules (the child
never re-imports sugar3 — that is the whole point of the zygote). The probe
is inert in the parent (the zygote never launches; its wrapped functions are
only ever called in children) and records only in the child (pid check in
d100probe.main_traced).

Usage is IDENTICAL to zygote.py:
    python3 zygote-d100.py --socket PATH [--log FILE] [--skip-audit]

The preload audit (A-49 X-socket hazard) still runs: the probe installs no
connections. The child's [D100] phase lines land in the per-launch log (the
zygote child dup2's fd 1/2 there before main()); grep '[D100]'.

Why a wrapper and not a copy of zygote.py: zygote.py (0.2-d26) is frozen —
K42 measured it, A-267 accepted it, and N67 will replace its client. A copy
would drift. This file is 30 lines and cannot drift.
"""

import os
import sys

_HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(_HERE, '..', 'wp13-zygote'))
sys.path.insert(0, _HERE)

import zygote          # noqa: E402  (the frozen prototype)
import d100probe       # noqa: E402


_orig_preload = zygote.preload


def _preload_d100():
    _orig_preload()
    n = d100probe.install()
    zygote.log("D100-PROBE-INSTALLED wraps=%d" % n)


zygote.preload = _preload_d100

if __name__ == '__main__':
    zygote.main()
