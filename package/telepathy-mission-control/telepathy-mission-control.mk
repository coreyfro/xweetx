################################################################################
#
# telepathy-mission-control
#
################################################################################

# 5.12.x: the stable series when Sugar 0.96 was current
TELEPATHY_MISSION_CONTROL_VERSION = 5.12.3
TELEPATHY_MISSION_CONTROL_SITE = https://telepathy.freedesktop.org/releases/telepathy-mission-control
TELEPATHY_MISSION_CONTROL_LICENSE = LGPL-2.1+
TELEPATHY_MISSION_CONTROL_LICENSE_FILES = COPYING
TELEPATHY_MISSION_CONTROL_DEPENDENCIES = host-pkgconf host-python2 host-libxslt telepathy-glib
TELEPATHY_MISSION_CONTROL_CONF_ENV = PYTHON=$(HOST_DIR)/bin/python2 CFLAGS="$(OLPC_LEGACY_CFLAGS)"
# no keyring, no UPower, no NetworkManager coupling: as few moving parts as Sugar needs
TELEPATHY_MISSION_CONTROL_CONF_OPTS = --disable-gtk-doc --disable-Werror --disable-gnome-keyring \
	--disable-upower --with-connectivity=no

$(eval $(autotools-package))
