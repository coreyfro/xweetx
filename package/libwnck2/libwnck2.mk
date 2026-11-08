################################################################################
#
# libwnck2
#
################################################################################

LIBWNCK2_VERSION = 2.30.7
LIBWNCK2_SITE = https://download.gnome.org/sources/libwnck/2.30
LIBWNCK2_SOURCE = libwnck-2.30.7.tar.xz
LIBWNCK2_DEPENDENCIES = libgtk2 xlib_libX11 host-intltool
LIBWNCK2_CONF_ENV = CFLAGS="$(OLPC_LEGACY_CFLAGS)"
LIBWNCK2_CONF_OPTS = --disable-startup-notification --disable-introspection --disable-gtk-doc
LIBWNCK2_INSTALL_STAGING = YES

$(eval $(autotools-package))
