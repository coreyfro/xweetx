#!/bin/sh
# cron-0500: AT-SPI tree snapshot of one guest; prints window/frame structure
su -s /bin/sh olpc -c "python3 /root/d67-tools/session_env.py /tmp/.d67-session.env" >/dev/null 2>&1
chmod 644 /tmp/.d67-session.env 2>/dev/null
su -s /bin/sh olpc -c "set -a; . /tmp/.d67-session.env; set +a; python3 /root/d36-tree.py 12 8000" > /tmp/cron0500-tree.txt 2>/dev/null
echo "tree lines: $(wc -l < /tmp/cron0500-tree.txt)"
echo "--- applications/windows/frames ---"
grep -nE '\|(application|window|frame)\|' /tmp/cron0500-tree.txt | head -25
echo "--- toolbar/text-entry bits ---"
grep -nE 'tool bar|text$\||entry' /tmp/cron0500-tree.txt | head -15