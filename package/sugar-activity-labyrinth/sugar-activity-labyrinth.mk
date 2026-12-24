################################################################################
#
# sugar-activity-labyrinth
#
################################################################################

# D37 (TASKS row D37; D11 report §4 Tier 2; architect A-109): the v0.3
# Tier-2 activity wave, first packaged member. Same shape as the WP-12
# reference recipes (package/olpc-sugar-activity.mk): git fetch, installed
# by olpc-install-activity.sh.
#
# PINNED REF: labyrinth-activity has ZERO upstream tags (ls-remote count 0,
# 2026-12-18), so the tag convention of the other activity recipes cannot
# apply -- this recipe pins the master commit instead: d8ce4dd
# ("Fix RGB in RGBA conditional statement gtk_to_cairo method", 2020-01-06),
# full SHA verified with git rev-parse on 2026-12-18:
# d8ce4dd4b2b1c57c14cff8583bcd6dc6d58d8133 -- which is what D11 measured.
# Deviation from the tag convention documented
# here and in workshop/reports/d37-v03b-tier2-recipes-2026-12-18.md.
#
# Unlike the Tier-1 wave (D23: recipe-only, clean tag trees), the pinned tree
# is a genuine py2 core (D11 F5: 13 py2-marker files) -- but already on the
# sugar3 + GI3 API, so the port is mechanical. Patch 0001 in this directory
# (auto-applied) carries it: print statements, except-comma, has_key,
# basestring, the never-imported string.join (broken even on py2), sha ->
# hashlib.sha1, reduce import, file() -> open(), the cStringIO -> io.BytesIO
# tarball layer, the dead "from gi.repository import GConf" imports (the name
# is unused and the image ships no GConf-2.0.typelib), and the activity.info
# exec line sugar-activity -> sugar-activity3 (the py2 launcher in the image
# is dead; D11 F4). Verified: fresh clone + patch applies (git am and
# patch -p1 --dry-run), python3 -m compileall clean over src/ + port/ + the
# root modules, D6 conformance PASS (tools/test-activity-conformance.py,
# selftest ALL PASS + 1 bundle pass), py2-marker re-scan empty.
#
# Runtime deps: every GI namespace it imports (Gtk, Gdk, Pango, GObject,
# GdkPixbuf, PangoCairo, Gio) is in the v02 base image; cairo <- pycairo
# (already enabled twice in the inherited v02chat body); no external binaries
# (the D11 "convert optional" note does not reproduce on this tree -- no
# subprocess/convert/os.system anywhere in it). No new fragment symbols beyond
# BR2_PACKAGE_SUGAR_ACTIVITY_LABYRINTH=y.
#
# NOT runtime-verified yet: the card lane is frozen (A-96) and the v03b build
# is gated on the N27 space recovery -- first boot/launch check belongs to the
# v03b build row (scratch flavour; see board/common/sugar-v03b.fragment).
SUGAR_ACTIVITY_LABYRINTH_VERSION = d8ce4dd4b2b1c57c14cff8583bcd6dc6d58d8133
SUGAR_ACTIVITY_LABYRINTH_SITE = https://github.com/sugarlabs/labyrinth-activity.git
SUGAR_ACTIVITY_LABYRINTH_SITE_METHOD = git
SUGAR_ACTIVITY_LABYRINTH_LICENSE = GPL-2.0+
SUGAR_ACTIVITY_LABYRINTH_LICENSE_FILES = COPYING
SUGAR_ACTIVITY_LABYRINTH_DEPENDENCIES = $(OLPC_ACTIVITY_DEPENDENCIES)
SUGAR_ACTIVITY_LABYRINTH_INSTALL_TARGET_CMDS = $(OLPC_ACTIVITY_INSTALL_TARGET_CMDS)

$(eval $(generic-package))
