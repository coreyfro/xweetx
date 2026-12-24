################################################################################
#
# sugar-toolkit-gtk3 — Sugar toolkit (sugar3), GTK 3 / Python 3
#
################################################################################

# WP-18 step 2. Same source scheme as sugar3 (see its header): GitHub tag
# archive v0.122, AUTORECONF + intltoolize hook (configure.ac has
# IT_PROG_INTLTOOL and GOBJECT_INTROSPECTION_REQUIRE([1.30.0])).
# EXT modules from configure.ac: gtk+-3.0 gdk-3.0 gdk-pixbuf-2.0 sm ice alsa
# librsvg-2.0 xfixes xi x11 — the X11/gdk bits come in via libgtk3; sm, ice,
# alsa, librsvg, xfixes and xi are listed explicitly. All eleven .pc files
# are present in staging (verified 2026-12-07), so PKG_CHECK_MODULES passes.
#
# 0001-unistd-include.patch: sugar-fatattr.c calls close() without including
#   <unistd.h>. GCC 14+ (buildroot 2026.02) treats implicit function
#   declarations as hard errors; the include is added explicitly.
# 0006-network-import-SimpleHTTPRequestHandler-from-http-server.patch: A-37
#   fix 1 (2026-12-13) -- `from http.server import SimpleHTTPServer` (py2 name)
#   is an ImportError on Python 3, killing `import sugar3.network` at startup:
#   Read's launch failure on the v0.2 card. Import the class directly.
SUGAR_TOOLKIT_GTK3_VERSION = 0.122
SUGAR_TOOLKIT_GTK3_SITE = https://github.com/sugarlabs/sugar-toolkit-gtk3/archive/refs/tags
SUGAR_TOOLKIT_GTK3_SOURCE = v0.122.tar.gz
SUGAR_TOOLKIT_GTK3_LICENSE = LGPL-2.1+
SUGAR_TOOLKIT_GTK3_LICENSE_FILES = COPYING
SUGAR_TOOLKIT_GTK3_DEPENDENCIES = host-pkgconf libgtk3 python3 python-gobject \
	gobject-introspection alsa-lib librsvg-legacy host-intltool \
	xlib_libSM xlib_libICE xlib_libXfixes xlib_libXi
SUGAR_TOOLKIT_GTK3_CONF_ENV = $(OLPC_PY3_AUTOTOOLS_CONF_ENV)
SUGAR_TOOLKIT_GTK3_AUTORECONF = YES
SUGAR_TOOLKIT_GTK3_AUTOPOINT = YES

define SUGAR_TOOLKIT_GTK3_INTLTOOLIZE
	cd $($(PKG)_SRCDIR) && $(HOST_DIR)/bin/intltoolize --force
endef
SUGAR_TOOLKIT_GTK3_PRE_CONFIGURE_HOOKS += SUGAR_TOOLKIT_GTK3_INTLTOOLIZE

