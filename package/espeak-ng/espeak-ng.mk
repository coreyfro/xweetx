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
# just-built target src/espeak-ng (--compile-*) on the build host: an i586
# binary running natively on the x86_64 builder. The compiled tables land in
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
ESPEAK_NG_DEPENDENCIES = host-autoconf host-automake host-libtool
ESPEAK_NG_AUTORECONF = YES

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

$(eval $(autotools-package))