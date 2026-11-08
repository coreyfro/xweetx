#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# run-reference.sh DS_RUN_DIR [--no-service]
# Run datastore_conformance.py against a reference Sugar 0.12x datastore on a private
# session bus with a throwaway profile. DS_RUN_DIR holds lib/{carquinyol,sugar3} and
# bin/datastore-service (see README.md). --no-service: negative check (must FAIL).
set -u
R=${1:?usage: $0 DS_RUN_DIR [--no-service]}; MODE=${2:-}
PY=${PY:-/usr/bin/python3.12}
SUITE=$(cd "$(dirname "$0")" && pwd)/datastore_conformance.py
H=$(mktemp -d); export HOME=$H SUGAR_HOME=$H/.sugar SUGAR_PROFILE=default
set -- $(dbus-daemon --session --fork --print-address=1 --print-pid=1 | tr '\n' ' ')
export DBUS_SESSION_BUS_ADDRESS=$1; BUSPID=$2
DSPID=
if [ "$MODE" != --no-service ]; then
    PYTHONPATH=$R/lib $PY $R/bin/datastore-service > "$H/ds.log" 2>&1 & DSPID=$!
    sleep 2
fi
timeout 120 $PY "$SUITE" --profile-dir "$H/.sugar/default"; RC=$?
[ -n "$DSPID" ] && kill $DSPID 2>/dev/null
kill $BUSPID 2>/dev/null
rm -rf "$H"
exit $RC
