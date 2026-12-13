################################################################################
#
# evince -- libevince only, PDF backend only
#
# Instruction 43 B4 (2026-12-13): the document library behind Sugar's Read
# activity. Read v124's evinceadapter.py does
#   gi.require_version('EvinceDocument', '3.0') / ('EvinceView', '3.0')
# and Evince 48.5 ships exactly those namespaces at exactly that version
# (libdocument/meson.build:194, libview/meson.build:132; nsversion =
# ev_api_version = '3.0' at meson.build:60). 48 is the latest STABLE series
# (49 is alpha-only as of this writing); the activity's Evince-version fix
# (e6f65c4, 2024-03) was tested against contemporary Evince, and the 3.0
# namespaces survive to 48.
#
# Task scope: "Evince (libevince, PDF only, no Poppler-Qt)". Hence:
#   -Dpdf=enabled: poppler-glib >= 22.05 (meson.build:397-398); buildroot's
#     poppler 25.10 builds it with ENABLE_GLIB=ON by default. No Qt bindings
#     anywhere (buildroot's poppler.mk already forces ENABLE_QT6=OFF; QT5 off
#     by default there too).
#   comics/djvu/dvi/tiff/xps/ps disabled: their libs are not in this image;
#     ps is off upstream anyway.
#   viewer/previewer/thumbnailer/nautilus off: we ship the libraries +
#     typelibs, not the desktop app (the Read activity embeds EvinceView).
#   gtk_doc/user_doc off: no gi-docgen/docbook here.
#   dbus off: properly gated (meson.build:195-199) -- avoids the dbus-1 dep
#     entirely; only the (disabled) viewer/thumbnailer services used it.
#   keyring/multimedia/gspell/thumbnail_cache disabled: not needed to view
#     PDFs through the activity (multimedia = gstreamer for PDF-embedded
#     video; the image's Gst is for the shell/espeak, unrelated).
#   introspection on: the whole point -- EvinceDocument-3.0.typelib +
#     EvinceView-3.0.typelib. Their GIR includes are only
#     Gdk/GdkPixbuf/Gio/GLib/(GObject)/Gtk (+ each other) -- all present via
#     libgtk3; no Poppler gir is referenced.
# GSettings: data/org.gnome.Evince.gschema.xml exists but is read only by
# shell/ev-window.c (viewer, disabled) -- libdocument/libview/backend never
# touch GSettings, so no schema-compile hook is needed.
# libhandy: unconditional configure dep even with viewer/previewer off --
# see package/libhandy/.
################################################################################

EVINCE_VERSION = 48.5
EVINCE_SOURCE = evince-$(EVINCE_VERSION).tar.xz
EVINCE_SITE = https://download.gnome.org/sources/evince/48
EVINCE_LICENSE = GPL-2.0+
EVINCE_LICENSE_FILES = COPYING
EVINCE_DEPENDENCIES = host-pkgconf libgtk3 poppler libhandy libxml2 $(TARGET_NLS_DEPENDENCIES)
EVINCE_CONF_OPTS = \
	-Dpdf=enabled \
	-Dcomics=disabled -Ddjvu=disabled -Ddvi=disabled -Dtiff=disabled -Dxps=disabled -Dps=disabled \
	-Dviewer=false -Dpreviewer=false -Dthumbnailer=false -Dnautilus=false \
	-Dgtk_doc=false -Duser_doc=false \
	-Ddbus=false \
	-Dkeyring=disabled -Dmultimedia=disabled -Dgspell=disabled -Dthumbnail_cache=disabled \
	-Dintrospection=true

$(eval $(meson-package))