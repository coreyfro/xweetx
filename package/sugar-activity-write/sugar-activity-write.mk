################################################################################
#
# sugar-activity-write
#
# Instruction 43 B5 (2026-12-13): the Write activity, into the v02 line.
# Same shape as the other activity recipes (package/olpc-sugar-activity.mk):
# git fetch from the sugarlabs tag, installed by olpc-install-activity.sh.
# v101 is the latest TAG (2019-09-12); master carries newer commits (2026-03:
# Weblate translations, a sugarai chat sidebar) but no newer tag. v101's
# architecture matches what this image provides: it loads AbiWord through
# GObject introspection (widgets.py: gi.require_version('Abi', '2.9') with a
# '3.0' fallback -- the typelib BR2_PACKAGE_ABIWORD builds is Abi-3.0), and
# its activity.info exec is sugar-activity3 AbiWordActivity.AbiWordActivity.
# The repo keeps its modules at the top level with activity/activity.info --
# the installer copies the tree as-is, and exec resolves from the bundle root.
# Runtime deps: Abi-3.0 typelib <- BR2_PACKAGE_ABIWORD (hard dep below);
# TelepathyGLib (the chat sidebar) <- the telepathy stack already in the v02
# base; dbus <- BR2_PACKAGE_PYTHON3_DBUS (base); datastore <- sugar3-datastore
# (base). The sugarai API module is bundled in the tree (sugarai_api.py).
################################################################################

SUGAR_ACTIVITY_WRITE_VERSION = v101
SUGAR_ACTIVITY_WRITE_SITE = https://github.com/sugarlabs/write-activity.git
SUGAR_ACTIVITY_WRITE_SITE_METHOD = git
SUGAR_ACTIVITY_WRITE_LICENSE = GPL-2.0+
SUGAR_ACTIVITY_WRITE_LICENSE_FILES = COPYING
SUGAR_ACTIVITY_WRITE_DEPENDENCIES = $(OLPC_ACTIVITY_DEPENDENCIES) abiword
SUGAR_ACTIVITY_WRITE_INSTALL_TARGET_CMDS = $(OLPC_ACTIVITY_INSTALL_TARGET_CMDS)

$(eval $(generic-package))