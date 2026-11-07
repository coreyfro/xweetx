################################################################################
#
# olpc-dcon
#
################################################################################

OLPC_DCON_VERSION = 1.0
OLPC_DCON_SITE = $(BR2_EXTERNAL_OLPC_MODERN_PATH)/package/olpc-dcon/src
OLPC_DCON_SITE_METHOD = local
OLPC_DCON_LICENSE = GPL-2.0
OLPC_DCON_MODULE_SUBDIRS = .

define OLPC_DCON_LINUX_CONFIG_FIXUPS
	$(call KCONFIG_ENABLE_OPT,CONFIG_MODULES)
	$(call KCONFIG_ENABLE_OPT,CONFIG_I2C)
	$(call KCONFIG_ENABLE_OPT,CONFIG_BACKLIGHT_CLASS_DEVICE)
endef

$(eval $(kernel-module))
$(eval $(generic-package))
