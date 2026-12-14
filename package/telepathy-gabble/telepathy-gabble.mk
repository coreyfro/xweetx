################################################################################
#
# telepathy-gabble
#
################################################################################

# Instruction 43 B6 (approved 2026-12-13): the collaboration stack for Chat. Gabble is the
# XMPP connection manager Mission Control activates; with tp-glib + MC 5 + AccountManager +
# salut (link-local) already in v02, this completes the four-layer stack sugar3's telepathy.py
# speaks to. Chat itself stays the owner's to install (A-31: activities are content).
#
# BUILD SHAPE -- one recipe, bundled Wocky. The 18:05 scoping entry planned a separate
# telepathy-wocky package fetched from gitlab, but the release tarball SHIPS the wocky
# submodule (lib/ext/wocky, 335 files, configure pre-generated) and upstream defaults to
# building it (--enable-submodules defaults to yes; --disable-submodules is the opt-out).
# Bundled is the era-exact pairing, needs no gitlab fetch and no AUTORECONF, and keeps the
# recipe surface small. FALLBACK if this path fails twice (Rule 7): system wocky from the
# pinned git commit ff317a2783058e8e90fac21bd8ba18359c5401f9 (refs/heads/gabble-0.16 on
# gitlab.freedesktop.org, verified reachable from smarty 2026-12-13) + --disable-submodules.
#
# Deps (configure.ac PKG_CHECK_MODULES): glib (tree 2.86 -- configure.ac pins
# GLIB_VERSION_MAX_ALLOWED=2.30, keeping the 2013 code on old APIs), gmodule >= 2.30,
# dbus-1 >= 1.1.0 + dbus-glib >= 0.82 (via telepathy-glib), telepathy-glib >= 0.18
# (tree: 0.18.2), wocky (bundled, via its generated wocky-uninstalled.pc). AM_PATH_PYTHON(2.5):
# host python2, exactly like salut (the 271 .py files in the tarball are 2013-era; host-python2
# keeps them on the interpreter they were written for).
#
# CONDITIONAL deps -- attempt 1 wall (2026-12-13 20:22 PST): google-relay (default yes) demands
# libsoup-2.4 -- already in the tree (BR2_PACKAGE_LIBSOUP=y in the v02 config; 2.74.3 builds,
# the SOUP check PASSED). voip AND file-transfer (both default yes) gate a Jingle file transfer
# that demands libnice >= 0.0.11: NOT selected -> configure fatal, "Package 'nice' not found"
# (attempt 1 died HERE). The scoping record's "libsoup and libnice are optional; configure
# skips those paths without them" was WRONG for nice: the gate is the two enables, not the
# package's absence. Fix: --disable-voip (below), the supported opt-out -- it turns off the
# jingle-FT path and the NICE check together. Rejected alternative: BR2_PACKAGE_LIBNICE=y
# (in-tree, 0.1.21, meson, deps satisfied by v02) -- drags ICE/STUN machinery into the image
# for an out-of-scope feature; if voip/jingle-FT is ever wanted that is an image change
# (Rule 12) and libnice is the vehicle.
#
# CONF_OPTS rationale (attempt 1, 2026-12-13):
#   --disable-fatal-criticals    default is ON (fatal_criticals=yes in configure.ac): a critical
#                                warning would ABORT gabble at runtime. Against glib 2.86 with
#                                2013-era code that is a guaranteed crash loop; salut needed
#                                patch 0002 for the same hazard -- here configure covers it.
#   --disable-channel-type-call  voice/video call channel type; deps outside the tree, Chat is text.
#   --disable-voip               attempt-1 fix: voip+file-transfer default-on gates the Jingle
#                                file transfer that hard-requires libnice (see CONDITIONAL deps);
#                                Chat is text -- no voice/video path to lose.
#   --disable-plugins            gabble plugin API; nobody uses it (A-31).
#   --disable-coding-style-checks  style tooling not in the tree (salut precedent).
#   --disable-gtk-doc               gtk-doc not in the tree (salut precedent).
#   --disable-installed-tests       tests do not ship in the image.
#   (submodules left at the default yes; --with-ca-certificates left at default -- v02 ships
#    ca-certificates, revisit on the retry path if TLS discovery needs an explicit path.)
# CFLAGS: OLPC_LEGACY_CFLAGS demotes the GCC-14 hard errors for 2013-era C (olpc-python2.mk).

