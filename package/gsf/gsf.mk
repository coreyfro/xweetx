################################################################################
#
# gsf
#
# Instruction 43 B5 (2026-12-13): libgsf for the Write stack. AbiWord 3.0.8's
# configure requires libgsf-1 >= 1.14.18 unconditionally (xp_pkgs in
# configure.ac), and wv-1.0 requires libgsf-1 >= 1.13.0 on top of that.
#
# It is also a runtime dependency of the Write activity, not just a build one:
# Abi-3.0.typelib's GIR includes Gsf-1 (abiword src/Makefile.am,
# Abi_@ABI_SUB_SERIES@_gir_INCLUDES), so Gsf-1.typelib must exist in the image
# or loading the Abi namespace fails. Hence --enable-introspection=yes: gsf
# then generates Gsf-1.gir/Gsf-1.typelib (gsf/Makefile.am, HAVE_INTROSPECTION
# branch). The three typelibs Gsf-1's own GIR includes (GObject-2.0, Gio-2.0,
# libxml2-2.0) are all provided by the dependencies below -- libxml2 ships
# libxml2-2.0.typelib in this tree.
#
# Upstream release tarball from GNOME's download mirror (abiword needs
# >= 1.14.18; 1.14.61 is the current release). Buildroot has no gsf package.
################################################################################

GSF_VERSION = 1.14.61
GSF_SITE = https://download.gnome.org/sources/libgsf/1.14
GSF_SOURCE = libgsf-$(GSF_VERSION).tar.xz
GSF_LICENSE = LGPL-2.1+
GSF_LICENSE_FILES = COPYING
GSF_INSTALL_STAGING = YES
# 'glib2' -> 'libglib2': Buildroot's package token is libglib2 (BR2_PACKAGE_LIBGLIB2);
# the wrong name killed attempt 1 at gsf's .stamp_configured ("No rule to make
# target 'glib2'"). Dependency-name fix, B5/A-31 standing rule.
GSF_DEPENDENCIES = host-pkgconf libglib2 libxml2 gobject-introspection
GSF_CONF_OPTS = \
	--enable-introspection=yes \
	--disable-static \
	--disable-dependency-tracking

$(eval $(autotools-package))