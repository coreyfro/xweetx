################################################################################
#
# python3-xapian — Xapian bindings for Python 3 (WP-18 step 2)
#
################################################################################

# Same xapian-bindings 1.4.30 tarball as the classic python2-xapian. The
# python3 block of its configure needs the same two fixes the python2 block
# got (see python2-xapian/0001 and 0002), plus two python3-only ones:
# - 0001: the host-Python sphinx import check must not clear python3_ok
#   (sphinx is only used for docs), and python3/Makefile.in must not make
#   all-local depend on docs/html/index.html;
# - 0002: an already-set PYTHON3_INC must be honoured so the XO's headers
#   are used for xapian_wrap, not the 64-bit build host's.
# - 0003: the build-time bytecompile rules import _xapian with $(PYTHON3),
#   which is the build host's interpreter -- it can never load the target's
#   32-bit extension ("wrong ELF class: ELFCLASS32"). Replaced with
#   compileall, which writes the same .pyc artifacts without importing.
# - 0004: configure queries EXT_SUFFIX from $PYTHON3 (host python ->
#   .cpython-314-x86_64-linux-gnu.so); an already-set PYTHON3_EXT_SUFFIX is
#   now honoured. The recipe derives it from the target's staged
#   _sysconfigdata (-> .cpython-314-i386-linux-musl.so), the same suffix
#   buildroot's python3 uses for its own lib-dynload modules.
# - 0005: install-data-local unconditionally copies the sphinx docs
#   (docs/html), which the cross build never generates (0001); guard the
#   copy with a directory test so the real artifacts can install.
# PYTHON3_LIB points the install at the target site-packages (DESTDIR is
# applied by buildroot at install time). OLPC_LEGACY_CFLAGS gives the SWIG
# C++ sources the same tolerance the classic recipe used.
PYTHON3_XAPIAN_VERSION = 1.4.30
PYTHON3_XAPIAN_SITE = https://oligarchy.co.uk/xapian/1.4.30
PYTHON3_XAPIAN_SOURCE = xapian-bindings-1.4.30.tar.xz
PYTHON3_XAPIAN_LICENSE = GPL-2.0+
PYTHON3_XAPIAN_LICENSE_FILES = COPYING
PYTHON3_XAPIAN_DEPENDENCIES = host-pkgconf python3 xapian
# Mirror the classic recipe: never probe for bindings not in the image.
PYTHON3_XAPIAN_CONF_OPTS = --with-python3 --without-python --without-php --without-ruby --without-tcl --without-csharp --without-java --without-perl --without-lua
PYTHON3_XAPIAN_CONF_ENV = \
	$(OLPC_PY3_AUTOTOOLS_CONF_ENV) \
	PYTHON3=$(HOST_DIR)/bin/python3 \
	PYTHON3_INC="$(STAGING_DIR)/usr/include/python$(PYTHON3_VERSION_MAJOR)" \
	PYTHON3_LIB=$(OLPC_PY3_SITE_PACKAGES) \
	PYTHON3_EXT_SUFFIX="$$(grep -o "'EXT_SUFFIX': '[^']*'" $(STAGING_DIR)/usr/lib/python$(PYTHON3_VERSION_MAJOR)/_sysconfigdata__linux_*.py | cut -d"'" -f4 | head -1)" \
	XAPIAN_CONFIG="$(STAGING_DIR)/usr/bin/xapian-config" \
	CFLAGS="$(OLPC_LEGACY_CFLAGS)"

$(eval $(autotools-package))
