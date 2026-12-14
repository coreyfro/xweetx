################################################################################
#
# telepathy-gabble
#
################################################################################

# Instruction 43 B6 (approved 2026-12-13): the collaboration stack for Chat. Gabble is the
# XMPP connection manager Mission Control activates; with tp-glib + MC 5 + AccountManager +
# salut (link-local) already in v02, this completes the four-layer stack sugar3's telepathy.py
# speaks to. Chat itself stays the owner's to install (A-31: activities are content).
#
# BUILD SHAPE -- one recipe, bundled Wocky. The 18:05 scoping entry planned a separate
# telepathy-wocky package fetched from gitlab, but the release tarball SHIPS the wocky
# submodule (lib/ext/wocky, 335 files, configure pre-generated) and upstream defaults to
# building it (--enable-submodules defaults to yes; --disable-submodules is the opt-out).
# Bundled is the era-exact pairing, needs no gitlab fetch and no AUTORECONF, and keeps the
# recipe surface small. FALLBACK if this path fails twice (Rule 7): system wocky from the
# pinned git commit ff317a2783058e8e90fac21bd8ba18359c5401f9 (refs/heads/gabble-0.16 on
# gitlab.freedesktop.org, verified reachable from smarty 2026-12-13) + --disable-submodules.
#
# Deps (configure.ac PKG_CHECK_MODULES): glib (tree 2.86 -- configure.ac pins
# GLIB_VERSION_MAX_ALLOWED=2.30, keeping the 2013 code on old APIs), gmodule >= 2.30,
# dbus-1 >= 1.1.0 + dbus-glib >= 0.82 (via telepathy-glib), telepathy-glib >= 0.18
# (tree: 0.18.2), wocky (bundled, via its generated wocky-uninstalled.pc). libsoup-2.4 and
# libnice are OPTIONAL configure deps -- not selected here; configure skips those paths
# without them. AM_PATH_PYTHON(2.5): host python2, exactly like salut (the 271 .py files in
# the tarball are 2013-era; host-python2 keeps them on the interpreter they were written for).
#
# CONF_OPTS rationale (attempt 1, 2026-12-13):
#   --disable-fatal-criticals    default is ON (fatal_criticals=yes in configure.ac): a critical
#                                warning would ABORT gabble at runtime. Against glib 2.86 with
#                                2013-era code that is a guaranteed crash loop; salut needed
#                                patch 0002 for the same hazard -- here configure covers it.
#   --disable-channel-type-call  voice/video call channel type; deps outside the tree, Chat is text.
#   --disable-plugins            gabble plugin API; nobody uses it (A-31).
#   --disable-coding-style-checks  style tooling not in the tree (salut precedent).
#   --disable-gtk-doc               gtk-doc not in the tree (salut precedent).
#   --disable-installed-tests       tests do not ship in the image.
#   (submodules left at the default yes; --with-ca-certificates left at default -- v02 ships
#    ca-certificates, revisit on the retry path if TLS discovery needs an explicit path.)
# CFLAGS: OLPC_LEGACY_CFLAGS demotes the GCC-14 hard errors for 2013-era C (olpc-python2.mk).

TELEPATHY_GABBLE_VERSION = 0.16.7
TELEPATHY_GABBLE_SITE = https://telepathy.freedesktop.org/releases/telepathy-gabble
TELEPATHY_GABBLE_LICENSE = LGPL-2.1+
TELEPATHY_GABBLE_LICENSE_FILES = COPYING
TELEPATHY_GABBLE_DEPENDENCIES = host-pkgconf host-python2 telepathy-glib dbus-glib \
	libxml2 sqlite gnutls
TELEPATHY_GABBLE_CONF_ENV = PYTHON=$(HOST_DIR)/bin/python2 CFLAGS="$(OLPC_LEGACY_CFLAGS)"
TELEPATHY_GABBLE_CONF_OPTS = --disable-fatal-criticals --disable-channel-type-call \
	--disable-plugins --disable-coding-style-checks --disable-gtk-doc \
	--disable-installed-tests

$(eval $(autotools-package))