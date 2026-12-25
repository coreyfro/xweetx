#!/bin/sh
cd /tmp/n68 || exit 9
rm -f zygote.sock zygote.log
set -a; . /tmp/n68/session.env
set +a
nohup python3 /tmp/n68/zygote.py --socket /tmp/n68/zygote.sock --log /tmp/n68/zygote.log </dev/null >/dev/null 2>&1 &
i=0
while [ $i -lt 40 ]; do
    grep -q LISTENING /tmp/n68/zygote.log 2>/dev/null && break
    sleep 3; i=$((i+1))
done
grep -E "PRELOAD-COMPLETE|LISTENING" /tmp/n68/zygote.log | head -2