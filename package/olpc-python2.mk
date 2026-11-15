################################################################################
#
# olpc-python2: shared settings for Python 2 recipes
#
################################################################################

# Buildroot 2026 has no Python 2 package infrastructure. Every Python 2 recipe in
# this tree uses these settings, so cross-compiling is done one way only.

OLPC_PY2_VERSION_MAJOR = 2.7
OLPC_PY2_SITE_PACKAGES = /usr/lib/python$(OLPC_PY2_VERSION_MAJOR)/site-packages
OLPC_PY2_INCLUDES = -I$(STAGING_DIR)/usr/include/python$(OLPC_PY2_VERSION_MAJOR)

# Autotools packages (AM_PATH_PYTHON / AM_CHECK_PYTHON_HEADERS)
OLPC_PY2_AUTOTOOLS_CONF_ENV = \
	PYTHON=$(HOST_DIR)/bin/python2 \
	PYTHON_INCLUDES="$(OLPC_PY2_INCLUDES)" \
	PYTHON_LIBS="-L$(STAGING_DIR)/usr/lib -lpython$(OLPC_PY2_VERSION_MAJOR)" \
	am_cv_python_version=$(OLPC_PY2_VERSION_MAJOR) \
	am_cv_python_platform=linux2 \
	am_cv_python_pythondir=$(OLPC_PY2_SITE_PACKAGES) \
	am_cv_python_pyexecdir=$(OLPC_PY2_SITE_PACKAGES) \
	CPPFLAGS="$(TARGET_CPPFLAGS) $(OLPC_PY2_INCLUDES)"

# Why CPPFLAGS: the AM_CHECK_PYTHON_HEADERS macro shipped by these packages ignores PYTHON_INCLUDES from
# the environment and derives it from the *build host's* Python (sys.prefix or python2-config), then
# test-preprocesses <Python.h> with CPPFLAGS first and that path second. Our XO headers in CPPFLAGS win
# the search, so the check passes against the right pyconfig.h. (The 64-bit host's pyconfig.h makes the
# 32-bit XO-1 compiler stop with "LONG_BIT definition appears wrong": pygobject, 2026-11-11.)

# 2009-2012 era C code vs GCC 14: these are hard errors now, warnings then.
OLPC_LEGACY_CFLAGS = $(TARGET_CFLAGS) -Wno-error=incompatible-pointer-types \
	-Wno-error=implicit-function-declaration -Wno-error=int-conversion \
	-Wno-error=implicit-int -Wno-error=return-mismatch -std=gnu11

# AM_CHECK_PYTHON_HEADERS builds PYTHON_INCLUDES from the *build host's* sys.prefix,
# and the generated Makefiles put it before CPPFLAGS. Without this, XO modules would
# compile against the 64-bit host's pyconfig.h. Force the XO's headers.
# gnome-python's "checking for python libraries" (its AM_CHECK_PYTHON_LIBS) links a test program with the
# BUILD HOST's Python: CC = that Python's own compiler (/usr/bin/gcc) with our target CFLAGS, against the host
# libpython. That passes or fails by accident of the build host (it failed on a GCC 13 host: our
# -Wno-error=return-mismatch is GCC 14-only; the Pi's GCC 14 let it through), and the -L it finds is a host
# directory that then goes into PYTHON_LIBS for every module. Keep the cross compiler and point the link at
# the XO's libpython in staging. Pre-configure, on the configure script itself. (2026-11-14.)
define OLPC_PY2_FIX_PYLIBS_CHECK
	$(SED) 's|^CC="$$PYTHON_CC"$$|: # olpc-modern: keep the cross compiler here|' $(@D)/configure
	$(SED) 's|-L$${PYTHON_LIBDIR} |-L$(STAGING_DIR)/usr/lib |; s|-L$${PYTHON_LIBPL} |-L$(STAGING_DIR)/usr/lib |' \
		$(@D)/configure
endef

define OLPC_PY2_FIX_INCLUDES
	find $(@D) -name Makefile -exec $(SED) \
		's%^PYTHON_INCLUDES = .*%PYTHON_INCLUDES = $(OLPC_PY2_INCLUDES)%' {} +
endef

# pygtk's configure takes the codegen directory from pygobject's .pc file
# (codegendir = ${datadir}/pygobject/2.0/codegen). That is a TARGET path, and the
# generated Makefile uses it verbatim from the build host, where codegen.py does not
# exist ("can't open file '/usr/share/pygobject/2.0/codegen/codegen.py'"). Point it
# at the staging dir, where python2-pygobject installs it. (pygtk, 2026-11-12.)
define OLPC_PY2_FIX_CODEGENDIR
	find $(@D) -name Makefile -exec $(SED) \
		's|^CODEGENDIR = .*|CODEGENDIR = $(STAGING_DIR)/usr/share/pygobject/2.0/codegen|' {} +
endef

# Same class, different consumer: hippo-canvas's Makefile sets
# PYGTK_DEFSDIR = /usr/share/pygtk/2.0/defs (a TARGET path) and its hippo.c rule
# passes those --register paths to codegen from the build host ("IOError: [Errno 2]
# No such file or directory: '/usr/share/pygtk/2.0/defs/pango.defs'"). The .defs
# files are installed to staging by python2-pygtk. (hippo-canvas, 2026-11-12.)
define OLPC_PY2_FIX_PYGTK_DEFSDIR
	find $(@D) -name Makefile -exec $(SED) \
		's|^PYGTK_DEFSDIR = .*|PYGTK_DEFSDIR = $(STAGING_DIR)/usr/share/pygtk/2.0/defs|' {} +
endef

# Same class again, inside pygtk: configure takes pygobject's defsdir (a TARGET path), tests
# `-e $PYGOBJECT_DEFSDIR/gio-types.defs` on the build host, finds nothing and builds WITHOUT the GIO
# types: gdk.c/gtk.c then lack `import gio.AppLaunchContext/MountOperation/Icon/File ...`, so
# GdkAppLaunchContext and GtkMountOperation lose their GIO parents and functions taking GIO
# arguments are skipped. Point the defsdir at staging and turn the --register line back on
# (in the generated Makefile it reads `am__append_N = --register ...`, commented out with '#'
# when the HAVE_GIO_TYPES_DEFS conditional is false). (pygtk, 2026-11-12.)
define OLPC_PY2_FIX_PYGOBJECT_DEFSDIR
	find $(@D) -name Makefile -exec $(SED) \
		's|^PYGOBJECT_DEFSDIR = .*|PYGOBJECT_DEFSDIR = $(STAGING_DIR)/usr/share/pygobject/2.0/defs|' \
		-e 's|^#\(am__append_[0-9]* = --register $$(PYGOBJECT_DEFSDIR)/gio-types.defs\)|\1|' {} +
endef

# setup.py (distutils/setuptools) packages: cross-build with the XO's sysconfigdata
OLPC_PY2_DISTUTILS_ENV = \
	PATH=$(BR_PATH) \
	$(TARGET_CONFIGURE_OPTS) \
	LDSHARED="$(TARGET_CROSS)gcc -shared" \
	PYTHONPATH="$(PYTHON2_PATH)" \
	PYTHONNOUSERSITE=1 \
	_python_sysroot=$(STAGING_DIR) \
	_python_prefix=/usr \
	_python_exec_prefix=/usr
