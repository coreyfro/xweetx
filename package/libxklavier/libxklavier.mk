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
LIBXKLAVIER_DEPENDENCIES = host-pkgconf libglib2 libxml2 xlib_libX11 xlib_libxkbfile xlib_libXi \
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

# libxklavier's configure hard-requires a pkg-config "iso-codes" entry (it only
# reads --variable=prefix from it; without it, AC_MSG_ERROR). Buildroot has no
# iso-codes package, and no available release carries the flat XML this
# library's runtime reader expects (ISO_CODES_PREFIX/share/xml/iso-codes/
# iso_3166.xml + iso_639.xml): 3.79, the last 3.x, and 4.x ship JSON only
# (verified from the tarballs, 2026-12-08). Sugar 0.122 never calls the
# reader's functions anyway - xkl_get_country_name/xkl_get_language_name have
# zero callers in the sugar source, and jarabe/model/keyboard.py uses only
# Xkl.Engine and Xkl.ConfigRec - and the reader degrades gracefully without
# the files (g_warning, NULL names). So the data is not needed on the XO:
# provide the minimal .pc the configure check wants instead of a data package.
# (Instruction 20 item 2: recipe dependency fix. If country/language names
# are ever wanted, the reader needs patching to the JSON format, or old 3.x
# XML vendored - an architect decision, not a recipe tweak.)
define LIBXKLAVIER_STUB_ISO_CODES_PC
	mkdir -p $(STAGING_DIR)/usr/lib/pkgconfig
	printf 'Name: iso-codes\nDescription: stub: prefix for the libxklavier configure check; no iso-codes data installed\nVersion: 0\nprefix=/usr\n' > $(STAGING_DIR)/usr/lib/pkgconfig/iso-codes.pc
endef
LIBXKLAVIER_PRE_CONFIGURE_HOOKS += LIBXKLAVIER_STUB_ISO_CODES_PC

# configure asks pkg-config for the iso-codes prefix, and Buildroot's pkg-config may hand it back with the
# staging sysroot on it (as with gdk-pixbuf, librsvg-legacy.mk): the XO reads /usr/share/xml/iso-codes.
define LIBXKLAVIER_FIX_ISO_CODES_PREFIX
	$(SED) 's|^#define ISO_CODES_PREFIX .*|#define ISO_CODES_PREFIX "/usr"|' $(@D)/config.h
endef
LIBXKLAVIER_POST_CONFIGURE_HOOKS += LIBXKLAVIER_FIX_ISO_CODES_PREFIX

$(eval $(autotools-package))
