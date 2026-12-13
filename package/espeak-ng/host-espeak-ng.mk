################################################################################
#
# host-espeak-ng -- build-time companion for the espeak-ng target package
# (same directory; shared base-name body variables come from espeak-ng.mk,
# which sorts first: VERSION/SITE/SITE_METHOD/LICENSE/LICENSE_FILES/
# AUTORECONF are identical by definition -- same source, same version).
# Variant-specific settings use the HOST_ESPEAK_NG_* prefix, per the
# package/autoconf/autoconf.mk pattern (HOST_AUTOCONF_DEPENDENCIES etc.).
#
# Instruction 43 B2 (2026-12-12): the target build's all-local compiles
# espeak-ng's phoneme/intonation tables and dictionaries by RUNNING the
# espeak-ng binary (--compile-*). A cross-built i586 binary cannot run on
# the x86_64 builder: b2test run 3 died with "src/espeak-ng: cannot execute:
# required file not found" -- interpreter /lib/ld-musl-i386.so.1 absent on
# the host (no qemu, no binfmt handler, no 32-bit libs; verified 2026-12-12).
#
# So the target package depends on this native (x86_64) espeak-ng and its
# recipe redirects the --compile-* invocations to $(HOST_DIR)/bin/espeak-ng
# (POST_PATCH sed hook in espeak-ng.mk, asserted by grep). The table files
# written are data, and i386/x86_64 share the little-endian layout, so
# host-compiled tables are format-identical to a target-side build. Same
# pattern Debian uses: espeak-ng-data is built with a native toolchain and
# shipped separately.
#
# This host build carries the same two fixes as the target (both hit a
# native build equally): the AUTHORS/NEWS canonical files AM_INIT_AUTOMAKE
# requires, and the command-line drop of upstream's hardcoded -static on
# speak-ng (Makefile.am:265) against the shared-only host library. Its own
# all-local then compiles the tables natively -- a free smoke test that the
# tables build at all.
#
# Layout note: this buildroot has NO package/host-* dirs -- host packages
# live in plain dirs with base-name body variables (package/m4/m4.mk,
# package/autoconf/autoconf.mk). A package/host-espeak-ng/ dir would derive
# pkgname "host-espeak-ng" -> target "host-host-espeak-ng" (b2test run 4
# caught exactly that: "No rule to make target 'host-espeak-ng'").
################################################################################

# Dependencies: the autoreconf trio. (host-skeleton etc. are added by the
# framework for host packages.) Deliberately NOT including host-espeak-ng
# itself -- the target's ESPEAK_NG_DEPENDENCIES carries that edge; the
# prefixes differ (ESPEAK_NG_ vs HOST_ESPEAK_NG_), so no cycle.
HOST_ESPEAK_NG_DEPENDENCIES = host-autoconf host-automake host-libtool

# Same override as the target: drop upstream's -static on speak-ng.
HOST_ESPEAK_NG_MAKE_OPTS = src_speak_ng_LDFLAGS=-lm

define HOST_ESPEAK_NG_MKDIR_M4
	mkdir -p $(@D)/m4
endef
HOST_ESPEAK_NG_POST_PATCH_HOOKS += HOST_ESPEAK_NG_MKDIR_M4

define HOST_ESPEAK_NG_TOUCH_STANDARD_FILES
	touch $(@D)/AUTHORS $(@D)/NEWS
endef
HOST_ESPEAK_NG_POST_PATCH_HOOKS += HOST_ESPEAK_NG_TOUCH_STANDARD_FILES

$(eval $(host-autotools-package))