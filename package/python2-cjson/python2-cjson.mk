################################################################################
#
# python2-cjson
#
################################################################################

PYTHON2_CJSON_VERSION = 1.2.2
PYTHON2_CJSON_SITE = https://files.pythonhosted.org/packages/source/p/python-cjson
PYTHON2_CJSON_SOURCE = python-cjson-$(PYTHON2_CJSON_VERSION).tar.gz
PYTHON2_CJSON_LICENSE = LGPL-2.0+
PYTHON2_CJSON_LICENSE_FILES = LICENSE
PYTHON2_CJSON_DEPENDENCIES = host-python2 python2

define PYTHON2_CJSON_BUILD_CMDS
	cd $(@D) && $(OLPC_PY2_DISTUTILS_ENV) CFLAGS="$(OLPC_LEGACY_CFLAGS)" $(HOST_DIR)/bin/python2 setup.py build
endef
define PYTHON2_CJSON_INSTALL_TARGET_CMDS
	cd $(@D) && $(OLPC_PY2_DISTUTILS_ENV) $(HOST_DIR)/bin/python2 setup.py install --prefix=/usr --root=$(TARGET_DIR)
endef

$(eval $(generic-package))
