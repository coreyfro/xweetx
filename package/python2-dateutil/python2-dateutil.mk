################################################################################
#
# python2-dateutil
#
################################################################################

PYTHON2_DATEUTIL_VERSION = 2.8.2
PYTHON2_DATEUTIL_SITE = https://files.pythonhosted.org/packages/source/p/python-dateutil
PYTHON2_DATEUTIL_SOURCE = python-dateutil-$(PYTHON2_DATEUTIL_VERSION).tar.gz
PYTHON2_DATEUTIL_LICENSE = Apache-2.0 or BSD-3-Clause
PYTHON2_DATEUTIL_LICENSE_FILES = LICENSE
PYTHON2_DATEUTIL_DEPENDENCIES = host-python2 python2 python2-six

# Pure Python package (with its bundled zoneinfo tarball); setup.py wants setuptools + setuptools_scm.
define PYTHON2_DATEUTIL_INSTALL_TARGET_CMDS
	rm -rf $(TARGET_DIR)/usr/lib/python2.7/site-packages/dateutil
	mkdir -p $(TARGET_DIR)/usr/lib/python2.7/site-packages
	cp -a $(@D)/dateutil $(TARGET_DIR)/usr/lib/python2.7/site-packages/dateutil
	find $(TARGET_DIR)/usr/lib/python2.7/site-packages/dateutil -name test -prune -exec rm -rf {} +
endef

$(eval $(generic-package))
