################################################################################
#
# hippo-canvas
#
################################################################################

HIPPO_CANVAS_VERSION = 0.3.0
HIPPO_CANVAS_SITE = https://download.gnome.org/sources/hippo-canvas/0.3
HIPPO_CANVAS_SOURCE = hippo-canvas-0.3.0.tar.bz2
HIPPO_CANVAS_DEPENDENCIES = host-python2 python2 libgtk2 libcroco-legacy librsvg-legacy cairo pango python2-pygtk python2-pycairo
HIPPO_CANVAS_CONF_ENV = $(OLPC_PY2_AUTOTOOLS_CONF_ENV) PYGTK_CODEGEN="$(HOST_DIR)/bin/python2 $(STAGING_DIR)/usr/share/pygobject/2.0/codegen/codegen.py"
HIPPO_CANVAS_CONF_ENV += CFLAGS="$(OLPC_LEGACY_CFLAGS)"
HIPPO_CANVAS_POST_CONFIGURE_HOOKS += OLPC_PY2_FIX_INCLUDES OLPC_PY2_FIX_PYGTK_DEFSDIR

$(eval $(autotools-package))
