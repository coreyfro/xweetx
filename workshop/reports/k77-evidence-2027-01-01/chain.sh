#!/bin/sh
# K77 chain (A-449 s7) — 2027-01-01, cron-0330 run.
# 618lru kernel on .152, --apps 60, zygote runs; two invocations, different --before.
# series.py takes the "series" lock and runs owner-check.py before every restart.
cd "$HOME/Build/Personal/xweetx/tools/memlimit" || exit 1
python3 series.py "$HOME/xo-logs/k77" zygote9 zygote10 --fill "--apps 60" --before "uname -r; cat /sys/kernel/mm/lru_gen/min_ttl_ms"
rc1=$?
if [ $rc1 -ne 0 ]; then echo "k77 chain: first series stopped rc=$rc1 at $(date) — second not started"; exit 1; fi
python3 series.py "$HOME/xo-logs/k77" zygote11 zygote12 --fill "--apps 60" --before "uname -r; echo 1000 > /sys/kernel/mm/lru_gen/min_ttl_ms; cat /sys/kernel/mm/lru_gen/min_ttl_ms"
rc2=$?
echo "k77 chain rc: first=$rc1 second=$rc2 at $(date)"
exit $rc2