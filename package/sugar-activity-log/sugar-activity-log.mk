################################################################################
#
# sugar-activity-log
#
################################################################################

# D23 (TASKS row D23; D11 report §4 Tier 1; architect A-85 Q1/Q2 + A-87):
# the v0.3 Tier-1 activity wave. Same shape as the WP-12 reference recipes
# (package/olpc-sugar-activity.mk): git fetch from the sugarlabs tag,
# installed by olpc-install-activity.sh. Pinned ref = the latest tag at
# writing: v42 = 0c45118 (2020-03-19 13:33:40 +1100). D11 measured master
# (2026-06); the tag tree was re-audited here (0 py2-marker files, exec =
# sugar-activity3, D6 conformance PASS -- workshop/reports/
# d23-v03a-tier1-recipes-2026-12-17.md §3).
# Baseline deps only (D11 §3 row 12): Gtk/Gdk/Gio/GLib/Pango, all
# in the v02chat image; no external binaries.
SUGAR_ACTIVITY_LOG_VERSION = v42
SUGAR_ACTIVITY_LOG_SITE = https://github.com/sugarlabs/log-activity.git
SUGAR_ACTIVITY_LOG_SITE_METHOD = git
SUGAR_ACTIVITY_LOG_LICENSE = MIT and GPL-2.0+
SUGAR_ACTIVITY_LOG_LICENSE_FILES = COPYING
SUGAR_ACTIVITY_LOG_DEPENDENCIES = $(OLPC_ACTIVITY_DEPENDENCIES)
SUGAR_ACTIVITY_LOG_INSTALL_TARGET_CMDS = $(OLPC_ACTIVITY_INSTALL_TARGET_CMDS)

$(eval $(generic-package))
