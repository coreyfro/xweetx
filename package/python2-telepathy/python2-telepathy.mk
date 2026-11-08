################################################################################
#
# python2-telepathy
#
################################################################################

PYTHON2_TELEPATHY_VERSION = 0.15.19
PYTHON2_TELEPATHY_SITE = https://telepathy.freedesktop.org/releases/telepathy-python
PYTHON2_TELEPATHY_SOURCE = telepathy-python-0.15.19.tar.gz
PYTHON2_TELEPATHY_DEPENDENCIES = host-python2 python2 
PYTHON2_TELEPATHY_CONF_ENV = $(OLPC_PY2_AUTOTOOLS_CONF_ENV)

$(eval $(autotools-package))
