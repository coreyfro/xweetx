################################################################################
#
# abiword
#
# Instruction 43 B5 (2026-12-13): AbiWord for the Write stack, into the v02
# line. The Write activity embeds AbiWord through GObject introspection
# (write-activity widgets.py: gi.require_version('Abi', '2.9') with a '3.0'
# fallback; DocumentView(Abi.Widget)), so the deliverable is libabiword-3.0 +
# the Abi-3.0 typelib, built with introspection on.
#
# Version/source: 3.0.8 (2026-02-18) is the current stable; upstream moved to
# GNOME's GitLab (gitlab.gnome.org/World/AbiWord), and the release tag
# archive below is what the recipe fetches (seeded into smarty's DL_DIR; the
# URL is stable per tag). 3.0.8 is the GTK+3 line (configure.ac:
# gtk+-3.0 >= 3.0.8), so the image keeps GTK 3 only -- no libgtk2 needed.
#
# Build-system notes (all recorded per A-31 -- these are build-option/dependency
# fixes, nothing user-visible beyond the item itself):
# - The tag archive carries NO generated configure and no m4/ dir: autoreconf
#   runs (AUTORECONF=YES) after a POST_EXTRACT hook that (a) copies the
#   autoconf-archive macros into m4/ -- configure.ac uses AX_CXX_COMPILE_STDCXX_11
#   (mandatory C++11) and friends, which live in host-autoconf-archive -- and
#   (b) declares AC_CONFIG_MACRO_DIRS([m4]) so aclocal finds them, and (c) runs
#   upstream's autogen-common.sh, which generates the plugin m4 fragments
#   configure.ac includes.
# - Attempt 2 (2026-12-13) died in autoreconf: libtoolize refuses when
#   AC_CONFIG_MACRO_DIRS([m4]) and the FIRST -I dir of ACLOCAL_AMFLAGS differ
#   ("AC_CONFIG_MACRO_DIRS([m4]) conflicts with ACLOCAL_AMFLAGS=-I .." -- the
#   trailing dot of the message is the sentence period; the real value was ".").
#   Upstream's Makefile.am ships ACLOCAL_AMFLAGS = -I . (the hook's symlinks
#   from autogen-common.sh put plugin .m4 files in the top dir, so "-I ." must
#   stay). Fix: rewrite the line to ACLOCAL_AMFLAGS = -I m4 -I . -- first -I
#   matches AC_CONFIG_MACRO_DIRS (libtoolize ok), and aclocal still sees both
#   m4/ and the top dir. Idempotent; recorded per A-31 (build-option fix).
# - Attempt 3 died in configure: AX_BOOST_BASE([1.40.0]) is unconditional and
#   fatal ("`boost' not found"). Boost IS needed -- 50 source files include
#   boost/{bind,function,shared_ptr}.hpp -- but header-only: no Makefile.am
#   links a boost library and configure.ac has no BOOST_LIBS. So: BR2_PACKAGE_BOOST
#   with NO sub-library selected (Buildroot builds headers only; its own
#   BOOST_REMOVE_TARGET_LIBRARIES hook keeps libboost_* off the target), found
#   via --with-boost=$(STAGING_DIR)/usr (the macro's --with-boost path checks
#   <prefix>/include; the lib-dir probe inside stays empty, which is correct --
#   nothing links). Recorded per A-31 (dependency fix inside an approved item).
#   Cost on the record: ~90 MB of unused boost headers land in this experimental
#   flavour's target; trimming before any fold into v02 is the architect's.
# - Attempt 4 died compiling AbiWord's bundled goffice (goffice-bits):
#   go-combo-box.c:176 assigns g_object_ref() of a GtkWidget* to a GObject*,
#   and glib >= 2.76's type-preserving g_object_ref macro (glib_typeof, in our
#   sysroot's gobject.h:533) makes the ref return GtkWidget* -- an
#   incompatible-pointer assignment, a hard error under GCC 14. Fix: the
#   G_OBJECT() cast the code always meant (package patch 0001; same pointer,
#   no runtime change). Recorded per A-31 (build-compat fix inside an approved
#   item). The only such site in goffice-bits: goffice-gtk.c:188 refs
#   GdkPixbuf* into GdkPixbuf* (types match, compiled clean), and the
#   goffice-bits2 copy of go-combo-box.c does not contain the line at all
#   (both verified on smarty, 2026-12-13).
# - Attempt 5 died in AbiWord's own C++ (ut_jpeg.cpp:105): _jpegFillInputBuffer
#   returns libjpeg's boolean, which jmorecfg.h types as an ENUM under C++
#   (the int typedef is the C branch), so the bare "return 1;" is an invalid
#   int->enum conversion under GCC 14. "return TRUE;" is no fix either: glib.h
#   (included first via ut_bytebuf.h -> libgsf) defines TRUE as the macro
#   (!FALSE), a C++ bool -- also an invalid conversion to the enum (both
#   failure modes reproduced and verified on the target toolchain). Fix:
#   static_cast<boolean>(1) -- explicit, valid whichever branch typed boolean
#   or what TRUE expands to; the file already uses this cast idiom at lines
#   164/192 (package patch 0002; object compiles clean under the v02write
#   cross toolchain). Recorded per A-31 (build-compat fix, no runtime change).
# - Plugins: the item says "minimal plugins". The core impexp filters cover
#   AbiWord-native/RTF/HTML/text; the plugins covering Write's remaining mime
#   types are enabled explicitly: opendocument (odt) and loadbindings
#   (AbiWordActivity.py calls com.abisource.abiword.loadbindings.fromURI at
#   startup). Everything else (collab, openxml, wordperfect, latex, ...) stays
#   out. rsvg was dropped (attempt 8, 2026-12-13): plugins/rsvg/plugin.m4
#   blanks enable_rsvg and skips PKG_CHECK_MODULES(RSVG) whenever TOOLKIT=gtk
#   ("rsvg plugin: not needed with gtk"), so listing it builds AbiRSVG.cpp
#   with empty RSVG_CFLAGS -- attempt 7 died there (glib.h not found). Under
#   gtk, SVG rendering goes through gdk-pixbuf's librsvg loader (both in the
#   image; gdk-pixbuf loader registration to be verified on the card).
# - Spell checking: off by absence -- enchant is not in the tree and abiword
#   auto-detects it (configure.ac PKG_CHECK_EXISTS). Recorded for the report;
#   adding a spell engine later is an architect decision.
# - gtk+-unix-print-3.0 and x11 pc files: both ARE in this tree's staging
#   (verified 2026-12-13 against output/xo1-v02read), so configure.ac's
#   requirement list stands unpatched.
################################################################################

