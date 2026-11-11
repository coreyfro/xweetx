#!/bin/sh
# Sequential Buildroot builds: xo1 then xo4, then combined SD image.
# Paths default to siblings of this repository, e.g. with the repo at
# ~/Build/Personal/xweetx:  ~/Build/Personal/{buildroot,build-logs,dl}.
# Override with BR=..., LOG=..., BR2_DL_DIR=... in the environment.
EXT=$(cd "$(dirname "$0")/.." && pwd)
ROOT=$(dirname "$EXT")
BR=${BR:-$ROOT/buildroot}
LOG=${LOG:-$ROOT/build-logs}
export BR2_DL_DIR=${BR2_DL_DIR:-$ROOT/dl}
[ -d "$BR" ] || { echo "Buildroot not found at $BR (set BR=...)" >&2; exit 1; }
mkdir -p $LOG $BR2_DL_DIR
cd $BR
for b in xo1 xo4; do
  # resume-safe: a board that already succeeded keeps its images; its build/
  # dir may have been cleaned, so re-running make would rebuild from scratch
  if grep -q "OK $b\$" $LOG/progress.txt 2>/dev/null && [ -f output/$b/images/rootfs.ext2 ]; then
    echo "$(date -u +%FT%TZ) SKIP $b (already built)" >> $LOG/progress.txt
    continue
  fi
  echo "$(date -u +%FT%TZ) START $b" >> $LOG/progress.txt
  make BR2_EXTERNAL=$EXT O=output/$b ${b}_defconfig > $LOG/$b-defconfig.log 2>&1
  if make O=output/$b > $LOG/$b-build.log 2>&1; then
    echo "$(date -u +%FT%TZ) OK $b" >> $LOG/progress.txt
    # keep images/ and host/ (genimage), drop intermediate build dirs (~10+ GB) -- unless KEEP_BUILD=1,
    # which keeps them so a follow-up `make O=output/$b <pkg>` (e.g. sugar) is incremental (needs ~15 GB per board)
    if [ "${KEEP_BUILD:-0}" != 1 ]; then
      rm -rf "${BR:?}/output/${b:?}/build" && echo "$(date -u +%FT%TZ) cleaned output/$b/build" >> $LOG/progress.txt
    fi
  else
    echo "$(date -u +%FT%TZ) FAIL $b" >> $LOG/progress.txt
  fi
done
if grep -q "OK xo1" $LOG/progress.txt && grep -q "OK xo4" $LOG/progress.txt; then
  if $EXT/scripts/mk-sdimage.sh $BR > $LOG/sdimage.log 2>&1; then echo "$(date -u +%FT%TZ) OK sdimage" >> $LOG/progress.txt
  else echo "$(date -u +%FT%TZ) FAIL sdimage" >> $LOG/progress.txt; fi
fi
echo "$(date -u +%FT%TZ) DONE" >> $LOG/progress.txt
