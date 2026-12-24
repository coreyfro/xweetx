# C4 raw captures + parsers (Instruction 43, 2026-12-13)

Taken by cron-1030 on the card (.152, bootid d4950eea) 19:17–19:22 UTC; pulled and analyzed by
cron-1200. Archived here because card /tmp may not survive a reboot. See
../c4-launch-cost-2026-12-13.md for the verdict tables.

- c4-calc.txt / c4-calc2.txt — `import calculate`, 2 valid runs (261 modules each)
- c4-jarabe2.txt / c4-jarabe3.txt — `import jarabe.main` via /tmp/c4j.py harness (headless),
  2 valid runs (432 modules each); lower bounds, see report Method
- c4-jarabe.txt — discarded: truncated first attempt (84 lines, ends mid-tree)
- analyze.py / tables.py / tree.py — parsers used for the report tables and the
  import-tree nesting claims (postorder reconstruction; python3, stdlib only)
