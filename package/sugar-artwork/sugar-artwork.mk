################################################################################
#
# sugar-artwork
#
################################################################################

SUGAR_ARTWORK_VERSION = 0.96.3
SUGAR_ARTWORK_SITE = https://download.sugarlabs.org/sources/sucrose/glucose/sugar-artwork
SUGAR_ARTWORK_SOURCE = sugar-artwork-0.96.3.tar.bz2
SUGAR_ARTWORK_DEPENDENCIES = libgtk2 cairo host-pkgconf
SUGAR_ARTWORK_CONF_ENV = CFLAGS="$(OLPC_LEGACY_CFLAGS)"
SUGAR_ARTWORK_CONF_OPTS = --disable-gtk3
SUGAR_ARTWORK_AUTORECONF = YES

$(eval $(autotools-package))