ABIWORD_VERSION = 3.0.8
ABIWORD_SITE = https://gitlab.gnome.org/World/AbiWord/-/archive/release-3.0.8
ABIWORD_SOURCE = AbiWord-release-$(ABIWORD_VERSION).tar.gz
ABIWORD_LICENSE = GPL-2.0
ABIWORD_LICENSE_FILES = COPYING
ABIWORD_INSTALL_STAGING = YES
ABIWORD_DEPENDENCIES = \
	host-pkgconf host-autoconf-archive \
	libgtk3 librsvg-legacy gsf wv libxslt libjpeg libfribidi boost \
	gobject-introspection
ABIWORD_AUTORECONF = YES
# N58: the plugin list is a variable so BR2_PACKAGE_ABIWORD_COLLAB can append
# "collab" without touching the line below (default off keeps the frozen
# v0.1 configure line byte-identical).
ABIWORD_PLUGINS = opendocument loadbindings
ABIWORD_CONF_OPTS = \
	--enable-introspection=yes \
	--disable-default-plugins \
	--enable-plugins="$(ABIWORD_PLUGINS)" \
	--with-boost=$(STAGING_DIR)/usr \
	--disable-static \
	--disable-dependency-tracking

# N58 (A-246; v0.2): the collab plugin carries Write's share commands
# (com.abisource.abiword.abicollab.olpc offerTube/joinTube/buddyJoined ->
# plugins/collab/backends/sugar/unix/SugarUnixAccountHandler.cpp); without it
# a shared Write document opens its tube and nobody uses it (A-246 finding 1).
# Default off: the frozen v0.1 recipe builds byte-identically (ABIWORD_PLUGINS
# keeps its literal value). When on, ONLY the sugar backend is enabled --
# telepathy/xmpp auto-enable wherever their libs are present, tcp/service
# hard-require asio (not in the tree; plugin.m4 errors out when probed), and
# sip/fake are debug-only, so all six get an explicit --disable. Verified
# against 3.0.8's plugins/collab/plugin.m4 + configure.ac's plugin-list loop
# (--enable-plugins sets enable_collab=yes; backends gate on their own flags).
ifeq ($(BR2_PACKAGE_ABIWORD_COLLAB),y)
ABIWORD_PLUGINS += collab
ABIWORD_DEPENDENCIES += dbus-glib
ABIWORD_CONF_OPTS += \
	--enable-collab-backend-sugar=yes \
	--disable-collab-backend-telepathy \
	--disable-collab-backend-xmpp \
	--disable-collab-backend-tcp \
	--disable-collab-backend-service \
	--disable-collab-backend-sip \
	--disable-collab-backend-fake
endif

# Runs in the extract step, before AUTORECONF_HOOK (which runs at configure
# time): stage the autoconf-archive macros, declare the macro dir, align
# ACLOCAL_AMFLAGS with it (libtoolize conflict fix, attempt 2), and run
# upstream's plugin-m4 generator. Idempotent.
define ABIWORD_PREPARE_AUTORECONF
	mkdir -p $(@D)/m4
	cp $(HOST_DIR)/share/autoconf-archive/*.m4 $(@D)/m4/
	grep -q AC_CONFIG_MACRO_DIRS $(@D)/configure.ac || \
		echo 'AC_CONFIG_MACRO_DIRS([m4])' >> $(@D)/configure.ac
	sed -i 's/^ACLOCAL_AMFLAGS[ 	]*=.*/ACLOCAL_AMFLAGS = -I m4 -I ./' $(@D)/Makefile.am
	(cd $(@D) && ./autogen-common.sh)
endef
ABIWORD_POST_EXTRACT_HOOKS += ABIWORD_PREPARE_AUTORECONF

$(eval $(autotools-package))