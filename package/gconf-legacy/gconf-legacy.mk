################################################################################
#
# gconf
#
################################################################################

GCONF_LEGACY_VERSION = 3.2.6
GCONF_LEGACY_SOURCE = GConf-$(GCONF_LEGACY_VERSION).tar.xz
GCONF_LEGACY_SITE = http://ftp.gnome.org/pub/gnome/sources/GConf/3.2
# sugar 0.96.3's configure pkg-checks gconf-2.0; headers/.pc must be staged.
GCONF_LEGACY_INSTALL_STAGING = YES
GCONF_LEGACY_CONF_OPTS = --disable-orbit
# 2009-2014 era C code vs GCC 14 (Buildroot 2026 toolchain): see OLPC_LEGACY_CFLAGS in package/olpc-python2.mk
GCONF_LEGACY_CONF_ENV = CFLAGS="$(OLPC_LEGACY_CFLAGS)"
GCONF_LEGACY_DEPENDENCIES = dbus dbus-glib libglib2 libxml2 \
	host-intltool $(TARGET_NLS_DEPENDENCIES)
GCONF_LEGACY_LICENSE = LGPL-2.0+
GCONF_LEGACY_LICENSE_FILES = COPYING

ifeq ($(BR2_PACKAGE_GOBJECT_INTROSPECTION),y)
GCONF_LEGACY_CONF_OPTS += --enable-introspection
GCONF_LEGACY_DEPENDENCIES += gobject-introspection
else
GCONF_LEGACY_CONF_OPTS += --disable-introspection
endif

$(eval $(autotools-package))
