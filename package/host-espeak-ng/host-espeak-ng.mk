################################################################################
#
# host-espeak-ng
#
# Instruction 43 B2 (2026-12-12): build-time companion for the espeak-ng
# target package. The target build's all-local compiles espeak-ng's phoneme
# tables, intonation tables and dictionaries by RUNNING the espeak-ng binary
# (--compile-*). A cross-built i586 binary cannot run on the x86_64 builder:
# b2test run 3 died with "src/espeak-ng: cannot execute: required file not
# found" -- the binary's interpreter /lib/ld-musl-i386.so.1 does not exist on
# the host (no qemu, no binfmt handler, no 32-bit libs; verified 2026-12-12).
#
# So the target package builds this native (x86_64) espeak-ng of the SAME
# version and redirects its --compile-* invocations to $(HOST_DIR)/bin/
# espeak-ng (see the POST_PATCH hook in espeak-ng.mk). The table files the
# compiler writes are data, not code, and i386/x86_64 share the little-endian
# layout, so host-compiled tables are byte-identical in format to what a
# target-side build would produce. Same pattern Debian uses: espeak-ng-data
# is built with a native toolchain and shipped as a separate artifact.
#
# The host build carries the same two fixes as the target recipe (both hit a
# native build equally): the AUTHORS/NEWS canonical files AM_INIT_AUTOMAKE
# requires, and the command-line drop of upstream's hardcoded -static on
# speak-ng (Makefile.am:265) against the shared-only host library. Its own
# all-local then compiles the tables natively -- a free smoke test that the
# tables build at all.
################################################################################

HOST_ESPEAK_NG_VERSION = 1.52.0
HOST_ESPEAK_NG_SITE = https://github.com/espeak-ng/espeak-ng.git
HOST_ESPEAK_NG_SITE_METHOD = git
HOST_ESPEAK_NG_LICENSE = GPL-3.0+ (components: BSD-2-Clause, Apache-2.0, UCD)
HOST_ESPEAK_NG_LICENSE_FILES = COPYING COPYING.BSD2 COPYING.APACHE COPYING.UCD
HOST_ESPEAK_NG_DEPENDENCIES = host-autoconf host-automake host-libtool
HOST_ESPEAK_NG_AUTORECONF = YES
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