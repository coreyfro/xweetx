################################################################################
#
# gst-plugins-espeak
#
# Instruction 43 B2 (2026-12-12, A-30): the GStreamer 'espeak' element that
# Sugar 0.122's SpeechManager runs (src/sugar3/speech.py:34-37,
# Gst.parse_launch('espeak')). Upstream: sugarlabs/gst-plugins-espeak, v0.6.0
# is also the newest commit on master (2023-06-20), so there is no newer
# snapshot to wait for. It links libespeak-ng directly (configure.ac
# AC_CHECK_LIB(espeak-ng, espeak_Initialize); src/espeak.c includes
# <espeak-ng/speak_lib.h>), hence the espeak-ng recipe alongside and the
# hard dependency.
#
# Upstream link bug, unfixed at v0.6.0: configure.ac checks for libespeak-ng
# but never substitutes ESPEAK_LIBS, and src/Makefile.am links
# $(ESPEAK_LIBS) -- empty. libtool's -module lets the .so build with
# undefined espeak_* symbols, which then fail at dlopen time in any process
# that has not loaded libespeak-ng itself (i.e. Sugar). Fix without patching
# generated files: pass ESPEAK_LIBS through MAKE_OPTS (the default
# autotools BUILD_CMDS expands $(PKG)_MAKE_OPTS into the make invocation,
# and a command-line variable overrides the empty makefile one). The
# headers need no ESPEAK_CFLAGS: espeak-ng installs speak_lib.h under
# $(includedir)/espeak-ng/, reachable through the cross toolchain's sysroot.
# Verify after the build: readelf -d on libgstespeak.so must show
# NEEDED libespeak-ng.so.1 (B2 report records the evidence).
#
# No generated configure ships either (autogen.sh); AUTORECONF = YES.
################################################################################

GST_PLUGINS_ESPEAK_VERSION = v0.6.0
GST_PLUGINS_ESPEAK_SITE = https://github.com/sugarlabs/gst-plugins-espeak.git
GST_PLUGINS_ESPEAK_SITE_METHOD = git
GST_PLUGINS_ESPEAK_LICENSE = LGPL-2.0+
GST_PLUGINS_ESPEAK_LICENSE_FILES = COPYING
GST_PLUGINS_ESPEAK_DEPENDENCIES = \
	espeak-ng gstreamer1 gst1-plugins-base \
	host-autoconf host-automake host-libtool host-pkgconf
GST_PLUGINS_ESPEAK_AUTORECONF = YES
GST_PLUGINS_ESPEAK_MAKE_OPTS = ESPEAK_LIBS=-lespeak-ng

$(eval $(autotools-package))