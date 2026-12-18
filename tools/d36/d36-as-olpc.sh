#!/bin/sh
# d36-as-olpc.sh "COMMAND" — run COMMAND in the guest as the session user
# with the live session's environment (DISPLAY + session bus). Same pattern
# as d35-wizard.sh's as_olpc. Used from the host driver via one ssh call.
su olpc -c "set -a; . /tmp/d35-ev/session.env; set +a; $*"