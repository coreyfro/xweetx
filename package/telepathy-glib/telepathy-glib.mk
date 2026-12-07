################################################################################
#
# telepathy-glib
#
################################################################################

# 0.18.x: the stable series when Sugar 0.96 was current (spring-summer 2012)
TELEPATHY_GLIB_VERSION = 0.18.2
TELEPATHY_GLIB_SITE = https://telepathy.freedesktop.org/releases/telepathy-glib
TELEPATHY_GLIB_SOURCE = telepathy-glib-$(TELEPATHY_GLIB_VERSION).tar.gz
TELEPATHY_GLIB_LICENSE = LGPL-2.1+
TELEPATHY_GLIB_LICENSE_FILES = COPYING
TELEPATHY_GLIB_INSTALL_STAGING = YES
# code generators: Python 2 and xsltproc on the build host
TELEPATHY_GLIB_DEPENDENCIES = host-pkgconf host-python2 host-libxslt libglib2 dbus dbus-glib
TELEPATHY_GLIB_CONF_ENV = PYTHON=$(HOST_DIR)/bin/python2 CFLAGS="$(OLPC_LEGACY_CFLAGS)"
TELEPATHY_GLIB_CONF_OPTS = --disable-vala-bindings --disable-gtk-doc --disable-Werror

# WP-18 step 2 (Instruction 9, decision (c)): the modern Sugar 3 track uses
# 0.24.2 -- the final release, which ships the TelepathyGLib typelib jarabe
# imports -- selected by BR2_PACKAGE_SUGAR3, with introspection on only then.
# Both tarball hashes are in telepathy-glib.hash; the classic and the systems'
# Instruction 8 builds keep 0.18.2 untouched. MC and Salut build against
# whichever version is selected; if they fail against 0.24.2, stop and report
# rather than patching them (they are not ours to change).
ifeq ($(BR2_PACKAGE_SUGAR3),y)
TELEPATHY_GLIB_VERSION = 0.24.2
TELEPATHY_GLIB_DEPENDENCIES += gobject-introspection
else
TELEPATHY_GLIB_CONF_OPTS += --disable-introspection
endif

$(eval $(autotools-package))
