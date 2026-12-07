################################################################################
#
# sugar3 — Sugar shell (jarabe), GTK 3 / Python 3
#
################################################################################

# WP-18 step 2 (Instruction 9, decision (a)): source is the GitHub tag
# archive v0.122 with .hash pinning. The tags carry no generated configure,
# so AUTORECONF regenerates it (host-automake/host-autoconf/host-libtool come
# in automatically) and an intltoolize hook runs first, like the tarball's
# autogen.sh. The github macro's /archive/<tag> URL 404s once a tarball name
# is appended, so the refs/tags form is spelled out (tested: 302 -> 200).
SUGAR3_VERSION = 0.122
SUGAR3_SITE = https://github.com/sugarlabs/sugar/archive/refs/tags
SUGAR3_SOURCE = v0.122.tar.gz
SUGAR3_LICENSE = GPL-2.0+
SUGAR3_LICENSE_FILES = COPYING
SUGAR3_DEPENDENCIES = libgtk3 python3 python-gobject host-python3-empy host-intltool
SUGAR3_CONF_ENV = $(OLPC_PY3_AUTOTOOLS_CONF_ENV)
SUGAR3_AUTORECONF = YES
SUGAR3_AUTOPOINT = YES

# configure hard-requires `$PYTHON -m em` (empy); host-python3-empy puts
# em.py into the host Python's site-packages, and AUTORECONF's PATH has it.
# The tarball declares AC_CONFIG_MACRO_DIR([m4]) but does NOT ship the m4/
# directory (sugar-toolkit-gtk3 does), so intltoolize has nowhere to copy
# intltool.m4 ("ln: failed to create symbolic link 'm4/intltool.m4'");
# create it first. aclocal then finds intltool.m4 via AC_CONFIG_MACRO_DIR.
define SUGAR3_INTLTOOLIZE
	mkdir -p $($(PKG)_SRCDIR)/m4
	cd $($(PKG)_SRCDIR) && $(HOST_DIR)/bin/intltoolize --force
endef
SUGAR3_PRE_CONFIGURE_HOOKS += SUGAR3_INTLTOOLIZE

$(eval $(autotools-package))
