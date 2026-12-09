################################################################################
#
# sugar-activity-chat
#
################################################################################

SUGAR_ACTIVITY_CHAT_VERSION = v86
SUGAR_ACTIVITY_CHAT_SITE = https://github.com/sugarlabs/chat.git
SUGAR_ACTIVITY_CHAT_SITE_METHOD = git
SUGAR_ACTIVITY_CHAT_LICENSE = GPL-2.0+
SUGAR_ACTIVITY_CHAT_LICENSE_FILES = COPYING
SUGAR_ACTIVITY_CHAT_DEPENDENCIES = $(OLPC_ACTIVITY_DEPENDENCIES) gstreamer1
SUGAR_ACTIVITY_CHAT_INSTALL_TARGET_CMDS = $(OLPC_ACTIVITY_INSTALL_TARGET_CMDS)

$(eval $(generic-package))
