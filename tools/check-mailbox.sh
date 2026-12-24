#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# check-mailbox.sh LAST_SEEN -- a quick, non-blocking look at the repo mailbox (WORKPACKAGES rule 11).
#
# One `git fetch`, then reads workshop/HERMES-NEXT.md (or HERMES-NEXT-$MAILBOX.md) from origin/main, without touching the
# working tree. Prints "Instruction N is waiting" and exits 0 when N > LAST_SEEN; exits 1, silently, otherwise; exits 2 if the
# fetch fails. wait-for-instructions.sh blocks until something arrives; this one is for *while you work*: run it
# between steps, before any long build or XO session, before ending a turn, and inside any loop that watches a build,
# so a new instruction reaches you within minutes.
set -u
LAST=${1:?usage: check-mailbox.sh LAST_SEEN}
NEXT=workshop/HERMES-NEXT${MAILBOX:+-$MAILBOX}.md
cd "$(dirname "$0")/.." || exit 2
git fetch -q origin 2>/dev/null || { echo "check-mailbox: git fetch failed" >&2; exit 2; }
n=$(git show "origin/main:$NEXT" 2>/dev/null | sed -n 's/^Instruction: *\([0-9][0-9]*\).*/\1/p' | head -1)
if [ -n "$n" ] && [ "$n" -gt "$LAST" ]; then
  echo "Instruction $n is waiting: git pull --rebase, then read $NEXT"
  exit 0
fi
exit 1
