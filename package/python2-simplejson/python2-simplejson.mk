################################################################################
#
# python2-simplejson
#
################################################################################

PYTHON2_SIMPLEJSON_VERSION = 3.17.6
PYTHON2_SIMPLEJSON_SITE = https://files.pythonhosted.org/packages/source/s/simplejson
PYTHON2_SIMPLEJSON_SOURCE = simplejson-$(PYTHON2_SIMPLEJSON_VERSION).tar.gz
PYTHON2_SIMPLEJSON_DEPENDENCIES = host-python2 python2
PYTHON2_SIMPLEJSON_LICENSE = MIT or AFL-2.1

define PYTHON2_SIMPLEJSON_BUILD_CMDS
	cd $(@D) && DISABLE_SPEEDUPS=1 $(OLPC_PY2_DISTUTILS_ENV) $(HOST_DIR)/bin/python2 setup.py build
endef
define PYTHON2_SIMPLEJSON_INSTALL_TARGET_CMDS
	cd $(@D) && DISABLE_SPEEDUPS=1 $(OLPC_PY2_DISTUTILS_ENV) $(HOST_DIR)/bin/python2 setup.py install \
		--prefix=/usr --root=$(TARGET_DIR)
endef

$(eval $(generic-package))
