#!/bin/bash
# Attempt 10 (WP-18 step 2): modern Sugar 0.122 track. Same discipline as
# attempt 9 -- tmux session on smarty, everything inside a 4G no-swap scope
# at nice 19, DL_DIR pre-seeded, BR2_EXTERNAL explicit (the new recipes and
# Config.in sources live in the external tree). Log: attempt10.
cd ~/Build/Apps/buildroot
systemd-run --user --scope -p MemoryMax=4G -p MemorySwapMax=0 nice -n 19 \
  env BR2_EXTERNAL=$HOME/Build/Apps/xweetx BR2_JLEVEL=4 BR2_DL_DIR=$HOME/Build/dl \
  make O=output/xo1-modern 2>&1 | tee ~/Build/Apps/build-logs/apps-modern-probe-2026-12-07-attempt10.log
