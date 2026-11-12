################################################################################
#
# python2-pygtk
#
################################################################################

PYTHON2_PYGTK_VERSION = 2.24.0
PYTHON2_PYGTK_SITE = https://download.gnome.org/sources/pygtk/2.24
PYTHON2_PYGTK_SOURCE = pygtk-2.24.0.tar.bz2
PYTHON2_PYGTK_DEPENDENCIES = host-python2 python2 python2-pygobject python2-pycairo libgtk2
PYTHON2_PYGTK_CONF_ENV = $(OLPC_PY2_AUTOTOOLS_CONF_ENV)
PYTHON2_PYGTK_CONF_ENV += CFLAGS="$(OLPC_LEGACY_CFLAGS)"
PYTHON2_PYGTK_CONF_OPTS = --disable-numpy --disable-docs --without-glade
PYTHON2_PYGTK_INSTALL_STAGING = YES
PYTHON2_PYGTK_POST_CONFIGURE_HOOKS += OLPC_PY2_FIX_INCLUDES OLPC_PY2_FIX_CODEGENDIR OLPC_PY2_FIX_PYGOBJECT_DEFSDIR

$(eval $(autotools-package))
