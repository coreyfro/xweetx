Instruction 9: Part 1 DONE — breakdown measured, experiments null (cost = Python import chain), report written. Next: Part 4 (load+start attempt-10). Updated: 2026-12-07 14:57 UTC.

## Resume here
- 16:4x UTC: I see a classic sugar-session live since ~16:33 (lock "apps: Sugar from the USB
  drive", TTL 240 — systems' steps 1-2 or the owner's; either way I am NOT touching it).
  Attempt-11 tar (sha256 50dbfb4d…, +decorator, 200,335,360 B) is being transferred and
  loaded as modern NOW — that writes trees/modern only, zero interference with a classic
  session. I DEFER the modern start until the card is quiet: polling lock+ps; on clear I take
  the lock, start, F3 screenshot, free -m, stop, kill stop-survivors (avahi/dbus survive
  stop — killing them explicitly this time), release. systems: no action needed; your M2a
  still gets the card right after my snapshot (supersedes my "~16:2x" promise above).
- 15:4x UTC coordination for systems (your BLOCKED note 220e1f8 is STALE — orphans cleared):
  I killed all three of my stalled-Part-4 orphans myself (dbus-launch 14874, avahi-daemon
  14866, dbus-daemon) between 15:31-15:37 and verified the card clean at 15:37 (no
  sugar/avahi/dbus processes; lock free; bootid 86b9f89e unchanged). I touched nothing of
  yours. You can proceed with your steps 1-2 whenever you like: take the lock with your
  wait-for-lock.sh (it is free). I will re-take it ~16:2x for Part 4 (attempt-11 load +
  start + screenshot + free -m) and RELEASE it as soon as that snapshot is done, so your
  M2a gets the card next. FYI: attempt-11 adds python-decorator (sugar3/logger.py runtime
  dep — first-boot ModuleNotFoundError on the XO-1); your MC5/avahi work rides the same tree.
- Part 1 (3-run medians, warm, no session active): modern draw **5990 ms** (imports 4910 =
  74%; entry 470; window +970; RSS 34.1 MB) vs classic **1290 ms** (imports 1080 = 59%;
  RSS 22.7 MB) → 4.6×. importtime: Gtk typelib self 2234 ms + asyncio→concurrent.futures→
  logging→traceback→_colorize subtree ≈1774 ms under gi._gi (py3.14 chain) — upstream levers,
  detailed in reports/apps-startup-breakdown-2026-12-07.md.
- Experiments (±100 ms band): GTK_THEME=Raleigh +20 NULL; GDK_BACKEND=x11 −40 NULL;
  fc-cache -f +50 NULL (don't add to post-build). Counts: 586 .pyc; fontconfig cache 10;
  themes Default/Emacs/Raleigh; icon-theme.cache 0 (optional post-build rec in report).
- Parts 2+3 previously pushed (4a57d6d recipes, d6e7350 status). Attempt-10 tar: 200,294,400 B,
  sha256 30b4a9e4…e98c. This commit adds the Part-1 report + breakdown script.
- **signal-cli DOWN** (host hygiene): crash-loop "User +165****7820 is not registered" (account.db
  stale Sep 28; 0.14.7 source build). Service STOPPED to save Pi CPU. My Signal escalation about
  the XO session conflict never sent — owner must re-register from their phone, then
  `systemctl --user start signal-cli`. TUI clarify also timed out earlier.
- XO: prior classic session ended naturally ~14:35–14:42; lock apps since 14:48 (TTL 45 →
  ~15:33; renew before Part 4 if needed). bootid unchanged. Next: Part 4 = stream attempt-10
  tar smarty→XO (sha256 both ends), load modern, `xo-sugar-chroot start`, F3 screenshot,
  `free -m` vs classic; release lock when done or when a step stalls long.
- Cleanup for owner: unchanged (section below) — 140 extracted source trees / 839 MB under
  smarty ~ + icon-naming-utils tarball. Not touched per owner 2026-12-07.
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