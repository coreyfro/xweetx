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
# install-data-local would run the baked GCONFTOOL (/usr/bin/gconftool-2 --
# there is no host gconftool, so that is exit 127). GCONF_DISABLE_MAKEFILE_
# SCHEMA_INSTALL=1 in INSTALL_TARGET_OPTS does not help: it is honoured
# inside gconftool, which never starts. --disable-schemas-install drops the
# rule entirely; sugar.schemas still installs via schema_DATA and gconf
# falls back to schema defaults for unset keys at runtime.
SUGAR_CONF_OPTS = --disable-schemas-install
SUGAR_CONF_ENV += CFLAGS="$(OLPC_LEGACY_CFLAGS)"
SUGAR_POST_CONFIGURE_HOOKS += OLPC_PY2_FIX_INCLUDES

# GConf schemas can't be registered at build time (gconftool-2 runs on the XO).
# Install them unregistered; a first-boot hook registers them (WP-07 step 4 follow-up).
SUGAR_INSTALL_TARGET_OPTS = DESTDIR=$(TARGET_DIR) GCONF_DISABLE_MAKEFILE_SCHEMA_INSTALL=1 install

$(eval $(autotools-package))
