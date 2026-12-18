#!/bin/sh
# d36-intro-guest.sh — walk the first-run intro wizard: find the Next button
# via AT-SPI and click it (xtest move+click) until it is gone (max 6 clicks).
# Recipe: tools/o12-session/steps/00b-intro.sh (A-93) + D28 needle quoting.
# Runs in the guest as root. Prints INTRO-GONE or INTRO-STUCK.
T=/tmp/d36-tools
olpc() { su olpc -c "set -a; . /tmp/d35-ev/session.env; set +a; $1"; }
i=0
while [ $i -lt 6 ]; do
    HIT=$(olpc "python3 $T/find_node.py 'Next'" 2>/dev/null | grep '^HIT' | head -1)
    if [ -z "$HIT" ]; then
        echo "INTRO-GONE after $i clicks"
        exit 0
    fi
    # HIT format: HIT <x> <y> <w> <h> <role> <name...>
    set -- $HIT
    CX=$(( $2 + $4 / 2 ))
    CY=$(( $3 + $5 / 2 ))
    echo "CLICK $i at $CX,$CY ($6 $7 $8 $9)"
    olpc "python3 $T/xo-xtest.py move $CX $CY; python3 $T/xo-xtest.py click" >/dev/null 2>&1
    i=$((i + 1))
    sleep 2.5
done
echo "INTRO-STUCK after 6 clicks"
exit 1