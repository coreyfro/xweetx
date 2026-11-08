################################################################################
#
# sugar
#
################################################################################

SUGAR_VERSION = 0.96.3
SUGAR_SITE = https://download.sugarlabs.org/sources/sucrose/glucose/sugar
SUGAR_SOURCE = sugar-0.96.3.tar.bz2
SUGAR_DEPENDENCIES = host-python2 python2 sugar-toolkit sugar-datastore sugar-artwork hippo-canvas gconf-legacy python2-gnome-python-desktop host-intltool
SUGAR_CONF_ENV = $(OLPC_PY2_AUTOTOOLS_CONF_ENV) GCONFTOOL=/usr/bin/gconftool-2
SUGAR_CONF_ENV += CFLAGS="$(OLPC_LEGACY_CFLAGS)"
SUGAR_POST_CONFIGURE_HOOKS += OLPC_PY2_FIX_INCLUDES

# GConf schemas can't be registered at build time (gconftool-2 runs on the XO).
# Install them unregistered; a first-boot hook registers them (WP-07 step 4 follow-up).
SUGAR_INSTALL_TARGET_OPTS = DESTDIR=$(TARGET_DIR) GCONF_DISABLE_MAKEFILE_SCHEMA_INSTALL=1 install

$(eval $(autotools-package))
