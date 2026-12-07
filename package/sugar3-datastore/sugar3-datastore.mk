################################################################################
#
# sugar3-datastore — Sugar datastore (carquinyol), Python 3
#
################################################################################

# WP-18 step 2. GitHub tag archive v0.122; AUTORECONF (tags carry no
# configure). No IT_PROG_INTLTOOL in configure.ac, so no intltoolize hook.
# configure.ac runs AM_PATH_PYTHON([3]) + AM_CHECK_PYTHON_HEADERS for the
# carquinyol metadatareader C extension: OLPC_PY3_AUTOTOOLS_CONF_ENV plus the
# OLPC_PY3_FIX_INCLUDES hook (wired below) force the XO's Python headers
# (the LONG_BIT trap olpc-python2.mk documents), and the am_cv_* cache
# variables keep the carquinyol .py install on target paths. 0.122 has no
# Telepathy imports (checked), so no tp-glib dependency here.
SUGAR3_DATASTORE_VERSION = 0.122
SUGAR3_DATASTORE_SITE = https://github.com/sugarlabs/sugar-datastore/archive/refs/tags
SUGAR3_DATASTORE_SOURCE = v0.122.tar.gz
SUGAR3_DATASTORE_LICENSE = GPL-2.0+
SUGAR3_DATASTORE_LICENSE_FILES = COPYING
SUGAR3_DATASTORE_DEPENDENCIES = host-pkgconf python3 python3-xapian
SUGAR3_DATASTORE_CONF_ENV = $(OLPC_PY3_AUTOTOOLS_CONF_ENV)
SUGAR3_DATASTORE_AUTORECONF = YES
# The CONF_ENV CPPFLAGS makes AM_CHECK_PYTHON_HEADERS's test preprocess pick
# the XO headers, but the macro still stamps its own PYTHON_INCLUDES (from
# the host python3-config) into the generated Makefiles ahead of CPPFLAGS, so
# the metadatareader build would hit the host pyconfig.h LONG_BIT assert
# anyway. The hook rewrites PYTHON_INCLUDES to the XO headers in every
# generated Makefile (same fix as the classic python2-pygobject/pygtk/
# gnome-python recipes; see olpc-python3.mk).
SUGAR3_DATASTORE_POST_CONFIGURE_HOOKS += OLPC_PY3_FIX_INCLUDES

$(eval $(autotools-package))
