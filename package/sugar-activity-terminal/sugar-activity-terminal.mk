################################################################################
#
# sugar-activity-terminal
#
# Instruction 43 B3 (2026-12-12): the Terminal activity, into the v02 line.
# Same shape as the wave-1 recipes (package/olpc-sugar-activity.mk): git fetch
# from the sugarlabs tag, installed by olpc-install-activity.sh. Unlike the
# others the repo keeps its modules at the top level (terminal.py, widgets.py,
# helpbutton.py) with activity/activity.info -- the installer copies the tree
# as-is, which is the layout the distro bundles ship (exec resolves
# terminal.TerminalActivity from the bundle root). Runtime dep: the Vte-2.91
# typelib from BR2_PACKAGE_VTE (the fragment enables both together); the
# activity tries require_version('Vte','2.91') then '2.90' (terminal.py:33-35).
# 0001-terminal-guard-the-proc-environ-read-when-saving-tabs.patch: A-37 fix 2
# (2026-12-13) -- the tab-save /proc/<pid>/environ + cwd reads raise on a
# non-dumpable VTE child, which killed Terminal's close handler (the v0.2 card
# sweep: "Terminal opens but won't close"). Guarded; falls back to no saved
# environment, the same as the killed-terminal branch.
# 0002-terminal-use-ConfigParser-read_file-instead-of-readfp.patch: A-78 (2026-12-16) --
# ConfigParser.readfp was removed in Python 3.12; the image runs 3.14, so the activity
# crashed at start-up once a terminalrc existed (K10 §4). read_file is the drop-in.
################################################################################

SUGAR_ACTIVITY_TERMINAL_VERSION = v47
SUGAR_ACTIVITY_TERMINAL_SITE = https://github.com/sugarlabs/terminal-activity.git
SUGAR_ACTIVITY_TERMINAL_SITE_METHOD = git
SUGAR_ACTIVITY_TERMINAL_LICENSE = GPL-2.0+ or GPL-3.0+
SUGAR_ACTIVITY_TERMINAL_LICENSE_FILES = COPYING COPYING.GPLv3
SUGAR_ACTIVITY_TERMINAL_DEPENDENCIES = $(OLPC_ACTIVITY_DEPENDENCIES)
SUGAR_ACTIVITY_TERMINAL_INSTALL_TARGET_CMDS = $(OLPC_ACTIVITY_INSTALL_TARGET_CMDS)

$(eval $(generic-package))