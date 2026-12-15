################################################################################
#
# powstatd -- C reference implementation of the WP-16 power-state daemon
# (Instruction 43 B9 / Instruction 44 N7; the Rust twin is powstatd-rs)
#
################################################################################

# No download: the source lives in this repo (an external tree). SITE_METHOD=
# local makes pkg-generic treat $(POWSTATD_SITE) as the source dir (it becomes
# OVERRIDE_SRCDIR), so the build runs in place; the binary lands in src/build/
# (gitignored) and is installed stripped.
POWSTATD_VERSION = 1.0
POWSTATD_SITE = $(BR2_EXTERNAL_OLPC_MODERN_PATH)/package/powstatd/src
POWSTATD_SITE_METHOD = local
POWSTATD_LICENSE = GPL-2.0+
POWSTATD_DEPENDENCIES = dbus

# libdbus headers/lib sit at staging's fixed dbus-1.0 paths (there is no
# target pkg-config in staging); link against the staging libdbus-1.
define POWSTATD_BUILD_CMDS
	mkdir -p $(@D)/build
	$(TARGET_CONFIGURE_OPTS) $(TARGET_CC) $(TARGET_CFLAGS) -Wall \
		-I$(STAGING_DIR)/usr/include/dbus-1.0 \
		-I$(STAGING_DIR)/usr/lib/dbus-1.0/include \
		-o $(@D)/build/powstatd $(@D)/powstatd.c \
		-L$(STAGING_DIR)/usr/lib -ldbus-1
endef

define POWSTATD_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 755 -s $(@D)/build/powstatd $(TARGET_DIR)/usr/bin/powstatd
endef

$(eval $(generic-package))