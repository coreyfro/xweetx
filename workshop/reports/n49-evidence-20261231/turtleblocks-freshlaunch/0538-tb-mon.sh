#!/bin/sh
# N49 TurtleBlocks start watch: timestamped session-bus monitor on guest B.
# Started by the agent run of 2026-12-31 ~05:40 PST; killed by the same run.
export DISPLAY=:0
# Session-bus address: read from the running jarabe, the single source of truth.
JPID=$(ps w | grep "[j]arabe.main" | awk '{print $1}' | head -1)
ADDR=$(tr "\0" "\n" < /proc/$JPID/environ | grep "^DBUS_SESSION_BUS_ADDRESS=" | cut -d= -f2-)
export DBUS_SESSION_BUS_ADDRESS="$ADDR"
exec python3 /tmp/tb-mon-pty.py