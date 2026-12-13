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
################################################################################

SUGAR_ACTIVITY_TERMINAL_VERSION = v47
SUGAR_ACTIVITY_TERMINAL_SITE = https://github.com/sugarlabs/terminal-activity.git
SUGAR_ACTIVITY_TERMINAL_SITE_METHOD = git
SUGAR_ACTIVITY_TERMINAL_LICENSE = GPL-2.0+ or GPL-3.0+
SUGAR_ACTIVITY_TERMINAL_LICENSE_FILES = COPYING COPYING.GPLv3
SUGAR_ACTIVITY_TERMINAL_DEPENDENCIES = $(OLPC_ACTIVITY_DEPENDENCIES)
SUGAR_ACTIVITY_TERMINAL_INSTALL_TARGET_CMDS = $(OLPC_ACTIVITY_INSTALL_TARGET_CMDS)

$(eval $(generic-package))