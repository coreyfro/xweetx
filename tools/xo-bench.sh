#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# xo-bench.sh -- SPEC section 12 "Requirements and performance targets": the same benchmarks the 2026-11-09
# recon ran on the stock OLPC OS (tools/xo-recon.sh section 16), so our numbers compare with stock directly,
# plus the memory figure the targets use. Runs ON the XO, as root, and prints key=value lines:
#
#   ssh root@XO 'sh -s' < tools/xo-bench.sh
#
# Non-destructive: reads /dev/zero, writes nothing. Takes 1-2 minutes on the XO-1. Run it with the machine
# otherwise idle; set SUGAR_IDLE=1 in the environment when Sugar's home view is up and idle (the RAM target is
# defined for that state). With tools/kernel-ab.sh, BENCH=1 runs it on every kernel that boots.
#
# Stock XO-1 (OLPC OS 11.3.0 build 883, kernel 2.6.35, Sugar 0.94.1; recon 2026-11-09): awk_loop 8.84 s, py_loop 10.80 s, py_start_x5 1.87 s,
# md5 2.77 s, sha1 6.95 s, sha256 12.80 s, dd_zero 576 MB/s; RAM in use with Sugar idle about 123 MB.
PATH=$PATH:/sbin:/usr/sbin
have() { command -v "$1" >/dev/null 2>&1; }
now() { cut -d' ' -f1 /proc/uptime; }                        # 10 ms resolution, no date %N needed
since() { awk -v a="$1" -v b="$(now)" 'BEGIN { printf "%.2f", b - a }'; }
PY=""; for p in python2 python python3; do have $p && { PY=$p; break; }; done

echo "bench_kernel=$(uname -r)"
echo "bench_sugar_idle=${SUGAR_IDLE:-0}"
echo "bench_sugar_procs=$(ps 2>/dev/null | grep -c '[s]ugar-session')"
echo "bench_load1=$(cut -d' ' -f1 /proc/loadavg)"

t=$(now); awk 'BEGIN{s=0;for(i=0;i<2000000;i++)s+=i%7;print s}' >/dev/null; echo "bench_awk_loop_s=$(since "$t")"
if [ -n "$PY" ]; then
  echo "bench_python=$PY"
  t=$(now); $PY -c 'sum(i*i for i in range(1000000))'; echo "bench_py_loop_s=$(since "$t")"
  t=$(now); for i in 1 2 3 4 5; do $PY -c pass; done; echo "bench_py_start_x5_s=$(since "$t")"
fi
for h in md5sum sha1sum sha256sum; do
  have $h || continue
  t=$(now); dd if=/dev/zero bs=1M count=64 2>/dev/null | $h >/dev/null; echo "bench_${h%sum}_64mb_s=$(since "$t")"
done
t=$(now); dd if=/dev/zero of=/dev/null bs=1M count=512 2>/dev/null
echo "bench_dd_zero_mbps=$(awk -v s="$(since "$t")" 'BEGIN { if (s > 0) printf "%d", 512 / s; else print "?" }')"

# Memory: the SPEC target is "MemTotal - MemFree - Buffers - Cached", with Sugar's home view idle.
awk '/^MemTotal:/{t=$2} /^MemFree:/{f=$2} /^Buffers:/{b=$2} /^Cached:/{c=$2} /^MemAvailable:/{a=$2}
     /^SwapTotal:/{st=$2} /^SwapFree:/{sf=$2}
     /^Slab:/{sl=$2} /^KernelStack:/{ks=$2} /^PageTables:/{pt=$2} /^Shmem:/{sh=$2} /^AnonPages:/{an=$2}
     /^Percpu:/{pc=$2} /^VmallocUsed:/{vm=$2}
     END { printf "bench_mem_total_kb=%d\nbench_mem_used_kb=%d\nbench_mem_available_kb=%d\nbench_swap_used_kb=%d\n",
           t, t - f - b - c, a, st - sf
           # where "used" goes (2026-12-06: 7.3.4 showed ~18 MB less than 6.18 two minutes after boot)
           printf "bench_mem_anon_kb=%d\nbench_mem_slab_kb=%d\nbench_mem_kstack_kb=%d\nbench_mem_pagetables_kb=%d\n", an, sl, ks, pt
           printf "bench_mem_shmem_kb=%d\nbench_mem_percpu_kb=%d\nbench_mem_vmalloc_kb=%d\n", sh, pc, vm }' /proc/meminfo
