################################################################################
#
# libxklavier
#
################################################################################

LIBXKLAVIER_VERSION = 5.4
LIBXKLAVIER_SOURCE = libxklavier-$(LIBXKLAVIER_VERSION).tar.bz2
LIBXKLAVIER_SITE = https://people.freedesktop.org/~svu
LIBXKLAVIER_LICENSE = LGPL-2.0+
LIBXKLAVIER_LICENSE_FILES = COPYING.LIB
LIBXKLAVIER_INSTALL_STAGING = YES
LIBXKLAVIER_DEPENDENCIES = host-pkgconf libglib2 libxml2 xlib_libX11 xlib_libxkbfile xlib_libXi iso-codes \
	$(TARGET_NLS_DEPENDENCIES)
# The XKB data and xkbcomp are the X server's own (xkeyboard-config, xapp_xkbcomp); give their target
# paths, or configure takes them from the build host. The xmodmap backend is unused on the XO.
LIBXKLAVIER_CONF_OPTS = --disable-gtk-doc --disable-vala --enable-xkb-support --disable-xmodmap-support \
	--with-xkb-base=/usr/share/X11/xkb --with-xkb-bin-base=/usr/bin

ifeq ($(BR2_PACKAGE_GOBJECT_INTROSPECTION),y)
LIBXKLAVIER_CONF_OPTS += --enable-introspection=yes
LIBXKLAVIER_DEPENDENCIES += gobject-introspection
else
LIBXKLAVIER_CONF_OPTS += --enable-introspection=no
endif

# configure asks pkg-config for the iso-codes prefix, and Buildroot's pkg-config may hand it back with the
# staging sysroot on it (as with gdk-pixbuf, librsvg-legacy.mk): the XO reads /usr/share/xml/iso-codes.
define LIBXKLAVIER_FIX_ISO_CODES_PREFIX
	$(SED) 's|^#define ISO_CODES_PREFIX .*|#define ISO_CODES_PREFIX "/usr"|' $(@D)/config.h
endef
LIBXKLAVIER_POST_CONFIGURE_HOOKS += LIBXKLAVIER_FIX_ISO_CODES_PREFIX

$(eval $(autotools-package))
