#############################################################################
#
# e16 -- the DR16 window manager (WP-10 / Instruction 44 N23, A-87)
#
# The fallback desktop session of SPEC section 9 ("two interfaces, one
# machine"). Upstream 1.0.32 (2026-09-03), autotools, MIT-style license
# (COPYING: the standard "permission is hereby granted" terms). Scratch
# flavour v02chate16 only (board/common/sugar-v02chate16.fragment:
# v02chat verbatim + this package); no SD image is cut from it.
#
#############################################################################

E16_VERSION = 1.0.32
E16_SOURCE = e16-$(E16_VERSION).tar.gz
E16_SITE = https://sourceforge.net/projects/enlightenment/files/e16/$(E16_VERSION)
E16_LICENSE = MIT
E16_LICENSE_FILES = COPYING

# Hard requirements per configure.ac: X11 + Xext always; Imlib2 >= 1.2.0 for
# themes/icons (configure only warns without it -- Config.in selects imlib2,
# and the fragment turns on its JPEG/PNG loaders). pango/xft/xrender/dbus are
# configure auto-detects left at their defaults (all four packages are in
# every XO flavour's config already); the build log records what configure
# actually found. Everything optional the fallback session does not need is
# disabled explicitly below, so the feature set cannot drift with whatever
# pkg-config happens to find: sound, session management, zoom, xsync,
# composite, xrandr, man pages. GLX/XI2/xpresent/xscrnsaver are configure
# defaults "no" and stay no (SPEC: no OpenGL on the XO; the pad works through
# the core pointer, tap-to-click per A-67).
E16_DEPENDENCIES = xlib_libX11 xlib_libXext xlib_libXft xlib_libXrender imlib2
E16_CONF_OPTS = \
	--disable-sound \
	--disable-sm \
	--disable-zoom \
	--disable-xsync \
	--disable-composite \
	--disable-xrandr \
	--disable-mans

# The XO keymap (WP-10: "an E16 package recipe + an XO keymap"): inert data
# installed under /usr/share/xweetx/e16-xo-keymap/, activation left to the
# architect's session wiring -- see support/xo-keymap/README.md. Installed
# only where E16 is enabled, so no shipped image changes (N23 acceptance).
E16_SUPPORT_DIR = $(BR2_EXTERNAL_OLPC_MODERN_PATH)/package/e16/support

define E16_INSTALL_XO_KEYMAP
	$(INSTALL) -d $(TARGET_DIR)/usr/share/xweetx/e16-xo-keymap
	$(INSTALL) -m 0644 $(E16_SUPPORT_DIR)/xo-keymap/bindings.cfg $(TARGET_DIR)/usr/share/xweetx/e16-xo-keymap/bindings.cfg
	$(INSTALL) -m 0644 $(E16_SUPPORT_DIR)/xo-keymap/README.md $(TARGET_DIR)/usr/share/xweetx/e16-xo-keymap/README.md
endef

$(eval $(autotools-package))

# Appended after the default `make install` (pkg-autotools defines the default
# behind an ifndef, so eval above installed it first; pkg-generic.mk expands
# INSTALL_TARGET_CMDS inside the install recipe, so these lines run as
# commands right after it).
E16_INSTALL_TARGET_CMDS += $(E16_INSTALL_XO_KEYMAP)