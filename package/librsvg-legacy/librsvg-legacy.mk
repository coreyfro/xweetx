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
# Introspection off by default: the classic path only needs the SVG pixbuf loader.
# The modern Sugar track also needs the Rsvg 2.0 typelib -- sugar3/graphics/icon.py
# does an unguarded gi.require_version('Rsvg', '2.0') at import (first real-hardware
# boot, 2026-12-08; the QEMU probe only ran `import jarabe`, missing the chain).
# Gated on SUGAR3 so the frozen classic yardstick build stays byte-identical.
ifeq ($(BR2_PACKAGE_SUGAR3),y)
LIBRSVG_LEGACY_CONF_OPTS = --enable-introspection --disable-vala --disable-tools --enable-pixbuf-loader --disable-gtk-doc
LIBRSVG_LEGACY_DEPENDENCIES += gobject-introspection
else
LIBRSVG_LEGACY_CONF_OPTS = --disable-introspection --disable-vala --disable-tools --enable-pixbuf-loader --disable-gtk-doc
endif
LIBRSVG_LEGACY_INSTALL_STAGING = YES

# The SVG pixbuf loader: every Sugar icon is an SVG, and GTK's icon theme ignores .svg files unless gdk-pixbuf
# can load them ("Could not find the icon 'computer-xo'", QEMU 2026-11-15). Buildroot builds loaders.cache
# from the HOST's loaders, and the host can't load this 32-bit target module to query it, so add its entry
# by hand (from gdk-pixbuf-loader/io-svg.c fill_info; flags 6 = SCALABLE|THREADSAFE). At finalize, after
# gdk-pixbuf has written the cache; idempotent.
# pkg-config hands back gdk_pixbuf_moduledir with the staging sysroot already on it, so DESTDIR doubled it
# ("installs files in .../sysroot//home/..."): use the target paths.
define LIBRSVG_LEGACY_FIX_MODULEDIR
	$(SED) 's|^gdk_pixbuf_moduledir = .*|gdk_pixbuf_moduledir = /usr/lib/gdk-pixbuf-2.0/2.10.0/loaders|; s|^gdk_pixbuf_cache_file = .*|gdk_pixbuf_cache_file = /usr/lib/gdk-pixbuf-2.0/2.10.0/loaders.cache|' \
		$(@D)/Makefile $(@D)/gdk-pixbuf-loader/Makefile
endef
LIBRSVG_LEGACY_POST_CONFIGURE_HOOKS += LIBRSVG_LEGACY_FIX_MODULEDIR

LIBRSVG_LEGACY_LOADERS_CACHE = $(TARGET_DIR)/usr/lib/gdk-pixbuf-2.0/2.10.0/loaders.cache
define LIBRSVG_LEGACY_REGISTER_PIXBUF_LOADER
	grep -q 'libpixbufloader-svg.so' $(LIBRSVG_LEGACY_LOADERS_CACHE) || \
	printf '%s\n' \
		'"/usr/lib/gdk-pixbuf-2.0/2.10.0/loaders/libpixbufloader-svg.so"' \
		'"svg" 6 "gdk-pixbuf" "Scalable Vector Graphics" "LGPL"' \
		'"image/svg+xml" "image/svg" "image/svg-xml" "image/vnd.adobe.svg+xml" "text/xml-svg" "image/svg+xml-compressed" ""' \
		'"svg" "svgz" "svg.gz" ""' \
		'" <svg" "*    " 100' \
		'" <!DOCTYPE svg" "*             " 100' \
		'' >> $(LIBRSVG_LEGACY_LOADERS_CACHE)
endef
LIBRSVG_LEGACY_TARGET_FINALIZE_HOOKS += LIBRSVG_LEGACY_REGISTER_PIXBUF_LOADER

$(eval $(autotools-package))
