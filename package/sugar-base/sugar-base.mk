################################################################################
#
# sugar-base
#
################################################################################

SUGAR_BASE_VERSION = 0.96.0
SUGAR_BASE_SITE = https://download.sugarlabs.org/sources/sucrose/glucose/sugar-base
SUGAR_BASE_SOURCE = sugar-base-$(SUGAR_BASE_VERSION).tar.bz2
SUGAR_BASE_LICENSE = LGPL-2.1+
SUGAR_BASE_LICENSE_FILES = COPYING
SUGAR_BASE_DEPENDENCIES = host-python2 python2 python2-pygobject python2-decorator
SUGAR_BASE_CONF_ENV = $(OLPC_PY2_AUTOTOOLS_CONF_ENV) PYGTK_CODEGEN="$(HOST_DIR)/bin/python2 $(STAGING_DIR)/usr/share/pygobject/2.0/codegen/codegen.py"
SUGAR_BASE_CONF_ENV += CFLAGS="$(OLPC_LEGACY_CFLAGS)"
SUGAR_BASE_POST_CONFIGURE_HOOKS += OLPC_PY2_FIX_INCLUDES

$(eval $(autotools-package))
