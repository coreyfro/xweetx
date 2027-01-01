################################################################################
#
# xo-power -- C bus-activated poweroff/reboot D-Bus service (N50 / A-202
# Option A). Wiring twin: powstatd (same libdbus wiring, same house style).
#
################################################################################

# No download: the source lives in this repo (an external tree). SITE_METHOD=
# local makes pkg-generic treat $(XO_POWER_SITE) as the source dir (it becomes
# OVERRIDE_SRCDIR), so the build runs in place; the binary lands in src/build/
# (gitignored). Buildroot strips it at the end with the right strip; `install -s`
# would call the host's, which cannot read an ARM file (N83, A-362).
XO_POWER_VERSION = 1.0
XO_POWER_SITE = $(BR2_EXTERNAL_OLPC_MODERN_PATH)/package/xo-power/src
XO_POWER_SITE_METHOD = local
XO_POWER_LICENSE = GPL-2.0+
XO_POWER_DEPENDENCIES = dbus

# libdbus headers/lib sit at staging's fixed dbus-1.0 paths (there is no
# target pkg-config in staging); link against the staging libdbus-1.
define XO_POWER_BUILD_CMDS
	mkdir -p $(@D)/build
	$(TARGET_CONFIGURE_OPTS) $(TARGET_CC) $(TARGET_CFLAGS) -Wall \
		-I$(STAGING_DIR)/usr/include/dbus-1.0 \
		-I$(STAGING_DIR)/usr/lib/dbus-1.0/include \
		-o $(@D)/build/xo-power $(@D)/xo-power.c \
		-L$(STAGING_DIR)/usr/lib -ldbus-1
	$(TARGET_CC) $(TARGET_CFLAGS) $(TARGET_LDFLAGS) -Wall \
		-o $(@D)/build/xo-buttons $(@D)/xo-buttons.c
endef

define XO_POWER_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 755 $(@D)/build/xo-power $(TARGET_DIR)/usr/libexec/xo-power
	$(INSTALL) -D -m 755 $(@D)/build/xo-buttons $(TARGET_DIR)/usr/libexec/xo-buttons
endef

$(eval $(generic-package))
