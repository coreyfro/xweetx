################################################################################
#
# sugar-activity-record
#
################################################################################

# D23 (TASKS row D23; D11 report §4 Tier 1; architect A-85 Q1/Q2 + A-87):
# the v0.3 Tier-1 activity wave. Same shape as the WP-12 reference recipes
# (package/olpc-sugar-activity.mk): git fetch from the sugarlabs tag,
# installed by olpc-install-activity.sh. Pinned ref = the latest tag at
# writing: v201 = 0eb3684 (2020-02-08 09:07:31 +1100). D11 measured master
# (2026-06); the tag tree was re-audited here (0 py2-marker files, exec =
# sugar-activity3, D6 conformance PASS -- workshop/reports/
# d23-v03a-tier1-recipes-2026-12-17.md §3).
# Gst capture pipelines (glive/gplay/recordtube) <- gstreamer1 +
# plugins-base (the ALSA/OGG/VORBIS plugin lines ride the v02chat
# fragment). aplay/convert are optional-absent helpers (D11 §3 row 11).
SUGAR_ACTIVITY_RECORD_VERSION = v201
SUGAR_ACTIVITY_RECORD_SITE = https://github.com/sugarlabs/record-activity.git
SUGAR_ACTIVITY_RECORD_SITE_METHOD = git
SUGAR_ACTIVITY_RECORD_LICENSE = MIT and GPL-2.0+
SUGAR_ACTIVITY_RECORD_LICENSE_FILES = COPYING COPYING.GPLv2
SUGAR_ACTIVITY_RECORD_DEPENDENCIES = $(OLPC_ACTIVITY_DEPENDENCIES) gstreamer1 gst1-plugins-base
SUGAR_ACTIVITY_RECORD_INSTALL_TARGET_CMDS = $(OLPC_ACTIVITY_INSTALL_TARGET_CMDS)

$(eval $(generic-package))
