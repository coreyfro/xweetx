################################################################################
#
# python2-dbus-python
#
################################################################################

PYTHON2_DBUS_PYTHON_VERSION = 1.2.18
PYTHON2_DBUS_PYTHON_SITE = https://dbus.freedesktop.org/releases/dbus-python
PYTHON2_DBUS_PYTHON_SOURCE = dbus-python-1.2.18.tar.gz
PYTHON2_DBUS_PYTHON_DEPENDENCIES = host-python2 python2 dbus libglib2
PYTHON2_DBUS_PYTHON_CONF_ENV = $(OLPC_PY2_AUTOTOOLS_CONF_ENV)
PYTHON2_DBUS_PYTHON_CONF_ENV += CFLAGS="$(OLPC_LEGACY_CFLAGS)"
PYTHON2_DBUS_PYTHON_INSTALL_STAGING = YES

$(eval $(autotools-package))
