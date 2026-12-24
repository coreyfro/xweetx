#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# wait-for-instructions.sh LAST_DONE [MAX_HOURS] -- the agent's side of the repo mailbox (WORKPACKAGES rule 11).
#
# MAILBOX=apps selects the apps agent's mailbox (workshop/HERMES-NEXT-apps.md); unset is the systems agent's.
# Blocks until workshop/HERMES-NEXT.md (or HERMES-NEXT-$MAILBOX.md) on origin/main carries an "Instruction: N" with N greater than LAST_DONE,
# then prints that number and exits 0. Polls every POLL seconds (default 120) with `git fetch` and reads the file
# from origin/main, so it never touches the working tree or unpushed commits. Exits 3 after MAX_HOURS
# (default 12) with nothing new: report "idle" in workshop/reports/HERMES-STATUS.md and run it again.
# Run it from the repository, in tmux or as a long-running tool call: it prints a heartbeat line every 30 min.
set -u
LAST=${1:?usage: wait-for-instructions.sh LAST_DONE [MAX_HOURS]}
MAX_H=${2:-12}
POLL=${POLL:-120}
NEXT=workshop/HERMES-NEXT${MAILBOX:+-$MAILBOX}.md
cd "$(dirname "$0")/.." || exit 2
start=$(date +%s); beat=$start
while :; do
  git fetch -q origin 2>/dev/null || echo "wait-for-instructions: git fetch failed (will retry)" >&2
  n=$(git show "origin/main:$NEXT" 2>/dev/null | sed -n 's/^Instruction: *\([0-9][0-9]*\).*/\1/p' | head -1)
  if [ -n "$n" ] && [ "$n" -gt "$LAST" ]; then
    echo "Instruction $n is ready: git pull --rebase, then read $NEXT"
    exit 0
  fi
  t=$(date +%s)
  [ $((t - start)) -ge $((MAX_H * 3600)) ] && { echo "nothing newer than $LAST after ${MAX_H} h"; exit 3; }
  [ $((t - beat)) -ge 1800 ] && { echo "$(date -u +%H:%MZ) still waiting (last done: $LAST, newest: ${n:-none})"; beat=$t; }
  sleep "$POLL"
done
