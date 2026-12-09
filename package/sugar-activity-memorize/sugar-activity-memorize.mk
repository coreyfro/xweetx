################################################################################
#
# sugar-activity-memorize
#
################################################################################

SUGAR_ACTIVITY_MEMORIZE_VERSION = v59
SUGAR_ACTIVITY_MEMORIZE_SITE = https://github.com/sugarlabs/memorize-activity.git
SUGAR_ACTIVITY_MEMORIZE_SITE_METHOD = git
SUGAR_ACTIVITY_MEMORIZE_LICENSE = GPL-2.0+, GPL-3.0+
SUGAR_ACTIVITY_MEMORIZE_LICENSE_FILES = COPYING
SUGAR_ACTIVITY_MEMORIZE_DEPENDENCIES = $(OLPC_ACTIVITY_DEPENDENCIES)
SUGAR_ACTIVITY_MEMORIZE_INSTALL_TARGET_CMDS = $(OLPC_ACTIVITY_INSTALL_TARGET_CMDS)

$(eval $(generic-package))
