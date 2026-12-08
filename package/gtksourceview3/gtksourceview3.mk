################################################################################
#
# gtksourceview3
#
################################################################################

GTKSOURCEVIEW3_VERSION_MAJOR = 3.24
GTKSOURCEVIEW3_VERSION = $(GTKSOURCEVIEW3_VERSION_MAJOR).11
GTKSOURCEVIEW3_SOURCE = gtksourceview-$(GTKSOURCEVIEW3_VERSION).tar.xz
GTKSOURCEVIEW3_SITE = https://download.gnome.org/sources/gtksourceview/$(GTKSOURCEVIEW3_VERSION_MAJOR)
GTKSOURCEVIEW3_LICENSE = LGPL-2.1+
GTKSOURCEVIEW3_LICENSE_FILES = COPYING
GTKSOURCEVIEW3_INSTALL_STAGING = YES
GTKSOURCEVIEW3_DEPENDENCIES = host-pkgconf libglib2 libgtk3 libxml2 $(TARGET_NLS_DEPENDENCIES)
GTKSOURCEVIEW3_CONF_OPTS = --disable-glade-catalog --disable-gtk-doc --disable-vala \
	--disable-installed-tests --disable-Werror

ifeq ($(BR2_PACKAGE_GOBJECT_INTROSPECTION),y)
GTKSOURCEVIEW3_CONF_OPTS += --enable-introspection=yes
GTKSOURCEVIEW3_DEPENDENCIES += gobject-introspection
else
GTKSOURCEVIEW3_CONF_OPTS += --enable-introspection=no
endif

$(eval $(autotools-package))
