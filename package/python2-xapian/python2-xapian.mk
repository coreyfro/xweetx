################################################################################
#
# python2-xapian
#
################################################################################

PYTHON2_XAPIAN_VERSION = 1.4.30
PYTHON2_XAPIAN_SITE = https://oligarchy.co.uk/xapian/1.4.30
PYTHON2_XAPIAN_SOURCE = xapian-bindings-1.4.30.tar.xz
PYTHON2_XAPIAN_DEPENDENCIES = host-python2 python2 xapian
PYTHON2_XAPIAN_CONF_ENV = $(OLPC_PY2_AUTOTOOLS_CONF_ENV) PYTHON2=$(HOST_DIR)/bin/python2 PYTHON2_INC="$(OLPC_PY2_INCLUDES)" PYTHON2_LIB=$(OLPC_PY2_SITE_PACKAGES)
# configure looks for xapian-config on the host PATH; it lives in staging.
# Point it there (configure documents XAPIAN_CONFIG= for exactly this).
PYTHON2_XAPIAN_CONF_ENV += XAPIAN_CONFIG="$(STAGING_DIR)/usr/bin/xapian-config"
PYTHON2_XAPIAN_CONF_ENV += CFLAGS="$(OLPC_LEGACY_CFLAGS)"
PYTHON2_XAPIAN_CONF_OPTS = --with-python --without-python3 --without-php --without-ruby --without-tcl --without-csharp --without-java --without-perl --without-lua

$(eval $(autotools-package))
