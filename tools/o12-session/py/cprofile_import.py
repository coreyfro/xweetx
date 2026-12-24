#!/usr/bin/env python3
"""cprofile_import.py — D1's pending confirm/refute step, verbatim from
workshop/reports/d1-import-cost-by-cause-2026-12-16.md §Pending card half (A-49):
cProfile one representative widget import, headless, tmpfs-only. Run x3 plus
once under -X importtime for cross-check (the caller script does that).

Read-out (agent's analysis, not this script's): if the top consumers during
the import are C-level GObject registration calls (type_register, gobject md
metaclass machinery, __init_subclass__) rather than Python frames, A-49's
"registration, not bytecode" is confirmed -> P3's (compiled Sugar) ceiling
drops toward BODY; otherwise P3 is sized at the full REG+BODY.
"""
import cProfile
import io
import pstats

pr = cProfile.Profile()
pr.enable()
import sugar3.graphics.toolbutton          # A-49's representative widget
pr.disable()
s = io.StringIO()
pstats.Stats(pr, stream=s).sort_stats("tottime").print_stats(25)
print(s.getvalue())
