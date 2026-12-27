#!/bin/bash
# What runs on this machine and what does it cost? Reads only: starts, stops and changes nothing, needs no root.
#   ssh smarty 'bash -s' < tools/host-audit.sh > ~/smarty-audit-raw.txt        (D109)
# Shows program names, not their arguments: those can hold keys. The output still describes someone's private machine:
# never commit it.
h() { printf '\n== %s ==\n' "$1"; }
have() { command -v "$1" >/dev/null 2>&1; }

h "memory"; free -m; grep -E '^(MemAvailable|Shmem|SwapCached|Slab|SReclaimable|SUnreclaim|AnonPages):' /proc/meminfo
h "swap in RAM (zram: the TOTAL column is real memory)"; have zramctl && zramctl; cat /proc/swaps
h "GPU memory"; for f in /sys/class/drm/card[0-9]*/device/mem_info_gtt_used; do [ -r "$f" ] && echo "$f $(( $(cat "$f") >> 20 )) MB"; done
h "files that live in RAM"; df -m -t tmpfs 2>/dev/null
for d in /dev/shm /tmp; do [ "$(stat -f -c %T "$d")" != tmpfs ] || timeout 20 du -xsm "$d"/* 2>/dev/null; done | sort -rn | head -10
h "zombies (Z) and stuck in the kernel (D)"; ps -eo pid,ppid,stat,etimes,comm | awk 'NR==1 || $3 ~ /^[ZD]/'
h "zombies: their parents"; for p in $(ps -eo ppid,stat | awk '$2 ~ /^Z/ {print $1}' | sort -u); do ps -o pid,ppid,etimes,comm -p "$p" --no-headers; done
h "30 biggest (MB resident, days up, CPU seconds, group = service or login it belongs to)"
ps -eo pid,ppid,rss,etimes,cputimes,comm --sort=-rss --no-headers | head -30 | while read -r pid ppid rss up cpu comm; do
    [ -r "/proc/$pid/cgroup" ] && [ "$rss" -gt 0 ] || continue
    printf '%8s %8s %7d MB %6.1f d %8s s  %-18s %s\n' "$pid" "$ppid" $((rss / 1024)) "$(awk "BEGIN{print $up/86400}")" "$cpu" "$comm" "$(tail -1 "/proc/$pid/cgroup" 2>/dev/null | sed 's#.*/##')"
done
h "virtual machines, builds, watchers (pid, days up, folder)"
for pid in $(pgrep -f 'qemu-system|buildroot|tail -f|inotifywait|sleep|ssh -' 2>/dev/null); do
    [ "$pid" = $$ ] && continue
    printf '%8s %6.1f d  %-18s %s\n' "$pid" "$(ps -o etimes= -p "$pid" 2>/dev/null | awk '{print $1/86400}')" "$(cat "/proc/$pid/comm" 2>/dev/null)" "$(readlink "/proc/$pid/cwd" 2>/dev/null)"
done
have tmux && { h "tmux"; tmux ls 2>&1; }
if have systemctl; then
    h "running services: system"; systemctl list-units --type=service --state=running --no-legend --plain 2>&1 | awk '{print $1}' | while read -r u; do
        m=$(systemctl show -p MemoryCurrent --value "$u" 2>/dev/null); case "$m" in ''|*[!0-9]*) m=0 ;; esac; printf '%7d MB  %s\n' $((m >> 20)) "$u"; done | sort -rn
    h "running services: user"; systemctl --user list-units --type=service --state=running --no-legend --plain 2>&1 | awk '{print $1}'
    h "failed"; systemctl --failed --no-legend --plain 2>&1; systemctl --user --failed --no-legend --plain 2>&1
    h "graphical login"; systemctl get-default; systemctl is-active display-manager 2>&1
fi
have docker && { h "containers"; timeout 20 docker ps --format '{{.Names}}  {{.Status}}' 2>&1; timeout 30 docker stats --no-stream --format '{{.Name}}  {{.MemUsage}}' 2>&1; }
h "programs that wait for connections"; ss -ltnpH 2>/dev/null | awk '{print $4, $6}' | sed 's/users:((//;s/,pid=/ /;s/,fd=.*//' | sort -u
h "disk"; df -h "$HOME"
exit 0
