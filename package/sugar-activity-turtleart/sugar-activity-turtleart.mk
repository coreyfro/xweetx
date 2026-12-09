################################################################################
#
# sugar-activity-turtleart
#
################################################################################

SUGAR_ACTIVITY_TURTLEART_VERSION = v220
SUGAR_ACTIVITY_TURTLEART_SITE = https://github.com/sugarlabs/turtleart-activity.git
SUGAR_ACTIVITY_TURTLEART_SITE_METHOD = git
SUGAR_ACTIVITY_TURTLEART_LICENSE = MIT, GPL-2.0+, GPL-3.0+, LGPL-2.0+, LGPL-2.1+
SUGAR_ACTIVITY_TURTLEART_LICENSE_FILES = COPYING COPYING.GPLv2 COPYING.GPLv3 COPYING.LGPLv2 COPYING.LGPLv2.1
SUGAR_ACTIVITY_TURTLEART_DEPENDENCIES = $(OLPC_ACTIVITY_DEPENDENCIES) gstreamer1 gst1-plugins-base
SUGAR_ACTIVITY_TURTLEART_INSTALL_TARGET_CMDS = $(OLPC_ACTIVITY_INSTALL_TARGET_CMDS)

$(eval $(generic-package))
