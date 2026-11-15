################################################################################
#
# metacity-legacy
#
################################################################################

METACITY_LEGACY_VERSION = 2.34.13
METACITY_LEGACY_SITE = https://download.gnome.org/sources/metacity/2.34
METACITY_LEGACY_SOURCE = metacity-$(METACITY_LEGACY_VERSION).tar.xz
METACITY_LEGACY_LICENSE = GPL-2.0+
METACITY_LEGACY_LICENSE_FILES = COPYING
METACITY_LEGACY_DEPENDENCIES = libgtk2 libglib2 gsettings-desktop-schemas host-intltool host-gdk-pixbuf \
	xlib_libX11 xlib_libXcursor xlib_libXrender
# zenity (configure insists on finding it) only shows metacity's own dialogs ("not responding", errors);
# none ships here, so those dialogs just don't appear. gdk-pixbuf-csource runs at build time.
# configure adds -ansi for GCC, and under strict C90 musl's <math.h> hides M_PI (ui/theme.c): ask for GNU names.
METACITY_LEGACY_CONF_ENV = CFLAGS="$(OLPC_LEGACY_CFLAGS) -D_GNU_SOURCE" ZENITY=/usr/bin/zenity \
	GDK_PIXBUF_CSOURCE=$(HOST_DIR)/bin/gdk-pixbuf-csource
METACITY_LEGACY_CONF_OPTS = --disable-compositor --disable-sm --disable-canberra --disable-startup-notification \
	--disable-xinerama --disable-schemas-compile --disable-nls --disable-themes-documentation

# Buildroot compiles GSettings schemas from STAGING at target-finalize (libglib2.mk); without a staging
# install org.gnome.metacity is missing and metacity aborts at start ("schema ... is not installed").
METACITY_LEGACY_INSTALL_STAGING = YES

$(eval $(autotools-package))
