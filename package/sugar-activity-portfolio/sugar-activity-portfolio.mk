################################################################################
#
# sugar-activity-portfolio
#
################################################################################

# D23 (TASKS row D23; D11 report §4 Tier 1; architect A-85 Q1/Q2 + A-87):
# the v0.3 Tier-1 activity wave. Same shape as the WP-12 reference recipes
# (package/olpc-sugar-activity.mk): git fetch from the sugarlabs tag,
# installed by olpc-install-activity.sh. Pinned ref = the latest tag at
# writing: v52 = 97fb543 (2020-02-11 01:05:24 +0100). D11 measured master
# (2026-06); the tag tree was re-audited here (0 py2-marker files, exec =
# sugar-activity3, D6 conformance PASS -- workshop/reports/
# d23-v03a-tier1-recipes-2026-12-17.md §3).
# Gst media playback <- gstreamer1 + plugins-base; PangoCairo via
# pycairo (v02 base). aplay/arecord/convert are optional helpers
# (aplay.py/arecord.py wrappers; D11 §3 row 15).
SUGAR_ACTIVITY_PORTFOLIO_VERSION = v52
SUGAR_ACTIVITY_PORTFOLIO_SITE = https://github.com/sugarlabs/portfolio-activity.git
SUGAR_ACTIVITY_PORTFOLIO_SITE_METHOD = git
SUGAR_ACTIVITY_PORTFOLIO_LICENSE = GPL-3.0+, MIT, LGPL-2.1+ and GPL-2.0+
SUGAR_ACTIVITY_PORTFOLIO_LICENSE_FILES = COPYING COPYING.GPLv2 COPYING.LGPLv2.1 COPYING.MIT
SUGAR_ACTIVITY_PORTFOLIO_DEPENDENCIES = $(OLPC_ACTIVITY_DEPENDENCIES) gstreamer1 gst1-plugins-base
SUGAR_ACTIVITY_PORTFOLIO_INSTALL_TARGET_CMDS = $(OLPC_ACTIVITY_INSTALL_TARGET_CMDS)

$(eval $(generic-package))
