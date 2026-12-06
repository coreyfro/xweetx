################################################################################
#
# telepathy-salut
#
################################################################################

TELEPATHY_SALUT_VERSION = 0.8.1
TELEPATHY_SALUT_SITE = https://telepathy.freedesktop.org/releases/telepathy-salut
TELEPATHY_SALUT_LICENSE = LGPL-2.1+
TELEPATHY_SALUT_LICENSE_FILES = COPYING
TELEPATHY_SALUT_DEPENDENCIES = host-pkgconf host-python2 host-libxslt telepathy-glib avahi libsoup \
	libxml2 sqlite util-linux gnutls
TELEPATHY_SALUT_CONF_ENV = PYTHON=$(HOST_DIR)/bin/python2 CFLAGS="$(OLPC_LEGACY_CFLAGS)"
# --enable-olpc: the OLPC buddy/activity properties Sugar's Neighborhood reads
TELEPATHY_SALUT_CONF_OPTS = --enable-olpc --with-backend=avahi --with-tls=gnutls --disable-avahi-tests \
	--disable-coding-style-checks --disable-Werror --disable-plugins

$(eval $(autotools-package))
