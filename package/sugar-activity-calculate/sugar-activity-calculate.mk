################################################################################
#
# sugar-activity-calculate
#
################################################################################

SUGAR_ACTIVITY_CALCULATE_VERSION = v47
SUGAR_ACTIVITY_CALCULATE_SITE = https://github.com/sugarlabs/calculate-activity.git
SUGAR_ACTIVITY_CALCULATE_SITE_METHOD = git
SUGAR_ACTIVITY_CALCULATE_LICENSE = GPL-2.0+
SUGAR_ACTIVITY_CALCULATE_LICENSE_FILES = COPYING
SUGAR_ACTIVITY_CALCULATE_DEPENDENCIES = $(OLPC_ACTIVITY_DEPENDENCIES)
SUGAR_ACTIVITY_CALCULATE_INSTALL_TARGET_CMDS = $(OLPC_ACTIVITY_INSTALL_TARGET_CMDS)

$(eval $(generic-package))
