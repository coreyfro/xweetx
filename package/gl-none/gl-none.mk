################################################################################
#
# gl-none: provides the "libgl" virtual package with nothing in it
#
################################################################################

# Verified natively (architect, 2026-12-06): GTK 3.24.51 + libepoxy 1.5.10 (glx=yes, no OpenGL development files)
# build; a GTK 3 window maps 25 OpenGL library regions by default, 0 with GDK_GL=disable, and runs (0 mapped) with
# libGL removed altogether.
GL_NONE_SOURCE =
GL_NONE_VERSION = 1
GL_NONE_LICENSE = GPL-2.0+
GL_NONE_PROVIDES = libgl

$(eval $(generic-package))
