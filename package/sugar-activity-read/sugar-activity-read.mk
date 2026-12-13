################################################################################
#
# sugar-activity-read
#
# Instruction 43 B4 (2026-12-13): the Read activity, into the v02 line.
# Same shape as the other activity recipes (package/olpc-sugar-activity.mk):
# git fetch from the sugarlabs tag, installed by olpc-install-activity.sh.
# v124 is the latest tag at writing (activity.info: activity_version = 124;
# the tag commit, 2024-03-16, carries the Evince version fix e6f65c4). The
# repo keeps its modules at the top level (readactivity.py, the adapters,
# epubview/) with activity/activity.info -- the installer copies the tree
# as-is, and exec resolves readactivity.ReadActivity from the bundle root.
# Runtime deps (board/common/sugar-v02read.fragment enables them together):
#   - EvinceDocument/EvinceView 3.0 typelibs <- BR2_PACKAGE_EVINCE
#     (evinceadapter.py:7-8; adapters are imported lazily per mime type)
#   - cairo                                  <- BR2_PACKAGE_PYTHON_PYCAIRO
#     (readactivity.py:27, top level)
#   - dbus                                   <- BR2_PACKAGE_PYTHON3_DBUS
#     (readactivity.py:30; already in the v02 base config)
# Known v0.2 limitation: the EPUB adapter imports WebKit2 (via the bundled
# epubview/), which is deliberately absent from the XO image (no SSE2);
# epubs will not open. PDF/text/comics are B4's scope.
################################################################################

SUGAR_ACTIVITY_READ_VERSION = v124
SUGAR_ACTIVITY_READ_SITE = https://github.com/sugarlabs/read-activity.git
SUGAR_ACTIVITY_READ_SITE_METHOD = git
SUGAR_ACTIVITY_READ_LICENSE = GPL-2.0+ and LGPL-2.0+
SUGAR_ACTIVITY_READ_LICENSE_FILES = COPYING COPYING.LGPLv2
SUGAR_ACTIVITY_READ_DEPENDENCIES = $(OLPC_ACTIVITY_DEPENDENCIES)
SUGAR_ACTIVITY_READ_INSTALL_TARGET_CMDS = $(OLPC_ACTIVITY_INSTALL_TARGET_CMDS)

$(eval $(generic-package))