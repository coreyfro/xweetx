################################################################################
#
# python2-gnome-python-desktop
#
################################################################################

PYTHON2_GNOME_PYTHON_DESKTOP_VERSION = 2.32.0
PYTHON2_GNOME_PYTHON_DESKTOP_SITE = https://download.gnome.org/sources/gnome-python-desktop/2.32
PYTHON2_GNOME_PYTHON_DESKTOP_SOURCE = gnome-python-desktop-2.32.0.tar.bz2
PYTHON2_GNOME_PYTHON_DESKTOP_DEPENDENCIES = host-python2 python2 python2-pygtk python2-gnome-python librsvg-legacy libwnck2
PYTHON2_GNOME_PYTHON_DESKTOP_CONF_ENV = $(OLPC_PY2_AUTOTOOLS_CONF_ENV)
# Same as python2-gnome-python: configure AC_PATH_PROGs pygtk-codegen-2.0
# (staging wrapper resolves its codegendir under prefix=/usr and fails on the
# host). Seed with the working invocation.
PYTHON2_GNOME_PYTHON_DESKTOP_CONF_ENV += PYGTK_CODEGEN="$(HOST_DIR)/bin/python2 $(STAGING_DIR)/usr/share/pygobject/2.0/codegen/codegen.py"
PYTHON2_GNOME_PYTHON_DESKTOP_CONF_ENV += CFLAGS="$(OLPC_LEGACY_CFLAGS)"
PYTHON2_GNOME_PYTHON_DESKTOP_CONF_OPTS = --disable-allbindings --enable-rsvg --enable-wnck
PYTHON2_GNOME_PYTHON_DESKTOP_PRE_CONFIGURE_HOOKS += OLPC_PY2_FIX_PYLIBS_CHECK
PYTHON2_GNOME_PYTHON_DESKTOP_POST_CONFIGURE_HOOKS += OLPC_PY2_FIX_INCLUDES OLPC_PY2_FIX_PYGTK_DEFSDIR

$(eval $(autotools-package))