# A-49 / N6 (D5 import-cost workpackage, 2026-12-16): BR2_PACKAGE_SUGAR_TOOLKIT_GTK3_CYTHON
# cythonizes the sugar3 leaf modules into i586 .so extensions at install time.
# D5 measured the whole non-test sugar3 set (58 leaves) as transpilable and
# cross-compilable (workshop/reports/d5-cython-sugar3-2026-12-16.md); this hook re-runs
# that census against the PATCHED tree ($(@D)/src) on every build, ships the
# resulting .so, and drops each module's .pyc AND .py twins at install time
# (N18/A-83: importlib's FileFinder checks extension suffixes before bytecode,
# so the .so wins and both are dead weight -- N6's FYI measured ~1.8 MB of
# .pyc twins). The .py must go too: buildroot's python3 finalize pass runs
# compileall -b over target/usr/lib/python3.* AFTER this hook, and any .py
# left in the tree resurrects its .pyc (N18 attempt 1, 2026-12-16: the .pyc-
# only drop was undone exactly that way). The extension replaces the module
# entirely; the rest of the tree is PYC_ONLY (no .py on target) anyway.
# Strict by design: any module failing transpile or cross-compile fails the
# build (D5 measured 58/58; patches 0001-0007 add no module).
#
# N6 first run (2026-12-16): the build tree carries 59 non-test leaves (D5's 58
# bare-tarball leaves + the build-generated sugar3/config.py); all 59 transpile
# and cross-compile, but ONE is not importable on-target BY DESIGN:
# sugar3/activity/webactivity needs WebKit2, which the image deliberately
# excludes (no SSE2 on XO-1), and its .pyc fails identically on v02chat
# (control verified: same ValueError). It is therefore SKIPPED -- shipped as
# .pyc exactly like v02chat -- so the build.sh cythonized-extension probe's
# contract holds: every .so this hook ships imports under pentium2 qemu in
# the target tree. Import census (all 59, one qemu process each): 58 OK,
# webactivity the sole fail; 58 .so ship.
#
# Host Cython: A-49 asked for BR2_PACKAGE_HOST_PYTHON_CYTHON, but this
# buildroot has no host-python package at all, so that option does not exist;
# the compiler comes from a smarty-local venv pinned to the version D5
# measured (Cython 3.3.2). Override with SUGAR_TOOLKIT_GTK3_HOST_CYTHONIZE if
# that moves. Cross gcc + TARGET_CFLAGS/TARGET_LDFLAGS + staging python
# headers: the result passes tools/check-elf.sh (i586, no SSE) like every
# other image binary, and the build.sh import probe then exercises the .so
# under qemu-i386 before the SD image is cut.
ifeq ($(BR2_PACKAGE_SUGAR_TOOLKIT_GTK3_CYTHON),y)
SUGAR_TOOLKIT_GTK3_HOST_CYTHONIZE ?= $(HOME)/cython-venv/bin/cythonize
define SUGAR_TOOLKIT_GTK3_CYTHONIZE_HOOK
	@echo "=== sugar3 cythonize (A-49/N6): host=$(SUGAR_TOOLKIT_GTK3_HOST_CYTHONIZE) ==="
	@set -e; \
	CYG="$(SUGAR_TOOLKIT_GTK3_HOST_CYTHONIZE)"; \
	if [ ! -x "$$CYG" ]; then \
	  echo "cythonize not executable: $$CYG" >&2; \
	  echo "install the pinned host Cython venv first (N6 notes in workshop/reports/)" >&2; \
	  exit 1; \
	fi; \
	SRC="$(@D)/src"; \
	TGT_PY=$$(ls -d $(TARGET_DIR)/usr/lib/python3.*/site-packages 2>/dev/null | head -1); \
	INC_PY=$$(ls -d $(STAGING_DIR)/usr/include/python3.* 2>/dev/null | head -1); \
	if [ -z "$$TGT_PY" ] || [ -z "$$INC_PY" ]; then \
	  echo "cythonize: target site-packages or python headers not found" >&2; \
	  exit 1; \
	fi; \
	echo "cythonize: src=$$SRC headers=$$INC_PY target=$$TGT_PY"; \
	STAGE="$(BUILD_DIR)/sugar3-cython-so"; \
	rm -rf "$$STAGE"; mkdir -p "$$STAGE"; \
	cd "$$SRC"; \
	n=0; fail=0; dropped=0; \
	for py in $$(find sugar3 -name '*.py' -not -path '*test*' -not -name '__init__.py' | sort); do \
	  case "$$py" in \
	    sugar3/activity/webactivity.py) \
	      echo "cythonize SKIP $$py (needs WebKit2 -- not in the image by design, no SSE2 on XO-1; its .pyc fails identically on v02chat: N6 import census 2026-12-16)"; \
	      continue;; \
	  esac; \
	  c="$${py%.py}.c"; so="$${py%.py}.so"; \
	  if ! "$$CYG" "$$py" || [ ! -f "$$c" ]; then \
	    echo "cythonize FAIL (transpile) $$py" >&2; fail=$$((fail+1)); continue; \
	  fi; \
	  mkdir -p "$$STAGE/$$(dirname "$$so")"; \
	  if ! $(TARGET_CROSS)gcc -shared -fPIC $(TARGET_CFLAGS) $(TARGET_LDFLAGS) \
	       -DNDEBUG -I"$$INC_PY" "$$c" -o "$$STAGE/$$so"; then \
	    echo "cythonize FAIL (cross-gcc) $$py" >&2; fail=$$((fail+1)); continue; \
	  fi; \
	  n=$$((n+1)); echo "cythonize ok $$py"; \
	done; \
	echo "cythonize summary: $$n ok, $$fail fail"; \
	if [ $$fail -ne 0 ] || [ $$n -eq 0 ]; then \
	  echo "cythonize: refusing to ship ($$fail failed, $$n built)" >&2; \
	  exit 1; \
	fi; \
	for so in $$(cd "$$STAGE" && find . -name '*.so' | sort); do \
	  rel="$${so#./}"; \
	  install -D "$$STAGE/$$rel" "$$TGT_PY/$$rel"; \
	  stem="$$TGT_PY/$${rel%.so}"; \
	  if [ -f "$$stem.pyc" ] || [ -f "$$stem.py" ]; then \
	    rm -f "$$stem.pyc" "$$stem.py"; dropped=$$((dropped+1)); \
	  fi; \
	done; \
	echo "cythonize: installed $$n .so under $$TGT_PY; dropped $$dropped .pyc+.py twins (N18)"
endef
SUGAR_TOOLKIT_GTK3_POST_INSTALL_TARGET_HOOKS += SUGAR_TOOLKIT_GTK3_CYTHONIZE_HOOK
endif

$(eval $(autotools-package))
