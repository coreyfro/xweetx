################################################################################
#
# espeak-ng
#
# Instruction 43 B2 (2026-12-12, A-30 "approved as (A), with a check first"):
# the speech library Sugar 0.122 needs. The check (sugar-toolkit-gtk3 0.122
# src/sugar3/speech.py:34-37): SpeechManager.enabled() runs
# Gst.parse_launch('espeak') -- the GStreamer 'espeak' element, i.e.
# gst-plugins-espeak (recipe alongside), NOT espeak directly and NOT legacy
# espeak 1.48 (the plugin includes <espeak-ng/speak_lib.h> and its
# configure.ac hard-requires libespeak-ng).
#
# Upstream ships no generated configure (autogen.sh: aclocal -I m4,
# libtoolize, autoheader, automake --add-missing, autoconf), so
# AUTORECONF = YES; the m4/ dir is created in a post-patch hook (autogen.sh
# does mkdir -p m4 too; the tarball/git tree has none).
#
# all-local compiles the phoneme tables and dictionaries by RUNNING the
# espeak-ng binary (--compile-*). A cross-built i586 binary CANNOT run on
# the x86_64 builder (b2test run 3: "cannot execute: required file not
# found" -- interpreter /lib/ld-musl-i386.so.1 absent on the host), so the
# compiler is the host-espeak-ng companion package (same version, native
# x86_64): a POST_PATCH hook below redirects the five --compile-* invocations
# in Makefile.am to $(HOST_DIR)/bin/espeak-ng, asserted by grep. The tables
# written are data with an arch-independent (little-endian both ways) format.
# The compiled tables land in
# /usr/share/espeak-ng-data via install-data-hook; the library carries
# PATH_ESPEAK_DATA pointing there. The CLI binaries (espeak-ng, speak-ng)
# come along with no audio backend configured (pcaudiolib/sonic absent) --
# harmless, a few hundred KB; the size delta is recorded in the B2 report.
################################################################################

ESPEAK_NG_VERSION = 1.52.0
ESPEAK_NG_SITE = https://github.com/espeak-ng/espeak-ng.git
ESPEAK_NG_SITE_METHOD = git
ESPEAK_NG_LICENSE = GPL-3.0+ (components: BSD-2-Clause, Apache-2.0, UCD)
ESPEAK_NG_LICENSE_FILES = COPYING COPYING.BSD2 COPYING.APACHE COPYING.UCD
ESPEAK_NG_DEPENDENCIES = \
	host-autoconf host-automake host-libtool host-espeak-ng
ESPEAK_NG_AUTORECONF = YES

# b2test failure 2026-12-13 (run 5, first wall past the build): gst-plugins-espeak's
# configure died "ld: cannot find -lespeak-ng" -- this buildroot's pkg-generic.mk
# defaults $(PKG)_INSTALL_STAGING ?= NO (line ~890; staging install is opt-in, target
# installs go straight from the build dir), so libespeak-ng.so never reached the sysroot
# even though the dependency order was right. Libraries another package's configure
# links against must stage: gstreamer1/gst1-plugins-base set INSTALL_STAGING = YES for
# the same reason. With YES the flow becomes build -> install to staging -> target
# installed from staging (pkg-generic.mk lines ~896-915), and the stale .stamp_installed
# re-runs because its new prerequisite (.stamp_staging_installed) is newer.
ESPEAK_NG_INSTALL_STAGING = YES

# autogen.sh's "mkdir -p m4" equivalent: AC_CONFIG_MACRO_DIR([m4]) needs the
# dir to exist before aclocal runs (the tree ships no m4/).
define ESPEAK_NG_MKDIR_M4
	mkdir -p $(@D)/m4
endef
ESPEAK_NG_POST_PATCH_HOOKS += ESPEAK_NG_MKDIR_M4

# b2test failure 2026-12-12 (first run): automake aborted autoreconf with
# "required file './AUTHORS' not found" and "'./NEWS' not found". Mechanism:
# configure.ac line 3 is AM_INIT_AUTOMAKE() with no `foreign' -> GNU-conformity
# canonical files required; the git tree 1.52.0 ships neither (nothing in-tree
# references them either). Verified fix on smarty 2026-12-12 23:0x UTC: both
# files existing (empty) beforehand -> autoreconf -ivf rc=0, configure +
# Makefile.in generated with the same host tools. Post-patch hook: AUTORECONF
# runs after the patch step, so the files exist in time.
define ESPEAK_NG_TOUCH_STANDARD_FILES
	touch $(@D)/AUTHORS $(@D)/NEWS
endef
ESPEAK_NG_POST_PATCH_HOOKS += ESPEAK_NG_TOUCH_STANDARD_FILES

# b2test failure 2026-12-12 (run 2): upstream Makefile.am:265 hardcodes
# "-static" into src/speak-ng's LDFLAGS (upstream distro ships a fully
# static speak-ng). Here libespeak-ng is shared-only (.la resolves to
# .so), so ld refuses: "attempted static link of dynamic object
# src/.libs/libespeak-ng.so". The main src/espeak-ng binary carries no
# such flag and linked fine. Fix via command-line override (same
# mechanism as gst-plugins-espeak's ESPEAK_LIBS; expansion verified at
# pkg-autotools.mk:269 -- $(PKG)_MAKE_OPTS lands on the make command
# line, which overrides makefile assignments); -lm kept as upstream.
ESPEAK_NG_MAKE_OPTS = src_speak_ng_LDFLAGS=-lm

# Redirect every data-compilation invocation from the target binary (cannot
# run on the build host) to the native host-espeak-ng companion. Two textual
# forms exist in Makefile.am 1.52.0 (verified by grep, 2026-12-12):
#   " src/espeak-ng --compile..."   (phonemes.stamp, mbrola rules)
#   " ../src/espeak-ng --compile..." (dict rules, after "cd dictsource")
# The trailing grep asserts at least one redirect landed: if a version bump
# changes the invocation form, the build fails HERE loudly instead of running
# an unrunnable i386 binary. $(HOST_DIR) and $(@D) expand in hook context
# (the m4/touch hooks above prove it); host-espeak-ng is a hard dependency,
# so the native binary exists before all-local runs inside the build.
define ESPEAK_NG_USE_HOST_COMPILER
	sed -i -e 's| src/espeak-ng --compile| $(HOST_DIR)/bin/espeak-ng --compile|g' \
	       -e 's| \.\./src/espeak-ng --compile| $(HOST_DIR)/bin/espeak-ng --compile|g' \
	       $(@D)/Makefile.am
	grep -q '$(HOST_DIR)/bin/espeak-ng --compile' $(@D)/Makefile.am
endef
ESPEAK_NG_POST_PATCH_HOOKS += ESPEAK_NG_USE_HOST_COMPILER

$(eval $(autotools-package))