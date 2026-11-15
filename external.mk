# Shared Python 2 settings first, then every package recipe.
include $(BR2_EXTERNAL_OLPC_MODERN_PATH)/package/olpc-python2.mk
include $(sort $(wildcard $(BR2_EXTERNAL_OLPC_MODERN_PATH)/package/*/*.mk))

# Overrides for Buildroot's own packages (their CONF_OPTS are expanded when the configure step runs,
# so appending here, after their recipes, takes effect).
# xapian-core enables SSE2 floating point on x86 by default; the XO-1's Geode LX has no SSE, so the
# datastore (Journal) died with "Illegal instruction" (QEMU -cpu pentium2, 2026-11-15; check-elf.sh: 8375
# SSE instructions in libxapian).
ifeq ($(BR2_x86_geode),y)
XAPIAN_CONF_OPTS += --disable-sse
endif
