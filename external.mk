# Shared Python 2/3 settings first, then every package recipe.
include $(BR2_EXTERNAL_OLPC_MODERN_PATH)/package/olpc-python2.mk
# olpc-python3.mk sits at package/ top level, so the wildcard below misses it.
include $(BR2_EXTERNAL_OLPC_MODERN_PATH)/package/olpc-python3.mk
# Shared parts of the Sugar activity recipes; also at package/ top level.
include $(BR2_EXTERNAL_OLPC_MODERN_PATH)/package/olpc-sugar-activity.mk
include $(sort $(wildcard $(BR2_EXTERNAL_OLPC_MODERN_PATH)/package/*/*.mk))

# Overrides for Buildroot's own packages (their CONF_OPTS are expanded when the configure step runs,
# so appending here, after their recipes, takes effect).
# xapian-core enables SSE2 floating point on x86 by default; the XO-1's Geode LX has no SSE, so the
# datastore (Journal) died with "Illegal instruction" (QEMU -cpu pentium2, 2026-11-15; check-elf.sh: 8375
# SSE instructions in libxapian).
ifeq ($(BR2_x86_geode),y)
XAPIAN_CONF_OPTS += --disable-sse
endif

# GStreamer's "good" plugins build a GTK video window (libgstgtk.so) when GTK happens to be built before them, so one XO had
# it and the other didn't (N101). Nothing of ours uses it: never build it.
GST1_PLUGINS_GOOD_CONF_OPTS += -Dgtk3=disabled

# GnuTLS ships its own x86 assembler (lib/accelerated/x86: AES-NI, SSSE3, SHA, PCLMUL) with run-time CPU
# detection: 2195 SSE instructions in libgnutls (check-elf.sh, Hermes, 2026-12-06; salut needs GnuTLS for its
# XMPP TLS). We don't rely on run-time dispatch being right on CPUs it was never tested on, so GnuTLS uses Nettle's
# plain code instead (Nettle's own x86 build passes check-elf). For every x86 XO (section 1 of the SPEC).
ifeq ($(BR2_i386),y)
GNUTLS_CONF_OPTS += --disable-hardware-acceleration
endif

# CPython 3.14 builds its HACL* BLAKE2 code twice more, with -msse..-msse4.2 and -mavx2, whenever the compiler
# accepts those flags, whatever the target CPU; _blake2 and _hmac then carried ~1900 SSE instructions each
# (check-elf.sh, Hermes apps, 2026-12-07). CPython picks them at run time by CPUID, but we don't ship code we rely
# on CPUID to avoid (as for GnuTLS above). Presetting configure's two cache answers to "no" leaves only the plain C
# path (checked on CPython 3.14.5: no Simd objects built or linked, _blake2 and hmac work, same digests).
ifeq ($(BR2_i386),y)
PYTHON3_CONF_ENV += \
	ax_cv_check_cflags__Werror__msse__msse2__msse3__msse4_1__msse4_2=no \
	ax_cv_check_cflags__Werror__mavx2=no
endif

# A faster Python (2027-01-01, docs/PERFORMANCE.md; raced on a real XO-1, K81: Sugar's own modules load in 4.6 s instead
# of 6.5). Three changes against Buildroot's recipe:
# - The interpreter is part of the program instead of a shared library (libpython), at a fixed address in memory. On a
#   32-bit PC processor every call through a shared library and every look at its data costs extra. Only the program:
#   Python's own modules and everybody else's stay ordinary shared objects.
# - It is trained: built once with counters, run through tools/python-speed/train.py in QEMU, and built again with what
#   the counters say. CPython calls that --enable-optimizations, but can't do it when cross-compiling.
# - The fast form of the interpreter's loop. configure finds out with a small program that it runs; when cross-compiling
#   it can't, and quietly says no.
# CFLAGS_NODIST and LDFLAGS_NODIST are CPython's own names for flags that other packages must not inherit. LINKFORSHARED
# is used for linking the program only: -no-pie anywhere else breaks the modules.
PYTHON3_CONF_OPTS += --disable-shared --with-computed-gotos
PYTHON3_MAKE_OPTS += \
	CFLAGS_NODIST="-fno-pie -fprofile-use -fprofile-correction -Wno-missing-profile" \
	LINKFORSHARED="-Xlinker -export-dynamic -no-pie"

define PYTHON3_TRAIN
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D) \
		CFLAGS_NODIST="-fno-pie -fprofile-generate -fprofile-update=single" \
		LDFLAGS_NODIST="-fprofile-generate" LINKFORSHARED="-Xlinker -export-dynamic -no-pie" python
	PYTHONPATH=$(@D)/Lib PYTHONDONTWRITEBYTECODE=1 \
		$(QEMU_USER) $(call qstrip,$(BR2_PACKAGE_HOST_QEMU_USER_MODE_ARGS)) -L $(STAGING_DIR) \
		$(@D)/python -S $(BR2_EXTERNAL_OLPC_MODERN_PATH)/tools/python-speed/train.py
	test $$(find $(@D) -name '*.gcda' | wc -l) -gt 100
	$(TARGET_MAKE_ENV) $(MAKE) -C $(@D) clean-retain-profile
endef
PYTHON3_PRE_BUILD_HOOKS += PYTHON3_TRAIN
# Too late here for PYTHON3_DEPENDENCIES: Buildroot has read it already.
$(PYTHON3_TARGET_BUILD): | host-qemu

# Buildroot's hook makes libpython writable so that it can be stripped. There is none any more.
PYTHON3_ENSURE_LIBPYTHON_STRIPPED =

# A build tool (XML::Parser, for intltool) compiles against the PC's own Perl, whose headers want <crypt.h>. Not every PC has
# it (N112: smarty with Perl 5.42 doesn't), so give it Buildroot's.
$(HOST_LIBXML_PARSER_PERL_TARGET_CONFIGURE): | host-libxcrypt

# OpenSSL (in the image since Instruction 23, for OpenSSH's ssh-keygen) builds its x86 assembler with SSE2 paths it
# picks at run time by CPUID: 6518 SSE and 2 3DNow! instructions in libcrypto.so.3 (check-elf.sh strict, attempt 18,
# 2026-12-09). As for GnuTLS and CPython above, we don't ship code we rely on CPUID to avoid. no-asm (plain C; it
# implies no-sse2) also drops the 3DNow!; speed doesn't matter, as Sugar runs ssh-keygen once per user. Buildroot
# passes LIBOPENSSL_TARGET_ARCH to ./Configure as its first argument, and expands it only then.
ifeq ($(BR2_i386),y)
LIBOPENSSL_TARGET_ARCH += no-asm
endif

# Buildroot passes its job limit (BR2_JLEVEL) to make, cmake, waf and Go builds, but never to ninja, so every meson
# package ran nproc+2 compile jobs (34 on smarty) and harfbuzz's C++ overran the 4 GB build scope (Hermes apps,
# 2026-12-07). The meson recipes expand NINJA_OPTS only when they run, after this file is read, so appending works.
NINJA_OPTS += -j$(PARALLEL_JOBS)

# gl-none tells Buildroot "OpenGL is present" so that libepoxy builds its GLX part, which GTK3's X11 backend needs
# (GTK3 itself never creates a GL context: GDK_GL=disable). The X server reads the same flag as "build GLX and DRI
# against a real libGL" and its configure then needs gl.pc, which gl-none must not fake (Hermes apps, 2026-12-07).
# So with gl-none the X server gets exactly its recipe's own no-OpenGL options (configure takes the last flag).
ifeq ($(BR2_PACKAGE_GL_NONE),y)
XSERVER_XORG_SERVER_CONF_OPTS += --disable-dri --disable-glx
endif

# X video drivers must bind lazily. They call into X server sub-modules (fbdevhw, shadow) that they load only
# after they are loaded themselves; glibc resolves such calls lazily, and musl defers them only for lazily bound
# objects. Buildroot's full RELRO links everything with -z now (BIND_NOW), so on the XO-1 both fbdev_drv.so and
# geode_drv.so failed to load ("fbdevHWEnterVT" / "shadowUpdateRotate32_270": symbol not found) and X never
# started (Hermes, 2026-12-06). The toolchain wrapper puts -z now before the package's flags and ld takes the
# last -z option, so -z lazy here wins for these two packages only.
XDRIVER_XF86_VIDEO_FBDEV_CONF_ENV += LDFLAGS="$(TARGET_LDFLAGS) -Wl,-z,lazy"
XDRIVER_XF86_VIDEO_GEODE_CONF_ENV += LDFLAGS="$(TARGET_LDFLAGS) -Wl,-z,lazy"

# GSettings schemas: Buildroot's libglib2 deletes every schema XML from the target at target-finalize and compiles
# gschemas.compiled from STAGING alone. Sugar, metacity and other target-only packages install their XMLs to the
# target only, so their schemas vanished: Sugar and metacity then stop in g_error ("Settings schema
# 'org.sugarlabs.date' is not installed", "'org.gnome.metacity' is not installed"; .152, attempt 19, 2026-12-09).
# Our post-build step could not help: it runs after that hook, when the XMLs are already gone. So, before libglib2's
# hooks, copy the target's schema files (gschema XMLs, enums XMLs, overrides) into staging, where they get compiled.
define OLPC_STAGE_TARGET_SCHEMAS
	if [ -d $(TARGET_DIR)/usr/share/glib-2.0/schemas ]; then \
		mkdir -p $(STAGING_DIR)/usr/share/glib-2.0/schemas && \
		find $(TARGET_DIR)/usr/share/glib-2.0/schemas -maxdepth 1 -type f \
			\( -name '*.xml' -o -name '*.override' \) \
			-exec install -m 0644 -t $(STAGING_DIR)/usr/share/glib-2.0/schemas {} + ; \
	fi
endef
TARGET_FINALIZE_HOOKS := OLPC_STAGE_TARGET_SCHEMAS $(TARGET_FINALIZE_HOOKS)

# Keep glib-compile-schemas on the target (libglib2's LIBGLIB2_REMOVE_DEV_FILES deletes it). Sugar activities compile
# their own settings schema at run time into their data directory: Turtle Blocks runs `glib-compile-schemas` on its
# bundled org.laptop.TurtleArtActivity.gschema.xml (TurtleArtActivity.py:183, TurtleArt/turtleblocks.py) and died at
# launch without it (.152, attempt 21). This hook is added after REMOVE_DEV_FILES (external.mk is read after the
# packages), so it puts the target binary back from libglib2's meson build directory.
ifeq ($(BR2_PACKAGE_SUGAR_TOOLKIT_GTK3),y)
define OLPC_LIBGLIB2_KEEP_COMPILE_SCHEMAS
	$(INSTALL) -D -m 0755 $(@D)/buildroot-build/gio/glib-compile-schemas $(TARGET_DIR)/usr/bin/glib-compile-schemas
endef
LIBGLIB2_POST_INSTALL_TARGET_HOOKS += OLPC_LIBGLIB2_KEEP_COMPILE_SCHEMAS
endif

# Tools for building software, which some packages leave in the image. Nobody builds on an XO, and they name folders of the
# build machine (seen when the two XOs' files were compared, N101).
define OLPC_REMOVE_BUILD_TOOLS
	rm -f $(addprefix $(TARGET_DIR)/usr/bin/, croco-0.6-config g-ir-annotation-tool g-ir-compiler \
		g-ir-doc-tool g-ir-generate g-ir-inspect g-ir-scanner) \
		$(TARGET_DIR)/usr/lib/xsltConf.sh $(TARGET_DIR)/usr/lib/libstdc++.so.*-gdb.py
endef
TARGET_FINALIZE_HOOKS += OLPC_REMOVE_BUILD_TOOLS
