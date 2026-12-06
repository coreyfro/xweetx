################################################################################
#
# telepathy-glib
#
################################################################################

# 0.18.x: the stable series when Sugar 0.96 was current (spring-summer 2012)
TELEPATHY_GLIB_VERSION = 0.18.2
TELEPATHY_GLIB_SITE = https://telepathy.freedesktop.org/releases/telepathy-glib
TELEPATHY_GLIB_LICENSE = LGPL-2.1+
TELEPATHY_GLIB_LICENSE_FILES = COPYING
TELEPATHY_GLIB_INSTALL_STAGING = YES
# code generators: Python 2 and xsltproc on the build host
TELEPATHY_GLIB_DEPENDENCIES = host-pkgconf host-python2 host-libxslt libglib2 dbus dbus-glib
TELEPATHY_GLIB_CONF_ENV = PYTHON=$(HOST_DIR)/bin/python2 CFLAGS="$(OLPC_LEGACY_CFLAGS)"
TELEPATHY_GLIB_CONF_OPTS = --disable-introspection --disable-vala-bindings --disable-gtk-doc --disable-Werror

$(eval $(autotools-package))
