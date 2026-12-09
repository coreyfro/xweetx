################################################################################
#
# sugar-activity-paint
#
################################################################################

SUGAR_ACTIVITY_PAINT_VERSION = v72
SUGAR_ACTIVITY_PAINT_SITE = https://github.com/sugarlabs/paint-activity.git
SUGAR_ACTIVITY_PAINT_SITE_METHOD = git
SUGAR_ACTIVITY_PAINT_LICENSE = GPL-2.0+
SUGAR_ACTIVITY_PAINT_LICENSE_FILES = COPYING
SUGAR_ACTIVITY_PAINT_DEPENDENCIES = $(OLPC_ACTIVITY_DEPENDENCIES)

# Paint's flood fill is a small Python C extension (fill/*.c, only Python.h needed). Upstream ships prebuilt blobs for
# other machines, which the installer drops; fill/__init__.py tries every subdirectory of fill/, so build one for the
# XO into fill/xo_py3/. Without it Paint falls back to a much slower Python fill.
define SUGAR_ACTIVITY_PAINT_BUILD_CMDS
	mkdir -p $(@D)/fill/xo_py3
	$(TARGET_CC) $(TARGET_CFLAGS) -fPIC -shared \
		-I$(STAGING_DIR)/usr/include/python$(PYTHON3_VERSION_MAJOR) \
		$(@D)/fill/fill.c $(@D)/fill/eggfill.c $(@D)/fill/fillmodule.c \
		$(TARGET_LDFLAGS) -o $(@D)/fill/xo_py3/_fill.so
	touch $(@D)/fill/xo_py3/__init__.py
endef

define SUGAR_ACTIVITY_PAINT_INSTALL_TARGET_CMDS
	$(OLPC_ACTIVITY_INSTALL_TARGET_CMDS)
	$(INSTALL) -D -m 0755 $(@D)/fill/xo_py3/_fill.so \
		$(TARGET_DIR)/usr/share/sugar/activities/Paint.activity/fill/xo_py3/_fill.so
	touch $(TARGET_DIR)/usr/share/sugar/activities/Paint.activity/fill/xo_py3/__init__.py
endef

$(eval $(generic-package))
