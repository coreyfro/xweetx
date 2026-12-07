################################################################################
#
# host-python3-empy — em.py template engine for the host Python 3
#
################################################################################

# WP-18 step 2: sugar 0.122's configure runs `$PYTHON -m em` as a hard
# requirement, so the shell recipe depends on this host package. Installed
# into $(HOST_DIR); used only at build time.
# The sdist has no license file and setup.py's license field is the
# unrendered placeholder "%LICENSE"; upstream is LGPL (see Config.in.host).
HOST_PYTHON3_EMPY_VERSION = 3.3.4
HOST_PYTHON3_EMPY_SITE = https://files.pythonhosted.org/packages/source/e/empy
HOST_PYTHON3_EMPY_SOURCE = empy-3.3.4.tar.gz
HOST_PYTHON3_EMPY_SETUP_TYPE = setuptools
HOST_PYTHON3_EMPY_LICENSE = LGPL-2.1+
HOST_PYTHON3_EMPY_DEPENDENCIES = host-python3

$(eval $(host-python-package))