TELEPATHY_GABBLE_VERSION = 0.16.7
TELEPATHY_GABBLE_SITE = https://telepathy.freedesktop.org/releases/telepathy-gabble
TELEPATHY_GABBLE_LICENSE = LGPL-2.1+
TELEPATHY_GABBLE_LICENSE_FILES = COPYING
TELEPATHY_GABBLE_DEPENDENCIES = host-pkgconf host-python2 telepathy-glib dbus-glib \
	libxml2 sqlite gnutls
TELEPATHY_GABBLE_CONF_ENV = PYTHON=$(HOST_DIR)/bin/python2 CFLAGS="$(OLPC_LEGACY_CFLAGS)"
TELEPATHY_GABBLE_CONF_OPTS = --disable-fatal-criticals --disable-channel-type-call \
	--disable-voip --disable-plugins --disable-coding-style-checks --disable-gtk-doc \
	--disable-installed-tests

# Attempt 2 wall (2026-12-13 ~21:10 PST): gabble.manager -- the legacy managers-format
# descriptor installed to $(datadir)/telepathy/managers -- is GENERATED at build time by
# RUNNING the freshly built target binary src/write-mgr-file (data/Makefile.am:20, a
# noinst_PROGRAMS tool). On the cross host: "../src/write-mgr-file: cannot execute:
# required file not found" (i586 musl ELF; the host has no /lib/ld-musl-i386.so.1 and no
# binfmt) -- the same class as B2 run 3's data-table compiler. The tool never ships in
# the image; only the build step needs it to run. Fix: wrap the invocation in this
# build's own qemu user-mode emulator with -L pointing at the built target root for the musl
# interpreter; the binary's baked-in absolute rpaths resolve its libraries unchanged. Verified BY
# HAND on the attempt-2 tree before wiring: the wrapped invocation emitted a valid 116-line
# GKeyFile ([ConnectionManager] + [Protocol jabber] sections), rc=0, empty stderr. Rejected
# alternative: a native companion build (the B2 host-espeak-ng pattern) -- write-mgr-file links
# libgabble-convenience.a + wocky + tp-glib, i.e. nearly all of gabble natively.
#
# B12b wall (2026-12-14 ~05:35 PST, xo4v02 attempt 2): the emulator name is NOT universal --
# host-qemu provides the user-mode emulator for THIS target: qemu-i386 on i586, qemu-arm on
# armv7 (verified in both output trees' host/bin). The hardcoded qemu-i386 died on the ARM build
# with "qemu-i386: No such file or directory" (Error 127 at the gabble.manager rule). Fix: pick
# the emulator from the config in use (BR2_arm); ARM -> qemu-arm, otherwise qemu-i386 (the
# XO-1 default, unchanged). Resume needs 'make telepathy-gabble-dirclean' first: attempt 2's
# extracted tree carries the OLD sed and stamp_patched suppresses the hook on resume.
# (BR2_arm is a config variable like any BR2_PACKAGE_* one in the package-mk context --
# upstream uses it the same way, e.g. package/bayer2rgb-neon, package/boost.)
TELEPATHY_GABBLE_QEMU := $(if $(filter y,$(BR2_arm)),qemu-arm,qemu-i386)
define TELEPATHY_GABBLE_QEMU_MGR_FILE
	grep -qF '../src/write-mgr-file$$(EXEEXT) > $$@' $(@D)/data/Makefile.in || { \
		echo "telepathy-gabble: data/Makefile.in form changed -- rewrite the qemu-wrapper hook" >&2; false; }
	sed -i 's|../src/write-mgr-file$$(EXEEXT) > $$@|../../../host/bin/$(TELEPATHY_GABBLE_QEMU) -L ../../../target ../src/write-mgr-file$$(EXEEXT) > $$@|' \
		$(@D)/data/Makefile.in
	grep -qF "$(TELEPATHY_GABBLE_QEMU) -L ../../../target ../src/write-mgr-file" $(@D)/data/Makefile.in || { \
		echo "telepathy-gabble: qemu wrapper did not land in data/Makefile.in" >&2; false; }
endef
TELEPATHY_GABBLE_POST_PATCH_HOOKS += TELEPATHY_GABBLE_QEMU_MGR_FILE

$(eval $(autotools-package))