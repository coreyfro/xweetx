################################################################################
#
# sugar-activity-maze
#
################################################################################

SUGAR_ACTIVITY_MAZE_VERSION = v32
SUGAR_ACTIVITY_MAZE_SITE = https://github.com/sugarlabs/maze-activity.git
SUGAR_ACTIVITY_MAZE_SITE_METHOD = git
SUGAR_ACTIVITY_MAZE_LICENSE = GPL-3.0+
SUGAR_ACTIVITY_MAZE_LICENSE_FILES = COPYING
SUGAR_ACTIVITY_MAZE_DEPENDENCIES = $(OLPC_ACTIVITY_DEPENDENCIES)
SUGAR_ACTIVITY_MAZE_INSTALL_TARGET_CMDS = $(OLPC_ACTIVITY_INSTALL_TARGET_CMDS)

$(eval $(generic-package))
