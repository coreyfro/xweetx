################################################################################
#
# python2-decorator
#
################################################################################

PYTHON2_DECORATOR_VERSION = 4.4.2
PYTHON2_DECORATOR_SITE = https://files.pythonhosted.org/packages/source/d/decorator
PYTHON2_DECORATOR_SOURCE = decorator-$(PYTHON2_DECORATOR_VERSION).tar.gz
PYTHON2_DECORATOR_LICENSE = BSD-2-Clause
PYTHON2_DECORATOR_LICENSE_FILES = LICENSE.txt
PYTHON2_DECORATOR_DEPENDENCIES = host-python2 python2

# Pure Python, one file; setup.py wants setuptools, which the host Python 2 lacks. Byte-compiled at finalize.
define PYTHON2_DECORATOR_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0644 $(@D)/src/decorator.py $(TARGET_DIR)/usr/lib/python2.7/site-packages/decorator.py
endef

$(eval $(generic-package))
