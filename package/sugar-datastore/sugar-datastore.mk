################################################################################
#
# sugar-datastore
#
################################################################################

SUGAR_DATASTORE_VERSION = 0.96.0
SUGAR_DATASTORE_SITE = https://download.sugarlabs.org/sources/sucrose/glucose/sugar-datastore
SUGAR_DATASTORE_SOURCE = sugar-datastore-0.96.0.tar.bz2
SUGAR_DATASTORE_DEPENDENCIES = host-python2 python2 sugar-toolkit python2-dbus-python python2-xapian
SUGAR_DATASTORE_CONF_ENV = $(OLPC_PY2_AUTOTOOLS_CONF_ENV)
SUGAR_DATASTORE_CONF_ENV += CFLAGS="$(OLPC_LEGACY_CFLAGS)"
SUGAR_DATASTORE_POST_CONFIGURE_HOOKS += OLPC_PY2_FIX_INCLUDES

$(eval $(autotools-package))
