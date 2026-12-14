#!/bin/sh
# Ensure the Buildroot tree carries the XWEETX patch set (architect note A-53 item 1, 2026-12-14).
#
# A release must build from a fresh clone of Buildroot 2026.02.3 plus patches/buildroot/*.patch --
# never from a tree that drifted by hand (the v0.1 blocker A-53 names: smarty's tree carried
# uncommitted local fixes for days). This script makes that guarantee mechanical: for every patch,
# in order, the tree either already carries it (skip), can carry it cleanly (apply), or has
# drifted (fail; reconcile by hand). tools/build.sh and tools/build-xo4.sh run it before the
# first make, so a fresh clone is build-complete after one command and a drifted tree never builds.
#
# usage: apply-buildroot-patches.sh <buildroot-dir> [--check-only]
#   default      apply what is missing, skip what is already there, fail on drift
#   --check-only report the state, change nothing (exit 1 when something is missing or drifted)
set -eu
BR=${1:?usage: apply-buildroot-patches.sh <buildroot-dir> [--check-only]}
CHECK_ONLY=${2:-}
EXT=$(cd "$(dirname "$0")/.." && pwd)

[ -d "$BR/.git" ] || { echo "FAIL: $BR is not a git checkout" >&2; exit 2; }
cd "$BR"
echo "tree: $(git describe --tags 2>/dev/null || git rev-parse --short HEAD) at $(pwd)"

rc=0
for p in "$EXT"/patches/buildroot/*.patch; do
  n=$(basename "$p")
  if git apply --reverse --check "$p" 2>/dev/null; then
    echo "ok:      $n (already applied)"
  elif git apply --check "$p" 2>/dev/null; then
    if [ "$CHECK_ONLY" = "--check-only" ]; then
      echo "missing: $n (would apply cleanly)"
      rc=1
    else
      git apply "$p"
      echo "applied: $n (was missing)"
    fi
  else
    echo "DRIFT:   $n matches neither state in $BR -- reconcile by hand (A-53)" >&2
    rc=1
  fi
done

if [ "$rc" = 0 ]; then
  echo "OK: the tree carries the full XWEETX patch set"
else
  echo "NOT OK: see above (exit 1)" >&2
fi
exit $rc