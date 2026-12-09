################################################################################
#
# Shared parts of the Sugar activity recipes (v0.1: WP-12's reference activities)
#
################################################################################

# Each activity recipe is a generic-package fetched by git from its sugarlabs tag, and installed by
# package/olpc-install-activity.sh the way Sugar's bundlebuilder installs a bundle (translations compiled, bytecode
# compiled, prebuilt binaries for other machines dropped). A recipe sets:
#   <PKG>_VERSION = <tag>, <PKG>_SITE = https://github.com/sugarlabs/<repo>.git, <PKG>_SITE_METHOD = git,
#   <PKG>_LICENSE(_FILES), <PKG>_DEPENDENCIES = $(OLPC_ACTIVITY_DEPENDENCIES) [+ its own],
#   <PKG>_INSTALL_TARGET_CMDS = $(OLPC_ACTIVITY_INSTALL_TARGET_CMDS) [+ its own build of native code, if any].
# This file is included from external.mk before the package recipes, so the variables exist when they are read.
OLPC_ACTIVITY_DEPENDENCIES = host-gettext host-python3 python3 sugar-toolkit-gtk3

define OLPC_ACTIVITY_INSTALL_TARGET_CMDS
	$(BR2_EXTERNAL_OLPC_MODERN_PATH)/package/olpc-install-activity.sh $(@D) $(TARGET_DIR) $(HOST_DIR)
endef
