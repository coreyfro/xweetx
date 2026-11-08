################################################################################
#
# librsvg-legacy
#
################################################################################

LIBRSVG_LEGACY_VERSION = 2.40.21
LIBRSVG_LEGACY_SITE = https://download.gnome.org/sources/librsvg/2.40
LIBRSVG_LEGACY_SOURCE = librsvg-2.40.21.tar.xz
LIBRSVG_LEGACY_DEPENDENCIES = libglib2 gdk-pixbuf cairo pango libxml2 libcroco-legacy
LIBRSVG_LEGACY_CONF_ENV = CFLAGS="$(OLPC_LEGACY_CFLAGS)"
LIBRSVG_LEGACY_CONF_OPTS = --disable-introspection --disable-vala --disable-tools --disable-pixbuf-loader --disable-gtk-doc
LIBRSVG_LEGACY_INSTALL_STAGING = YES

$(eval $(autotools-package))
