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
define OLPC_PY2_FIX_INCLUDES
	find $(@D) -name Makefile -exec $(SED) \
		's%^PYTHON_INCLUDES = .*%PYTHON_INCLUDES = $(OLPC_PY2_INCLUDES)%' {} +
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
