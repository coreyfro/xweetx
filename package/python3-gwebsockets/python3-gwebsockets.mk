################################################################################
#
# python3-gwebsockets — GLib websocket server (Sugar's activity API socket)
#
################################################################################

# PyPI sdist 0.7, the latest release; its gwebsockets/ is identical to the
# v0.7 tag on github.com/sugarlabs/gwebsockets (compared 2026-12-09). The
# setup.py imports setuptools before distutils.cmd, so setuptools' distutils
# shim serves it on Python 3.12+.
PYTHON3_GWEBSOCKETS_VERSION = 0.7
PYTHON3_GWEBSOCKETS_SITE = https://files.pythonhosted.org/packages/8a/09/98b91d6435b15a031da57a4d4faba89e022da75f2cb4d3ff1780045cd0ac
PYTHON3_GWEBSOCKETS_SOURCE = gwebsockets-$(PYTHON3_GWEBSOCKETS_VERSION).tar.gz
PYTHON3_GWEBSOCKETS_SETUP_TYPE = setuptools
PYTHON3_GWEBSOCKETS_LICENSE = Apache-2.0
PYTHON3_GWEBSOCKETS_LICENSE_FILES = LICENSE

$(eval $(python-package))
