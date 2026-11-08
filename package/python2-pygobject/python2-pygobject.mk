################################################################################
#
# python2-pygobject
#
################################################################################

PYTHON2_PYGOBJECT_VERSION = 2.28.7
PYTHON2_PYGOBJECT_SITE = https://download.gnome.org/sources/pygobject/2.28
PYTHON2_PYGOBJECT_SOURCE = pygobject-2.28.7.tar.xz
PYTHON2_PYGOBJECT_DEPENDENCIES = host-python2 python2 libglib2 libffi
PYTHON2_PYGOBJECT_CONF_ENV = $(OLPC_PY2_AUTOTOOLS_CONF_ENV)
PYTHON2_PYGOBJECT_CONF_ENV += CFLAGS="$(OLPC_LEGACY_CFLAGS)"
PYTHON2_PYGOBJECT_CONF_OPTS = --disable-introspection --disable-cairo --disable-docs --with-ffi
PYTHON2_PYGOBJECT_INSTALL_STAGING = YES
PYTHON2_PYGOBJECT_POST_CONFIGURE_HOOKS += OLPC_PY2_FIX_INCLUDES

$(eval $(autotools-package))
