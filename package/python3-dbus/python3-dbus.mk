################################################################################
#
# python3-dbus — Python 3 bindings for D-Bus (jarabe runtime)
#
################################################################################

# Buildroot no longer ships python-dbus; jarabe imports dbus everywhere, so
# the modern track needs it (Instruction 9: "whatever else 0.122's imports
# need"). dbus-python 1.4.0 sdist from PyPI: autotools path (Makefile.am +
# configure.ac), and the sdist carries no generated configure, so AUTORECONF
# regenerates it. The dbus_bindings C extension compiles against the XO's
# Python headers via OLPC_PY3_AUTOTOOLS_CONF_ENV (same LONG_BIT trap as
# python2-xapian; see olpc-python2.mk). Mirrors package/python2-dbus-python.
PYTHON3_DBUS_VERSION = 1.4.0
PYTHON3_DBUS_SITE = https://files.pythonhosted.org/packages/source/d/dbus-python
PYTHON3_DBUS_SOURCE = dbus-python-1.4.0.tar.gz
# 1.4.0 is REUSE-compliant: COPYING is a pointer, the real texts are in
# LICENSES/ (dep5: GPL-3.0-or-later WITH LicenseRef-AutoconfArchiveException
# for the code; MIT for the bundled ax_python_devel.m4 macro).
PYTHON3_DBUS_LICENSE = GPL-3.0-with-autoconf-exception
PYTHON3_DBUS_LICENSE_FILES = LICENSES/GPL-3.0-or-later.txt
# host-autoconf-archive: configure.ac calls AX_IS_RELEASE and AX_PYTHON_MODULE,
# which live in autoconf-archive (the sdist bundles only ax_python_devel.m4).
# Same pattern as gobject-introspection, which also AUTORECONFs and depends on
# it; host deps need no Kconfig symbol (buildroot's dependency check only
# covers target packages).
PYTHON3_DBUS_DEPENDENCIES = host-pkgconf python3 dbus host-autoconf-archive
PYTHON3_DBUS_CONF_ENV = $(OLPC_PY3_AUTOTOOLS_CONF_ENV)
PYTHON3_DBUS_AUTORECONF = YES
# autoreconf must find AX_IS_RELEASE / AX_PYTHON_MODULE in autoconf-archive's
# install dir ($(HOST_DIR)/share/autoconf-archive, not aclocal's default
# search path — pkg-autotools.mk's AUTORECONF_HOOK adds nothing). --include
# is the house pattern (ledmon, libapparmor, e2fsprogs) and was live-verified
# against this exact sdist on 2026-12-07: configure generated, exit 0.
PYTHON3_DBUS_AUTORECONF_OPTS = --include=$(HOST_DIR)/share/autoconf-archive

$(eval $(autotools-package))
