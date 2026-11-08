################################################################################
#
# python2-pycairo
#
################################################################################

PYTHON2_PYCAIRO_VERSION = 1.18.2
PYTHON2_PYCAIRO_SITE = https://github.com/pygobject/pycairo/releases/download/v$(PYTHON2_PYCAIRO_VERSION)
PYTHON2_PYCAIRO_SOURCE = pycairo-$(PYTHON2_PYCAIRO_VERSION).tar.gz
PYTHON2_PYCAIRO_DEPENDENCIES = host-python2 python2 cairo host-pkgconf
PYTHON2_PYCAIRO_INSTALL_STAGING = YES
PYTHON2_PYCAIRO_LICENSE = LGPL-2.1 or MPL-1.1

define PYTHON2_PYCAIRO_BUILD_CMDS
	cd $(@D) && $(OLPC_PY2_DISTUTILS_ENV) $(HOST_DIR)/bin/python2 setup.py build
endef
# pycairo.h + pycairo.pc are needed in staging by PyGTK and hippo-canvas
define PYTHON2_PYCAIRO_INSTALL_STAGING_CMDS
	cd $(@D) && $(OLPC_PY2_DISTUTILS_ENV) $(HOST_DIR)/bin/python2 setup.py install \
		--prefix=/usr --root=$(STAGING_DIR)
endef
define PYTHON2_PYCAIRO_INSTALL_TARGET_CMDS
	cd $(@D) && $(OLPC_PY2_DISTUTILS_ENV) $(HOST_DIR)/bin/python2 setup.py install \
		--prefix=/usr --root=$(TARGET_DIR)
endef

$(eval $(generic-package))
