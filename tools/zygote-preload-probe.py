# SPDX-License-Identifier: GPL-2.0-or-later
# zygote-preload-probe.py ZYGOTE_DIR -- does the zygote's preload work on this tree? (build.sh, A-351)
#
# Runs under qemu-user with the target's python3: loads what zygote.py loads before it forks, and then asks for no
# socket and no thread MORE than before. Not "exactly one thread", as zygote.py itself does on the XO: /proc is the
# build host's, and qemu-i386 has a second thread of its own (found in N60). It finds a missing module, an instruction
# the XO doesn't have, and a preload that connects to X or the bus. Listening and forking are proven on a VM.
# Exit: 0 fine, 3 something left open; a missing module ends in a traceback (1).
import sys
sys.dont_write_bytecode = True          # nothing may be added to the target tree
sys.path.insert(0, sys.argv[1])
import zygote

before = zygote.process_state()
import sugar3.activity.activityinstance  # noqa: E402,F401
zygote.preload_gtk()
after = zygote.process_state()
new = (after[0] - before[0], after[1] - before[1])
print("zygote probe: %d modules, %d new sockets, %d new threads" % ((len(sys.modules),) + new))
sys.exit(0 if new == (0, 0) else 3)
