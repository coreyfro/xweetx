################################################################################
#
# sugar-activity-speak
#
################################################################################

# D23 (TASKS row D23; D11 report §4 Tier 1; architect A-85 Q1/Q2 + A-87):
# the v0.3 Tier-1 activity wave. Same shape as the WP-12 reference recipes
# (package/olpc-sugar-activity.mk): git fetch from the sugarlabs tag,
# installed by olpc-install-activity.sh. Pinned ref = the latest tag at
# writing: v59 = d804dcb (2020-02-21 17:39:21 +1100). D11 measured master
# (2026-06); the tag tree was re-audited here (0 py2-marker files, exec =
# sugar-activity3, D6 conformance PASS -- workshop/reports/
# d23-v03a-tier1-recipes-2026-12-17.md §3).
# A-85 Q2 (D11 answers): Speak CORE-ONLY. The upstream tree carries the
# optional AIML chatterbot brains in bot/ (17 MB: alice.brn 6.6 M, alice/
# 5.6 M, alisochka.* 3.8 M, sara.* ~0.5 M). The install step removes bot/
# before copying (see SUGAR_ACTIVITY_SPEAK_INSTALL_TARGET_CMDS below), so
# the shipped bundle is the TTS face (~2 MB tree) and nothing else.
# Residual, recorded for the architect (report d23 §4): activity.py keeps
# the robot-mode toolbar button and brain.BOTS still names the removed
# brains; selecting one makes brain.load() fail on the missing file -- an
# in-process error in the activity's own process, the TTS face keeps
# running. Options if the architect wants robot mode live: ship the two
# small brains (sara.brn + alisochka.brn, 2.3 MB) or patch the UI to hide
# the mode (a Sugar-source change -- rule 12). Not decided here.
# Core imports covered by the deps below: espeak/espeak-ng binaries
# (BR2_PACKAGE_ESPEAK_NG, already in the v02 line, B2 'a voice for
# Memorize and Speak'), Gst (gstreamer1 + plugins-base, turtleart
# precedent), dbus (BR2_PACKAGE_PYTHON3_DBUS, v02 base), the aiml/ engine
# (220 K, vendored in-tree, kept -- brain.py imports it at top level).
SUGAR_ACTIVITY_SPEAK_VERSION = v59
SUGAR_ACTIVITY_SPEAK_SITE = https://github.com/sugarlabs/speak.git
SUGAR_ACTIVITY_SPEAK_SITE_METHOD = git
SUGAR_ACTIVITY_SPEAK_LICENSE = GPL-3.0+
SUGAR_ACTIVITY_SPEAK_LICENSE_FILES = COPYING
SUGAR_ACTIVITY_SPEAK_DEPENDENCIES = $(OLPC_ACTIVITY_DEPENDENCIES) espeak-ng gstreamer1 gst1-plugins-base
define SUGAR_ACTIVITY_SPEAK_INSTALL_TARGET_CMDS
	rm -rf $(@D)/bot
	$(OLPC_ACTIVITY_INSTALL_TARGET_CMDS)
endef

$(eval $(generic-package))
