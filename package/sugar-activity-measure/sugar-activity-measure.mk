################################################################################
#
# sugar-activity-measure
#
################################################################################

# D23 (TASKS row D23; D11 report §4 Tier 1; architect A-85 Q1/Q2 + A-87):
# the v0.3 Tier-1 activity wave. Same shape as the WP-12 reference recipes
# (package/olpc-sugar-activity.mk): git fetch from the sugarlabs tag,
# installed by olpc-install-activity.sh. Pinned ref = the latest tag at
# writing: v103 = 2788130 (2020-02-13 16:06:54 +1100). D11 measured master
# (2026-06); the tag tree was re-audited here (0 py2-marker files, exec =
# sugar-activity3, D6 conformance PASS -- workshop/reports/
# d23-v03a-tier1-recipes-2026-12-17.md §3).
# Microphone capture via Gst (audiograb.py) <- gstreamer1 +
# plugins-base; the ALSA sink/source plugins ride the v02chat
# fragment (BR2_PACKAGE_GST1_PLUGINS_BASE_PLUGIN_ALSA). Needs mic
# hardware -- fine on the XO-1 (internal mic).
SUGAR_ACTIVITY_MEASURE_VERSION = v103
SUGAR_ACTIVITY_MEASURE_SITE = https://github.com/sugarlabs/Measure.git
SUGAR_ACTIVITY_MEASURE_SITE_METHOD = git
SUGAR_ACTIVITY_MEASURE_LICENSE = GPL-2.0+
SUGAR_ACTIVITY_MEASURE_LICENSE_FILES = COPYING
SUGAR_ACTIVITY_MEASURE_DEPENDENCIES = $(OLPC_ACTIVITY_DEPENDENCIES) gstreamer1 gst1-plugins-base
SUGAR_ACTIVITY_MEASURE_INSTALL_TARGET_CMDS = $(OLPC_ACTIVITY_INSTALL_TARGET_CMDS)

$(eval $(generic-package))
