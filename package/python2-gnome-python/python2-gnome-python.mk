################################################################################
#
# python2-gnome-python
#
################################################################################

PYTHON2_GNOME_PYTHON_VERSION = 2.28.1
PYTHON2_GNOME_PYTHON_SITE = https://download.gnome.org/sources/gnome-python/2.28
PYTHON2_GNOME_PYTHON_SOURCE = gnome-python-2.28.1.tar.bz2
PYTHON2_GNOME_PYTHON_DEPENDENCIES = host-python2 python2 python2-pygtk gconf-legacy
PYTHON2_GNOME_PYTHON_CONF_ENV = $(OLPC_PY2_AUTOTOOLS_CONF_ENV)
PYTHON2_GNOME_PYTHON_CONF_ENV += CFLAGS="$(OLPC_LEGACY_CFLAGS)"
PYTHON2_GNOME_PYTHON_CONF_OPTS = --disable-allbindings --enable-gconf
PYTHON2_GNOME_PYTHON_INSTALL_STAGING = YES
PYTHON2_GNOME_PYTHON_POST_CONFIGURE_HOOKS += OLPC_PY2_FIX_INCLUDES

$(eval $(autotools-package))
