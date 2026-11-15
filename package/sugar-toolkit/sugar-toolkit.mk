################################################################################
#
# sugar-toolkit
#
################################################################################

SUGAR_TOOLKIT_VERSION = 0.96.3
SUGAR_TOOLKIT_SITE = https://download.sugarlabs.org/sources/sucrose/glucose/sugar-toolkit
SUGAR_TOOLKIT_SOURCE = sugar-toolkit-0.96.3.tar.bz2
SUGAR_TOOLKIT_DEPENDENCIES = host-python2 python2 sugar-base python2-pygtk python2-dbus-python python2-simplejson python2-cjson python2-dateutil python2-gnome-python python2-gnome-python-desktop python2-telepathy hippo-canvas xlib_libSM xlib_libICE alsa-lib host-intltool
SUGAR_TOOLKIT_CONF_ENV = $(OLPC_PY2_AUTOTOOLS_CONF_ENV) PYGTK_CODEGEN="$(HOST_DIR)/bin/python2 $(STAGING_DIR)/usr/share/pygobject/2.0/codegen/codegen.py"
SUGAR_TOOLKIT_CONF_ENV += CFLAGS="$(OLPC_LEGACY_CFLAGS)"
SUGAR_TOOLKIT_POST_CONFIGURE_HOOKS += OLPC_PY2_FIX_INCLUDES

$(eval $(autotools-package))
