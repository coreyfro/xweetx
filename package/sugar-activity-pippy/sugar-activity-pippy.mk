################################################################################
#
# sugar-activity-pippy
#
################################################################################

# D23 (TASKS row D23; D11 report §4 Tier 1; architect A-85 Q1/Q2 + A-87):
# the v0.3 Tier-1 activity wave. Same shape as the WP-12 reference recipes
# (package/olpc-sugar-activity.mk): git fetch from the sugarlabs tag,
# installed by olpc-install-activity.sh. Pinned ref = the latest tag at
# writing: v76 = d172c91 (2023-07-05 17:55:15 +0100). D11 measured master
# (2026-06); the tag tree was re-audited here (0 py2-marker files, exec =
# sugar-activity3, D6 conformance PASS -- workshop/reports/
# d23-v03a-tier1-recipes-2026-12-17.md §3).
# activity.py:33 imports Vte at top level (the embedded terminal is
# the activity's core) <- vte (BR2_PACKAGE_VTE, v02term B3, already in
# the v02chat fragment); notebook.py uses GtkSource <- gtksourceview3 (our external package)
# (BR2_PACKAGE_GTKSOURCEVIEW3, same fragment). D11 §3 row 18: the repo
# is already py3/GTK3-ported (25 py3 / 28 gi marker files at master).
SUGAR_ACTIVITY_PIPPY_VERSION = v76
SUGAR_ACTIVITY_PIPPY_SITE = https://github.com/sugarlabs/Pippy.git
SUGAR_ACTIVITY_PIPPY_SITE_METHOD = git
SUGAR_ACTIVITY_PIPPY_LICENSE = GPL-2.0+, GPL-3.0+ and LGPL-2.1+
SUGAR_ACTIVITY_PIPPY_LICENSE_FILES = COPYING COPYING.GPLv3 COPYING.LGPLv2
SUGAR_ACTIVITY_PIPPY_DEPENDENCIES = $(OLPC_ACTIVITY_DEPENDENCIES) gtksourceview3 vte
SUGAR_ACTIVITY_PIPPY_INSTALL_TARGET_CMDS = $(OLPC_ACTIVITY_INSTALL_TARGET_CMDS)

$(eval $(generic-package))
