################################################################################
#
# sugar-toolkit-gtk3 — Sugar toolkit (sugar3), GTK 3 / Python 3
#
################################################################################

# WP-18 step 2. Same source scheme as sugar3 (see its header): GitHub tag
# archive v0.122, AUTORECONF + intltoolize hook (configure.ac has
# IT_PROG_INTLTOOL and GOBJECT_INTROSPECTION_REQUIRE([1.30.0])).
# EXT modules from configure.ac: gtk+-3.0 gdk-3.0 gdk-pixbuf-2.0 sm ice alsa
# librsvg-2.0 xfixes xi x11 — the X11/gdk bits come in via libgtk3; sm, ice,
# alsa, librsvg, xfixes and xi are listed explicitly. All eleven .pc files
# are present in staging (verified 2026-12-07), so PKG_CHECK_MODULES passes.
#
# 0001-unistd-include.patch: sugar-fatattr.c calls close() without including
#   <unistd.h>. GCC 14+ (buildroot 2026.02) treats implicit function
#   declarations as hard errors; the include is added explicitly.
# 0006-network-import-SimpleHTTPRequestHandler-from-http-server.patch: A-37
#   fix 1 (2026-12-13) -- `from http.server import SimpleHTTPServer` (py2 name)
#   is an ImportError on Python 3, killing `import sugar3.network` at startup:
#   Read's launch failure on the v0.2 card. Import the class directly.
SUGAR_TOOLKIT_GTK3_VERSION = 0.122
SUGAR_TOOLKIT_GTK3_SITE = https://github.com/sugarlabs/sugar-toolkit-gtk3/archive/refs/tags
SUGAR_TOOLKIT_GTK3_SOURCE = v0.122.tar.gz
SUGAR_TOOLKIT_GTK3_LICENSE = LGPL-2.1+
SUGAR_TOOLKIT_GTK3_LICENSE_FILES = COPYING
SUGAR_TOOLKIT_GTK3_DEPENDENCIES = host-pkgconf libgtk3 python3 python-gobject \
	gobject-introspection alsa-lib librsvg-legacy host-intltool \
	xlib_libSM xlib_libICE xlib_libXfixes xlib_libXi
SUGAR_TOOLKIT_GTK3_CONF_ENV = $(OLPC_PY3_AUTOTOOLS_CONF_ENV)
SUGAR_TOOLKIT_GTK3_AUTORECONF = YES
SUGAR_TOOLKIT_GTK3_AUTOPOINT = YES

define SUGAR_TOOLKIT_GTK3_INTLTOOLIZE
	cd $($(PKG)_SRCDIR) && $(HOST_DIR)/bin/intltoolize --force
endef
SUGAR_TOOLKIT_GTK3_PRE_CONFIGURE_HOOKS += SUGAR_TOOLKIT_GTK3_INTLTOOLIZE

$(eval $(autotools-package))
