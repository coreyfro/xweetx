#!/bin/sh
# d36-intro2-guest.sh — step-aware first-run intro walk:
#   color step        -> click Next
#   grade step        -> click a grade figure, then Done
#   gender step       -> click a gender figure, then Done/Next
#   generic           -> Next, else Done
#   no intro needle   -> INTRO-GONE
# Runs in the guest as root; needs /tmp/d35-ev/session.env live.
T=/tmp/d36-tools
olpc() { su olpc -c "set -a; . /tmp/d35-ev/session.env; set +a; $1"; }
hit() { olpc "python3 $T/find_node.py '$1'" 2>/dev/null | grep '^HIT' | head -1; }
click_hit() { # click_hit HITLINE
    set -- $1
    CX=$(( $2 + $4 / 2 ))
    CY=$(( $3 + $5 / 2 ))
    olpc "python3 $T/xo-xtest.py move $CX $CY; python3 $T/xo-xtest.py click" >/dev/null 2>&1
    echo "  clicked ($CX,$CY)"
}
i=0
while [ $i -lt 10 ]; do
    i=$((i + 1))
    if [ -n "$(hit 'change color')" ]; then
        echo "STEP color"
        N=$(hit 'Next')
        if [ -n "$N" ]; then click_hit "$N"; else echo "  no Next on color step"; fi
        sleep 3
        continue
    fi
    if [ -n "$(hit 'Select grade')" ]; then
        echo "STEP grade"
        F=$(hit '5th Grade')
        [ -z "$F" ] && F=$(hit 'Adult')
        if [ -n "$F" ]; then click_hit "$F"; else echo "  no grade figure found"; fi
        sleep 2
        D=$(hit 'Done')
        if [ -n "$D" ]; then click_hit "$D"; else echo "  no Done on grade step"; fi
        sleep 3
        continue
    fi
    if [ -n "$(hit 'Select gender')" ]; then
        echo "STEP gender"
        F=$(hit 'girl')
        [ -z "$F" ] && F=$(hit 'boy')
        [ -z "$F" ] && F=$(hit 'female')
        [ -z "$F" ] && F=$(hit 'male')
        if [ -n "$F" ]; then click_hit "$F"; else echo "  no gender figure found"; fi
        sleep 2
        D=$(hit 'Done')
        if [ -n "$D" ]; then
            click_hit "$D"
        else
            N=$(hit 'Next')
            [ -n "$N" ] && click_hit "$N"
        fi
        sleep 3
        continue
    fi
    N=$(hit 'Next')
    if [ -n "$N" ]; then
        echo "STEP generic-next"
        click_hit "$N"
        sleep 3
        continue
    fi
    D=$(hit 'Done')
    if [ -n "$D" ]; then
        echo "STEP generic-done"
        click_hit "$D"
        sleep 3
        continue
    fi
    echo "INTRO-GONE after $((i - 1)) actions"
    exit 0
done
echo "INTRO-STUCK after 10 actions"
exit 1