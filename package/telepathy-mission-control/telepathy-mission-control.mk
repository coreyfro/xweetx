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
# no keyring, no UPower, no NetworkManager coupling: as few moving parts as Sugar needs.
# --disable-conn-setting: MC otherwise reads Empathy's "use-conn" GSetting at start
# (im.telepathy.MissionControl.FromEmpathy) and aborts when the schema isn't compiled into the image, so the
# AccountManager never appears and Sugar's session dies (Hermes, 2026-12-06). Sugar has no use for that setting.
TELEPATHY_MISSION_CONTROL_CONF_OPTS = --disable-gtk-doc --disable-Werror --disable-gnome-keyring \
	--disable-upower --with-connectivity=no --disable-conn-setting

$(eval $(autotools-package))
