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
# configure AC_PATH_PROGs pygobject-codegen-2.0 on the host PATH; the staging
# wrapper resolves codegendir under prefix=/usr (a target path) and finds
# nothing. Seed the check with the working invocation, same as hippo-canvas.
PYTHON2_GNOME_PYTHON_CONF_ENV += PYGTK_CODEGEN="$(HOST_DIR)/bin/python2 $(STAGING_DIR)/usr/share/pygobject/2.0/codegen/codegen.py"
PYTHON2_GNOME_PYTHON_CONF_ENV += CFLAGS="$(OLPC_LEGACY_CFLAGS)"
PYTHON2_GNOME_PYTHON_CONF_OPTS = --disable-allbindings --enable-gconf
PYTHON2_GNOME_PYTHON_INSTALL_STAGING = YES
PYTHON2_GNOME_PYTHON_PRE_CONFIGURE_HOOKS += OLPC_PY2_FIX_PYLIBS_CHECK
PYTHON2_GNOME_PYTHON_POST_CONFIGURE_HOOKS += OLPC_PY2_FIX_INCLUDES

$(eval $(autotools-package))
