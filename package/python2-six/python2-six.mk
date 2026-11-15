################################################################################
#
# python2-six
#
################################################################################

PYTHON2_SIX_VERSION = 1.16.0
PYTHON2_SIX_SITE = https://files.pythonhosted.org/packages/source/s/six
PYTHON2_SIX_SOURCE = six-$(PYTHON2_SIX_VERSION).tar.gz
PYTHON2_SIX_LICENSE = MIT
PYTHON2_SIX_LICENSE_FILES = LICENSE
PYTHON2_SIX_DEPENDENCIES = host-python2 python2

define PYTHON2_SIX_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0644 $(@D)/six.py $(TARGET_DIR)/usr/lib/python2.7/site-packages/six.py
endef

$(eval $(generic-package))
