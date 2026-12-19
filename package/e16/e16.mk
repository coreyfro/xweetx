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

# Install via the sanctioned hook point: pkg-generic.mk expands
# $($(PKG)_POST_INSTALL_TARGET_HOOKS) with $(call ...) inside the target-install
# recipe, right after the default `make install` (same pattern as acpid/apache).
# NOT `E16_INSTALL_TARGET_CMDS += ...`: pkg-autotools pre-defines that variable
# behind an `ifndef`, and `+=` appends after its trailing newline WITHOUT
# re-tabbing the block -- untabbed lines inside a recipe expansion get re-parsed
# as make goals and the install dies with "No rule to make target '<dir>'"
# (N23 attempt 2, 2026-12-16, log n23-e16-20261216.log).
E16_POST_INSTALL_TARGET_HOOKS += E16_INSTALL_XO_KEYMAP

# The WP-10 session-switch data (SPEC section 9, TASKS D51): the E16-side
# "Back to Sugar" helper + a flat-file menu fragment. INERT until activation
# is wired (nothing loads the menu fragment -- E16 finds menus through its
# theme/user paths -- and nothing runs the helper except that menu): same
# convention as the XO keymap above. Installed only where E16 is enabled
# (scratch flavour v02chate16), so no shipped image changes. Activation
# options + the FindFile search order: support/xweetx-session/README.md.
E16_SUPPORT_XWEETX_SESSION = $(E16_SUPPORT_DIR)/xweetx-session

define E16_INSTALL_XWEETX_SESSION
	$(INSTALL) -d $(TARGET_DIR)/usr/share/xweetx/e16-session
	$(INSTALL) -m 0755 $(E16_SUPPORT_XWEETX_SESSION)/xweetx-back-to-sugar $(TARGET_DIR)/usr/bin/xweetx-back-to-sugar
	$(INSTALL) -m 0644 $(E16_SUPPORT_XWEETX_SESSION)/xweetx.menu $(TARGET_DIR)/usr/share/xweetx/e16-session/xweetx.menu
	$(INSTALL) -m 0644 $(E16_SUPPORT_XWEETX_SESSION)/README.md $(TARGET_DIR)/usr/share/xweetx/e16-session/README.md
endef

E16_POST_INSTALL_TARGET_HOOKS += E16_INSTALL_XWEETX_SESSION

$(eval $(autotools-package))