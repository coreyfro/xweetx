# Shared Python 2 settings first, then every package recipe.
include $(BR2_EXTERNAL_OLPC_MODERN_PATH)/package/olpc-python2.mk
include $(sort $(wildcard $(BR2_EXTERNAL_OLPC_MODERN_PATH)/package/*/*.mk))
