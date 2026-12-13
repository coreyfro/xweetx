################################################################################
#
# libhandy
#
# Instruction 43 B4 (2026-12-13): dependency of Evince 48.5. Evince's top-level
# meson.build requires libhandy-1 >= 1.5 unconditionally (meson.build:164); the
# only users are shell/ (viewer) and previewer/, both disabled for our
# libevince-only build -- but meson still needs the library at configure time.
# Options: vapi=false (no Vala -- the lesson of B3 attempt 2), tests/examples
# off (smaller build), gtk_doc already false upstream, glade_catalog auto ->
# off (no gladeui in this image), introspection enabled (gobject-introspection
# is in the base config; the Handy-1.0 typelib comes along, harmless).
# fribidi: selected via Config.in (pango already pulls it into the image).
################################################################################

LIBHANDY_VERSION = 1.8.3
LIBHANDY_SOURCE = libhandy-$(LIBHANDY_VERSION).tar.xz
LIBHANDY_SITE = https://download.gnome.org/sources/libhandy/1.8
LIBHANDY_LICENSE = LGPL-2.1+
LIBHANDY_LICENSE_FILES = COPYING
LIBHANDY_DEPENDENCIES = host-pkgconf libgtk3 $(TARGET_NLS_DEPENDENCIES)
# Buildroot 2026.02: the staging install is opt-in per package (pkg-generic.mk
# defaults _INSTALL_STAGING to NO; same pattern as libgtk3.mk:15). Evince's
# meson setup looks libhandy-1 up through pkg-config from STAGING_DIR -- B4
# attempt 2 failed on exactly that ("Run-time dependency libhandy-1 found:
# NO") while the .pc, headers and libs sat only in target/.
LIBHANDY_INSTALL_STAGING = YES
LIBHANDY_CONF_OPTS = \
	-Dvapi=false \
	-Dtests=false \
	-Dexamples=false \
	-Dintrospection=enabled

$(eval $(meson-package))