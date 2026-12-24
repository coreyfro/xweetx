################################################################################
#
# sugar-activity-clock
#
################################################################################

# D23 (TASKS row D23; D11 report §4 Tier 1; architect A-85 Q1/Q2 + A-87):
# the v0.3 Tier-1 activity wave. Same shape as the WP-12 reference recipes
# (package/olpc-sugar-activity.mk): git fetch from the sugarlabs tag,
# installed by olpc-install-activity.sh. Pinned ref = the latest tag at
# writing: v22.1 = 277b237 (2020-02-17 16:09:56 +1100). D11 measured master
# (2026-06); the tag tree was re-audited here (0 py2-marker files, exec =
# sugar-activity3, D6 conformance PASS -- workshop/reports/
# d23-v03a-tier1-recipes-2026-12-17.md §3).
# Gst for the alarm/chime sounds <- gstreamer1 + plugins-base;
# Rsvg-2.0 (clock.svg face rendering) comes from librsvg-legacy,
# which sugar-toolkit-gtk3 selects (package/sugar-toolkit-gtk3/
# Config.in:14) -- covered by OLPC_ACTIVITY_DEPENDENCIES. convert is
# optional-absent (D11 §3 row 20).
SUGAR_ACTIVITY_CLOCK_VERSION = v22.1
SUGAR_ACTIVITY_CLOCK_SITE = https://github.com/sugarlabs/clock-activity.git
SUGAR_ACTIVITY_CLOCK_SITE_METHOD = git
SUGAR_ACTIVITY_CLOCK_LICENSE = Public Domain and GPL-3.0+
SUGAR_ACTIVITY_CLOCK_LICENSE_FILES = COPYING COPYING.GPLv3
SUGAR_ACTIVITY_CLOCK_DEPENDENCIES = $(OLPC_ACTIVITY_DEPENDENCIES) gstreamer1 gst1-plugins-base
SUGAR_ACTIVITY_CLOCK_INSTALL_TARGET_CMDS = $(OLPC_ACTIVITY_INSTALL_TARGET_CMDS)

$(eval $(generic-package))
