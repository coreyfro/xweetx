################################################################################
#
# sugar-activity-chart
#
################################################################################

# D23 (TASKS row D23; D11 report §4 Tier 1; architect A-85 Q1/Q2 + A-87):
# the v0.3 Tier-1 activity wave. Same shape as the WP-12 reference recipes
# (package/olpc-sugar-activity.mk): git fetch from the sugarlabs tag,
# installed by olpc-install-activity.sh. Pinned ref = the latest tag at
# writing: v13 = ad24e24 (2019-10-24 19:06:51 +1100). D11 measured master
# (2026-06); the tag tree was re-audited here (0 py2-marker files, exec =
# sugar-activity3, D6 conformance PASS -- workshop/reports/
# d23-v03a-tier1-recipes-2026-12-17.md §3).
# Baseline deps only (Gdk/Gio/GObject/Gtk + the bundled sugarpycha
# package); no external binaries, no new typelibs (D11 §3 row 19).
SUGAR_ACTIVITY_CHART_VERSION = v13
SUGAR_ACTIVITY_CHART_SITE = https://github.com/sugarlabs/chart.git
SUGAR_ACTIVITY_CHART_SITE_METHOD = git
SUGAR_ACTIVITY_CHART_LICENSE = GPL-3.0+ and GPL-2.0+
SUGAR_ACTIVITY_CHART_LICENSE_FILES = COPYING COPYING.GPLv2
SUGAR_ACTIVITY_CHART_DEPENDENCIES = $(OLPC_ACTIVITY_DEPENDENCIES)
SUGAR_ACTIVITY_CHART_INSTALL_TARGET_CMDS = $(OLPC_ACTIVITY_INSTALL_TARGET_CMDS)

$(eval $(generic-package))
