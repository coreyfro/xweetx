################################################################################
#
# sugar-activity-listen
#
################################################################################

SUGAR_ACTIVITY_LISTEN_VERSION = 1
SUGAR_ACTIVITY_LISTEN_SITE = $(BR2_EXTERNAL_OLPC_MODERN_PATH)/activities/Listen.activity
SUGAR_ACTIVITY_LISTEN_SITE_METHOD = local
SUGAR_ACTIVITY_LISTEN_LICENSE = GPL-2.0+
SUGAR_ACTIVITY_LISTEN_LICENSE_FILES = COPYING
SUGAR_ACTIVITY_LISTEN_DEPENDENCIES = $(OLPC_ACTIVITY_DEPENDENCIES) gst1-plugins-base gst1-plugins-good
SUGAR_ACTIVITY_LISTEN_INSTALL_TARGET_CMDS = $(OLPC_ACTIVITY_INSTALL_TARGET_CMDS)

$(eval $(generic-package))
