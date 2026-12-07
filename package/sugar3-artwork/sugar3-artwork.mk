################################################################################
#
# sugar3-artwork — Sugar GTK 3 theme + SVG engine
#
################################################################################

# WP-18 step 2. GitHub tag archive v0.122; AUTORECONF (tags carry no
# configure). No IT_PROG_INTLTOOL, so no intltoolize hook. configure.ac:
# GTK3/ENGINE3 require gtk+-3.0, gobject-2.0, cairo; the GTK2 engine is
# behind --without-gtk2 (default yes) — disabled here per decision (d)
# ("GTK3 theme only, lean").
#
# 0001-icon-naming-utils-optional.patch: icon-naming-utils (perl script
#   creating legacy gtk stock icon-name symlink aliases; needs XML::Simple +
#   XML::Parser, neither on the build host, and no Buildroot package) is not
#   a hard requirement: the frozen classic track already made it optional the
#   same way (package/sugar-artwork/0001-...patch, proven on XO-1 hardware).
#   Without it ICONMAP=true and the aliases are skipped; sugar 0.122 uses
#   almost no gtk-* icon names (3 in the toolkit, 0 in jarabe) and the four
#   most common aliases are symlinked explicitly by
#   icons/scalable/actions/Makefile.am.
#
# xcursorgen (hard AC_PATH_PROG check) is not a Buildroot package either;
# configure finds the build host's /usr/bin/xcursorgen. Its output is
# arch-independent cursor data, so the host tool is acceptable here.
SUGAR3_ARTWORK_VERSION = 0.122
SUGAR3_ARTWORK_SITE = https://github.com/sugarlabs/sugar-artwork/archive/refs/tags
SUGAR3_ARTWORK_SOURCE = v0.122.tar.gz
SUGAR3_ARTWORK_LICENSE = LGPL-2.1+
SUGAR3_ARTWORK_LICENSE_FILES = COPYING
SUGAR3_ARTWORK_DEPENDENCIES = host-pkgconf libgtk3 librsvg-legacy host-python3-empy
# configure.ac:29 hard-requires `$PYTHON -m em` (empy generates the themed
# icons); host-python3-empy supplies it. CONF_ENV like the sibling recipes
# so AM_PATH_PYTHON's am_cv_python_* land on the target site-packages.
SUGAR3_ARTWORK_CONF_ENV = $(OLPC_PY3_AUTOTOOLS_CONF_ENV)
SUGAR3_ARTWORK_CONF_OPTS = --without-gtk2
SUGAR3_ARTWORK_AUTORECONF = YES

$(eval $(autotools-package))
