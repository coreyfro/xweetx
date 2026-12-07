################################################################################
#
# libwnck3 — window list library, GTK 3 (meson)
#
################################################################################

# WP-18 step 2. Not in buildroot upstream; first external recipe of the
# modern track. Meson package; introspection on (default, made explicit) so
# the Wnck-3.0 typelib is built — that is what the QEMU check imports.
# startup_notification defaults to auto and stays disabled here (nothing in
# the dependency set pulls it in; metacity gets it separately).
LIBWNCK3_VERSION = 43.0
LIBWNCK3_SITE = https://download.gnome.org/sources/libwnck/43
LIBWNCK3_SOURCE = libwnck-43.0.tar.xz
LIBWNCK3_LICENSE = LGPL-2.1+
LIBWNCK3_LICENSE_FILES = COPYING
LIBWNCK3_DEPENDENCIES = host-pkgconf libgtk3 gobject-introspection
LIBWNCK3_CONF_OPTS = -Dintrospection=enabled

$(eval $(meson-package))
