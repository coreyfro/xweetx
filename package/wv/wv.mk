################################################################################
#
# wv
#
# Instruction 43 B5 (2026-12-13): libwv for AbiWord. abiword 3.0.8's configure
# requires wv-1.0 >= 1.2.0 unconditionally (xp_pkgs in configure.ac).
#
# Sourcing: wv's home (abisource.com) was unreachable from the bench on
# 2026-12-13; the tarball below is the Debian orig tarball of upstream wv
# 1.2.9 -- the pristine upstream source, verbatim. The archive ships a
# pre-generated configure, so AUTORECONF stays off. Buildroot has no wv
# package. Last upstream release is 1.2.9 (abiword needs >= 1.2.0).
#
# Known risks for attempt 1 (recorded so the next run sees them): 2013-era
# autotools against a 2026 toolchain -- config.sub may not know the
# i586-buildroot-linux-musl triple, and old C may trip -Werror=implicit-
# function-declaration on musl. Both are patch-or-iterate items (A-31:
# dependency fixes are the worker's); the item's stuck rule applies.
################################################################################

WV_VERSION = 1.2.9
WV_SITE = http://deb.debian.org/debian/pool/main/w/wv
WV_SOURCE = wv_$(WV_VERSION).orig.tar.gz
WV_LICENSE = GPL-2.0
WV_LICENSE_FILES = COPYING
WV_INSTALL_STAGING = YES
# 'glib2' -> 'libglib2': same token fix as gsf.mk (attempt 1 failure).
WV_DEPENDENCIES = host-pkgconf libglib2 gsf
WV_CONF_OPTS = --disable-dependency-tracking

$(eval $(autotools-package))