################################################################################
#
# sugar-zygote -- WP-13 resident activity preloader (D21 prototype, D26
# proof -- A-98; Instruction 44 N25). First-party code, no upstream
# tarball: the gl-none pattern (empty SOURCE, generic-package, no .hash)
# with a build step, per the xo-power/powstatd precedent -- the C client is
# compiled by the image's own toolchain at build time.
#
# The shipped client is tools/wp13-zygote/sugar-activity3.c compiled by
# $(TARGET_CC) $(TARGET_CFLAGS) (N67/A-267: the client moved from Python to
# C for startup; the D26 re-proof of 2026-12-29 covers the compiled bytes --
# workshop/reports/d26-zygote-proof-c-client-2026-12-29.md records the
# toolchain, the exact flags and the sha256). The miss-path wrapper
# tools/wp13-zygote/sugar-activity3.py is the byte copy of the Python client
# the original D26 proved ALL-PASS on nine activities
# (workshop/reports/d26-zygote-proof-2026-12-16.md); zygote.py is that
# proof's server, unchanged. Do not edit sugar-activity3.c,
# sugar-activity3.py or zygote.py here and do not copy them elsewhere -- a
# change invalidates the proof and must re-run D26 first. (Buildroot strips
# the binary at target-finalize -- symbols only, code untouched; the proof
# records the pre-strip compiled output.) The session starter (sugar-zygote)
# is new N25 code: idempotent, and its socket formula matches the client's
# default (/tmp/sugar-zygote-<euid>.sock). The session watcher
# (sugar-zygote-watch, N65/A-267) is first-party session code too -- NOT part
# of the D26-proven bytes; it retimes WHEN the starter runs (after Home is up,
# with jarabe's environment; a shell script that execs it) and is proven by the N65 VM proof
# (3+3 boots, time to Home unchanged; launch before listen works, launch
# after is a hit), not by D26.
#
# The client REPLACES sugar-toolkit-gtk3's two-line /usr/bin/sugar-activity3
# wrapper (D26: drop-in, same contract -- the shell spawns activities through
# sugar-toolkit-gtk3's activityfactory.py). Depending on the toolkit
# guarantees install order: the toolkit's wrapper lands first, this package's
# client overwrites it. build.sh's v02zy probe greps the installed file for
# the client's "zygote hit" marker -- present in the compiled binary's
# read-only data, stripped or not -- so a wrapper-over-client regression
# fails the build instead of shipping silently.
#
# Licence: first-party code for this project; GPL-2.0+ like the sugar
# packages it extends (no upstream COPYING to ship, gl-none precedent).
#
################################################################################

SUGAR_ZYGOTE_SOURCE =
SUGAR_ZYGOTE_VERSION = 1
SUGAR_ZYGOTE_LICENSE = GPL-2.0+
SUGAR_ZYGOTE_DEPENDENCIES = sugar-toolkit-gtk3 sugar3 python3

define SUGAR_ZYGOTE_BUILD_CMDS
	mkdir -p $(@D)/build
	$(TARGET_CONFIGURE_OPTS) $(TARGET_CC) $(TARGET_CFLAGS) -Wall \
		-o $(@D)/build/sugar-activity3 \
		$(BR2_EXTERNAL_OLPC_MODERN_PATH)/tools/wp13-zygote/sugar-activity3.c
endef

define SUGAR_ZYGOTE_INSTALL_TARGET_CMDS
	$(INSTALL) -D -m 0755 $(@D)/build/sugar-activity3 \
		$(TARGET_DIR)/usr/bin/sugar-activity3
	$(INSTALL) -D -m 0755 $(BR2_EXTERNAL_OLPC_MODERN_PATH)/tools/wp13-zygote/sugar-activity3.py \
		$(TARGET_DIR)/usr/bin/sugar-activity3.py
	$(INSTALL) -D -m 0755 $(BR2_EXTERNAL_OLPC_MODERN_PATH)/tools/wp13-zygote/zygote.py \
		$(TARGET_DIR)/usr/lib/sugar-zygote/zygote.py
	$(INSTALL) -D -m 0755 $(BR2_EXTERNAL_OLPC_MODERN_PATH)/package/sugar-zygote/sugar-zygote \
		$(TARGET_DIR)/usr/bin/sugar-zygote
	$(INSTALL) -D -m 0755 $(BR2_EXTERNAL_OLPC_MODERN_PATH)/package/sugar-zygote/sugar-zygote-watch \
		$(TARGET_DIR)/usr/bin/sugar-zygote-watch
endef

$(eval $(generic-package))