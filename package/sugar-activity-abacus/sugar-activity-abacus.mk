################################################################################
#
# sugar-activity-abacus
#
################################################################################

# D23 (TASKS row D23; D11 report §4 Tier 1; architect A-85 Q1/Q2 + A-87):
# the v0.3 Tier-1 activity wave. Same shape as the WP-12 reference recipes
# (package/olpc-sugar-activity.mk): git fetch from the sugarlabs tag,
# installed by olpc-install-activity.sh. Pinned ref = the latest tag at
# writing: v62 = 64ae19e (2022-11-30 06:56:58 +1100). D11 measured master
# (2026-06); the tag tree was re-audited here (0 py2-marker files, exec =
# sugar-activity3, D6 conformance PASS -- workshop/reports/
# d23-v03a-tier1-recipes-2026-12-17.md §3).
# Baseline deps only: Gdk/GObject/Gtk/GdkPixbuf/Pango/PangoCairo (the
# last via pycairo, v02 base); ImageMagick convert optional-absent
# (D11 §3 row 16).
SUGAR_ACTIVITY_ABACUS_VERSION = v62
SUGAR_ACTIVITY_ABACUS_SITE = https://github.com/sugarlabs/activity-abacus.git
SUGAR_ACTIVITY_ABACUS_SITE_METHOD = git
SUGAR_ACTIVITY_ABACUS_LICENSE = GPL-3.0+
SUGAR_ACTIVITY_ABACUS_LICENSE_FILES = COPYING
SUGAR_ACTIVITY_ABACUS_DEPENDENCIES = $(OLPC_ACTIVITY_DEPENDENCIES)
SUGAR_ACTIVITY_ABACUS_INSTALL_TARGET_CMDS = $(OLPC_ACTIVITY_INSTALL_TARGET_CMDS)

$(eval $(generic-package))
