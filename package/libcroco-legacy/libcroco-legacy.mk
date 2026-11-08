################################################################################
#
# libcroco-legacy
#
################################################################################

LIBCROCO_LEGACY_VERSION = 0.6.13
LIBCROCO_LEGACY_SITE = https://download.gnome.org/sources/libcroco/0.6
LIBCROCO_LEGACY_SOURCE = libcroco-0.6.13.tar.xz
LIBCROCO_LEGACY_DEPENDENCIES = libglib2 libxml2
LIBCROCO_LEGACY_CONF_ENV = CFLAGS="$(OLPC_LEGACY_CFLAGS)"
LIBCROCO_LEGACY_CONF_OPTS = --disable-gtk-doc
LIBCROCO_LEGACY_INSTALL_STAGING = YES

$(eval $(autotools-package))
