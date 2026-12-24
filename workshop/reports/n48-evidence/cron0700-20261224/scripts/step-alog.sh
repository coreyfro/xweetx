#!/bin/sh
# c0700 A-side: logs around the invite click (15:34:39 UTC) + which path ran
echo '=== A shell.log tail ==='
tail -15 /home/olpc/.sugar/default/logs/shell.log 2>/dev/null
echo '=== A journal 15:34:00-15:36:00 (invite-ish) ==='
journalctl --since '2026-12-24 15:34:00' --until '2026-12-24 15:36:30' --no-pager 2>/dev/null | grep -iE 'invite|dispatch|deprecated|muc|presence|buddy|error|warn' | head -15
echo '=== A: any jarabe stderr capture? ==='
ls -la /tmp/jarabe*.log /tmp/*.out 2>/dev/null | head -5
