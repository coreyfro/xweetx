Instruction 9: Parts 2+3 done & pushed (4a57d6d); Part 1 paused — a classic sugar-session is live on .152; owner asked how to proceed. Updated: 2026-12-07 14:30 UTC.

## Resume here
- Pushed 4a57d6d (rebased onto systems' ea06fe1; 46 files; trailer "Co-Authored-By: Hermes
  (apps lane)"). Attempt 10: rootfs.tar 200,294,400 B sha256 30b4a9e4…e98c; check-elf 569
  ELFs / 0 SSE PASS; P6 scan 0 endbr32/nopl/nopw (98,098 plain-nop control); MC 5.12.3 +
  Salut 0.8.1 build against tp-glib 0.24.2 ✓ (no stop needed).
- Part 3 (tools/qemu-import-probe.sh; qemu-i386 -cpu pentium2 -L target): sugar3 ✓ jarabe ✓
  TelepathyGLib-0.12 ✓ Wnck-3.0 ✓ Gst-1.0 ✓. `sugar --help` under qemu-user = path artifact
  (wrapper tests absolute /usr/share/sugar/data/sugar-72.gtkrc against the HOST root); both
  gtkrc files ARE in the image; the real check is Part 4 on the XO.
- Part 1 blocked: classic sugar-session running since ~14:21 (8 procs; the chroot tool took
  the lock as "apps", expires ~18:00, reason "Sugar from the USB drive"). Trees verified:
  modern = faithful attempt-9 (151.3M, hello-window/probe-gtk in /tmp); classic = systems'
  reload (salut cc21f269 patched, tool b725f77d). Owner asked: wait vs stop-it-and-proceed.
  Breakdown script ready: reports/baseline-raw/hello-window-breakdown.py (5 marks, py2/py3).
  Watcher proc_49429928089c armed for lock-free. Then: Part 1 runs → startup report;
  Part 4 load attempt-10 + start + F3 + free -m; release lock between steps (owner #2).
- Rule 6: no edits to external.mk/patches/.config/scripts/fragment. Owner messages always win.

## Cleanup for the owner (smarty — untouched per owner 2026-12-07; no guard workarounds)
- 129 stray configure.ac files in 140 extracted source trees directly under ~ (839 MB total):
  acl-2.3.2 attr-2.5.2 autoconf-2.72 autoconf-archive-2023.02.20 automake-1.16.5 avahi-0.8
  bdftopcf-1.1.2 binutils-2.44 bison-3.8.2 confuse-3.3 dbus-1.14.10 dbus-glib-0.114
  dbus-python-1.4.0 dosfstools-4.2 e2fsprogs-1.47.3 ell-0.81 encodings-1.1.0 eudev-3.2.14
  expat-2.8.1 fakeroot-1.37.1.2 flex-2.6.4 font-alias-1.0.5 fontconfig-2.17.1
  font-cursor-misc-1.0.4 font-misc-misc-1.1.3 font-util-1.4.1 freetype-2.14.3 fribidi-1.0.16
  gcc-14.3.0 GConf-3.2.6 genimage-19 gettext-0.22.4 gmp-6.3.0 gnutls-3.8.13
  gobject-introspection-1.84.0 gperf-3.3 gtk+-2.24.33 gzip-1.14 htop-3.4.1 intltool-0.51.0
  iwd-3.10 kmod-33 libcroco-0.6.13 libdaemon-0.14 libdrm-2.4.131 libevdev-1.13.5 libffi-3.4.8
  libfontenc-1.1.8 libICE-1.1.2 libidn2-2.3.8 libndp-1.9 libnl-3.11.0 libogg-1.3.6
  libpng-1.6.58 libpsl-0.21.5 libpthread-stubs-0.5 librsvg-2.40.21 librsvg-2.50.9 libsha1-0.3
  libSM-1.2.6 libtasn1-4.21.0 libunistring-1.4.2 libvorbis-1.3.7 libX11-1.8.12 libXau-1.0.12
  libXaw-1.0.16 libxcb-1.17.0 libXcomposite-0.4.6 libxcrypt-4.5.2 libXcursor-1.2.3
  libXdamage-1.1.6 libXdmcp-1.1.5 libXext-1.3.6 libXfixes-6.0.2 libXfont2-2.0.7 libXft-2.3.9
  libXi-1.8.2 libXinerama-1.1.5 libxkbfile-1.1.3 libxml2-2.15.3 libXmu-1.2.1 libXpm-3.5.19
  libXpresent-1.0.2 libXrandr-1.5.4 libXrender-0.9.12 libXres-1.2.3 libxshmfence-1.3.3
  libxslt-1.1.45 libXt-1.3.1 libXtst-1.2.5 libXv-1.0.13 libXxf86vm-1.1.6 m4-1.4.21
  metacity-3.58.0 mkfontscale-1.2.3 mpc-1.3.1 mpfr-4.1.1 nettle-3.10.2 pkgconf-2.3.0 .pyenv
  pygobject-2.28.7 Python-3.14.5 readline-8.3 sugar-0.122 sugar-artwork-0.122
  sugar-datastore-0.122 sugar-toolkit-gtk3-0.122 telepathy-glib-0.24.2 util-linux-2.41.4
  util-macros-1.20.2 xapian-bindings-1.4.30 xapian-core-1.4.30 xauth-1.1.5 xbitmaps-1.1.3
  xcb-proto-1.17.0 xcb-util-0.4.1 xf86-input-evdev-2.11.0 xf86-input-libinput-1.5.0
  xf86-video-fbdev-0.5.1 xf86-video-geode-2.18.2 xinit-1.4.4 xinput-1.6.4 xkbcomp-1.5.0
  xorgproto-2025.1 xorg-server-21.1.23 xrandr-1.5.3 xset-1.2.5 xtrans-1.6.0 zlib-1.3.2
- ~/Build/dl/icon-naming-utils/icon-naming-utils_0.8.90.orig.tar.gz (70,321 B — unused;
  icon-naming made optional in sugar3-artwork 0001 instead).