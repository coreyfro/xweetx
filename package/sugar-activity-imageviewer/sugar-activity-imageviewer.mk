################################################################################
#
# sugar-activity-imageviewer
#
################################################################################

# D23 (TASKS row D23; D11 report §4 Tier 1; architect A-85 Q1/Q2 + A-87):
# the v0.3 Tier-1 activity wave. Same shape as the WP-12 reference recipes
# (package/olpc-sugar-activity.mk): git fetch from the sugarlabs tag,
# installed by olpc-install-activity.sh. Pinned ref = the latest tag at
# writing: v65 = fcd919b (2019-09-18 14:22:16 +1000). D11 measured master
# (2026-06); the tag tree was re-audited here (0 py2-marker files, exec =
# sugar-activity3, D6 conformance PASS -- workshop/reports/
# d23-v03a-tier1-recipes-2026-12-17.md §3).
# Baseline deps only. Notes: activity.info name is 'Image Viewer' (a
# space) -- olpc-install-activity.sh strips spaces, so the bundle lands
# as ImageViewer.activity. SugarGestures-1.0 (collabwrapper.py) ships
# with sugar-toolkit-gtk3 (src/sugar3/event-controller/, verified in the
# built v02chat target tree), covered by OLPC_ACTIVITY_DEPENDENCIES.
# TelepathyGLib rides the v02 telepathy stack, as for Calculate.
SUGAR_ACTIVITY_IMAGEVIEWER_VERSION = v65
SUGAR_ACTIVITY_IMAGEVIEWER_SITE = https://github.com/sugarlabs/imageviewer-activity.git
SUGAR_ACTIVITY_IMAGEVIEWER_SITE_METHOD = git
SUGAR_ACTIVITY_IMAGEVIEWER_LICENSE = GPL-2.0+ and GPL-3.0+
SUGAR_ACTIVITY_IMAGEVIEWER_LICENSE_FILES = COPYING COPYING.GPLv3
SUGAR_ACTIVITY_IMAGEVIEWER_DEPENDENCIES = $(OLPC_ACTIVITY_DEPENDENCIES)
SUGAR_ACTIVITY_IMAGEVIEWER_INSTALL_TARGET_CMDS = $(OLPC_ACTIVITY_INSTALL_TARGET_CMDS)

$(eval $(generic-package))
