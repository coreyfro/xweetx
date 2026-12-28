#!/bin/sh
# N65 proof: activity launch before and after the zygote listens, using the
# argv form the shell's activityfactory.get_command() produces (N68-proven):
#   sugar-activity3 activity.Calculate -b org.laptop.Calculate
# Run on the WITH arm, as root.
J=$(ps -eo pid,args | grep '[j]arabe[.]main' | awk '{print $1}' | head -1)
[ -n "$J" ] || { echo "no jarabe"; exit 1; }
ENVV=$(tr '\0' '\n' < /proc/$J/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR|HOME|USER|LOGNAME|PATH|SHELL|SUGAR_PROFILE|SUGAR_LOCALEDIR|SUGAR_SCALING|LANG|LANGUAGE|LC_ALL|LC_MESSAGES|GSETTINGS_BACKEND|XDG_DATA_DIRS|XDG_CONFIG_HOME)=.' | tr '\n' ' ')
ACT=/usr/share/sugar/activities/Calculate.activity
[ -d "$ACT" ] || { echo "no Calculate bundle"; exit 1; }
SOCK=/tmp/sugar-zygote-1000.sock
ZP=$(ps -eo pid,args | grep '[z]ygote.py' | awk '{print $1}' | head -1)
# The canonical launch line, from the bundle's activity/activity.info:
#   exec = sugar-activity3 calculate.Calculate -s
# plus -b (the shell's get_command always passes it; -s needs it).
CMD="cd '$ACT' && env -i $ENVV sugar-activity3 calculate.Calculate -s -b org.laptop.Calculate"
echo "jarabe=$J zygote=$ZP sock=$([ -e $SOCK ] && echo exists || echo absent) uptime=$(cut -d' ' -f1 /proc/uptime)"
if [ ! -e "$SOCK" ]; then
  echo "=== PRE-LISTEN launch $(cut -d' ' -f1 /proc/uptime)"
  rm -f /tmp/n65-launch-pre.out
  su -s /bin/sh olpc -c "$CMD > /tmp/n65-launch-pre.out 2>&1" &
  sleep 6
  echo "--- pre output:"; cat /tmp/n65-launch-pre.out 2>/dev/null
  echo "--- pre activity procs:"; ps -eo pid,args | grep '[c]alculate' | head -2
fi
end=$(( $(date +%s) + 120 ))
while [ ! -e "$SOCK" ] && [ "$(date +%s)" -lt "$end" ]; do sleep 0.5; done
[ -e "$SOCK" ] || { echo "socket never appeared"; exit 1; }
echo "=== POST-LISTEN launch $(cut -d' ' -f1 /proc/uptime)"
rm -f /tmp/n65-launch-post.out
su -s /bin/sh olpc -c "$CMD > /tmp/n65-launch-post.out 2>&1" &
sleep 10
echo "--- post output:"; cat /tmp/n65-launch-post.out 2>/dev/null
echo "--- zygote children (ppid=$ZP):"
ps -eo pid,ppid,args | awk -v z="$ZP" '$2==z {print "  "$0}'
for p in $(ps -eo pid,ppid | awk -v z="$ZP" '$2==z {print $1}'); do
  echo "--- child $p env (LANG/SCALING/DISPLAY):"
  tr '\0' '\n' < /proc/$p/environ 2>/dev/null | grep -E '^(LANG|SUGAR_SCALING|DISPLAY|SUGAR_BUNDLE_ID|SUGAR_ACTIVITY_ROOT)=' | sed 's/^/    /'
done
echo "--- zygote log tail:"; tail -4 /home/olpc/.sugar-zygote.log