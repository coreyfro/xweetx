################################################################################
#
# metacity
#
################################################################################

METACITY_VERSION = 2.34.13
METACITY_SITE = https://download.gnome.org/sources/metacity/2.34
METACITY_SOURCE = metacity-$(METACITY_VERSION).tar.xz
METACITY_LICENSE = GPL-2.0+
METACITY_LICENSE_FILES = COPYING
METACITY_DEPENDENCIES = libgtk2 libglib2 gsettings-desktop-schemas host-intltool host-gdk-pixbuf \
	xlib_libX11 xlib_libXcursor xlib_libXrender
# zenity (configure insists on finding it) only shows metacity's own dialogs ("not responding", errors);
# none ships here, so those dialogs just don't appear. gdk-pixbuf-csource runs at build time.
METACITY_CONF_ENV = CFLAGS="$(OLPC_LEGACY_CFLAGS)" ZENITY=/usr/bin/zenity \
	GDK_PIXBUF_CSOURCE=$(HOST_DIR)/bin/gdk-pixbuf-csource
METACITY_CONF_OPTS = --disable-compositor --disable-sm --disable-canberra --disable-startup-notification \
	--disable-xinerama --disable-schemas-compile --disable-nls

$(eval $(autotools-package))
