################################################################################
#
# metacity-gtk3 — GTK 3 window manager
#
################################################################################

# WP-18 step 2. Named metacity-gtk3 (symbol BR2_PACKAGE_METACITY_GTK3), not
# metacity: buildroot removed the old GTK2 metacity and keeps
# BR2_PACKAGE_METACITY only as a Config.in.legacy shim that selects
# BR2_LEGACY and aborts the build ("metacity has been removed, as libgtk2
# has been removed as well").
# Release tarball from download.gnome.org, so it ships a generated configure:
# no AUTORECONF needed. configure.ac PC modules:
# gtk+-3.0 gio-2.0 pango gsettings-desktop-schemas
# libstartup-notification-1.0 xcomposite xfixes xrender xdamage xres xpresent
# — all mapped to buildroot packages below. No OpenGL references (checked).
# --disable-canberra: event sounds are not wanted on the XO-1 and save the
# libcanberra dependency; --disable-sm: the Sugar shell does its own session
# handling; --disable-static: nothing links against libmetacity here.
METACITY_GTK3_VERSION = 3.58.0
METACITY_GTK3_SITE = https://download.gnome.org/sources/metacity/3.58
METACITY_GTK3_SOURCE = metacity-3.58.0.tar.xz
METACITY_GTK3_LICENSE = GPL-2.0+
METACITY_GTK3_LICENSE_FILES = COPYING
METACITY_GTK3_DEPENDENCIES = host-pkgconf libgtk3 gsettings-desktop-schemas \
	startup-notification \
	xlib_libXcomposite xlib_libXfixes xlib_libXrender xlib_libXdamage \
	xlib_libXres xlib_libXpresent
METACITY_GTK3_CONF_OPTS = --disable-canberra --disable-sm --disable-static

$(eval $(autotools-package))
