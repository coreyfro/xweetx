################################################################################
#
# olpc-python3: shared settings for Python 3 recipes (modern Sugar track)
#
################################################################################

# Same cross-compilation approach as olpc-python2.mk (read the comments there
# for the full reasoning), applied to the Python 3 recipes of WP-18 step 2.
# PYTHON3_VERSION_MAJOR comes from buildroot's python3 package (3.14 here).

OLPC_PY3_SITE_PACKAGES = /usr/lib/python$(PYTHON3_VERSION_MAJOR)/site-packages
OLPC_PY3_INCLUDES = -I$(STAGING_DIR)/usr/include/python$(PYTHON3_VERSION_MAJOR)

# Autotools packages (AM_PATH_PYTHON / AM_CHECK_PYTHON_HEADERS):
# - PYTHON points at the host interpreter, which runs the build-time codegen
#   and (for the shell) the `$PYTHON -m em` empy check;
# - the am_cv_python_* cache variables keep the install paths on target paths
#   instead of the build host's sys.prefix;
# - PYTHON_LIBS: there is no libpython (external.mk). A module finds Python's
#   functions in the program that loads it. Configure scripts still try to
#   link a small program against Python (dbus-python), so this says "don't
#   ask where they are"; empty would make them look for a libpython;
# - CPPFLAGS puts the XO's headers ahead of the host's: AM_CHECK_PYTHON_HEADERS
#   test-preprocesses <Python.h> with CPPFLAGS first, and without this the
#   32-bit XO-1 compiler stops on the 64-bit host's pyconfig.h LONG_BIT assert
#   (same failure olpc-python2.mk documents for python2 modules).
OLPC_PY3_AUTOTOOLS_CONF_ENV = \
	PYTHON=$(HOST_DIR)/bin/python3 \
	PYTHON_INCLUDES="$(OLPC_PY3_INCLUDES)" \
	PYTHON_LIBS="-Wl,--unresolved-symbols=ignore-in-object-files" \
	am_cv_python_platform=linux \
	am_cv_python_pythondir=$(OLPC_PY3_SITE_PACKAGES) \
	am_cv_python_pyexecdir=$(OLPC_PY3_SITE_PACKAGES) \
	CPPFLAGS="$(TARGET_CPPFLAGS) $(OLPC_PY3_INCLUDES)"

# AM_CHECK_PYTHON_HEADERS derives PYTHON_INCLUDES from the *build host's*
# Python (it ignores the PYTHON_INCLUDES environment variable) and the
# generated Makefiles put it before CPPFLAGS — the same trap olpc-python2.mk
# documents (pygobject, 2026-11-11): without this, XO modules compile against
# the 64-bit host's pyconfig.h ("LONG_BIT definition appears wrong"; hit by
# sugar3-datastore's metadatareader, 2026-12-07). Force the XO's headers into
# every generated Makefile after configure. (python3-dbus and python3-xapian
# do not use AM_CHECK_PYTHON_HEADERS and built fine without it.)
define OLPC_PY3_FIX_INCLUDES
	find $(@D) -name Makefile -exec $(SED) \
		's%^PYTHON_INCLUDES = .*%PYTHON_INCLUDES = $(OLPC_PY3_INCLUDES)%' {} +
endef
