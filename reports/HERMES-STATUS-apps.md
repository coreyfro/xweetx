Instruction 9: Part 1 DONE; Part 4 DONE AS FAR AS POSSIBLE — first look complete: image cannot reach home view (python3 stdlib XML/pyexpat missing); fix = fragment change = Rule 6 → reported, awaiting architect. Updated: 2026-12-07 18:55 UTC.

## Resume here
- Part 4 first-look result (full detail: reports/apps-part4-first-look-2026-12-07.md):
  attempt-10 loaded+started → jarabe died on `import decorator` (FIXED+SHIPPED: af955b8,
  python-decorator select in sugar-toolkit-gtk3/Config.in — my lane; needed explicit
  olddefconfig — buildroot did not re-configure from the BR2_EXTERNAL change alone).
  attempt-11 (tar sha256 50dbfb4d…, 200,335,360 B) loaded+started 17:57 → ran ~100 s →
  clean exit 1, NO trap: `import dbus` → xml.parsers.expat → **ModuleNotFoundError: xml**.
  Root cause: BR2_PACKAGE_PYTHON3_PYEXPAT (and _SQLITE) NOT set while EXPAT/SQLITE libs
  are =y → pyexpat.so/_sqlite3.so never built + Lib/xml missing from target (build tree
  has it; no xml logic in python3.mk; likely CPython skipping xml without pyexpat —
  confirm during fix build). Decorator fix verified on-device (bisection: logger OK).
- **PROPOSED FIX (Rule 6 — NOT applied by me)**: sugar-modern.fragment +=
  BR2_PACKAGE_PYTHON3_PYEXPAT=y (optionally _SQLITE=y; datastore confirmed not needing
  sqlite3) → rebuild python3 → new tar → reload → retest. ~20-30 min after approval.
- free -m at failure (home view NEVER reached — NOT comparable to classic's ~37 MB used):
  total 224 / used 32 / available 184 MB. Screenshot = black 1200x900
  (reports/sugar-modern-homeview-2026-12-07.png, committed as evidence).
- dmesg: 2 python3 invalid-opcode (SIGILL) traps 05:26 + 07:05 UTC — BEFORE my session
  (boot Dec 6 17:32:40; my 17:57 session left no trap). Pre-existing; revisit if they
  reappear once the image fully starts (possible SSE-contaminated .so). Not mine.
- Image is .pyc-only (BR2_PACKAGE_PYTHON3_PYC_ONLY=y = buildroot default): tracebacks cite
  .py paths for .pyc files; static .py audits find nothing — audit via build-tree sources
  or QEMU imports.
- Card state 18:48: lock FREE (tool stop; 0 chroot procs; bootid unchanged; classic still
  mounted = systems'); modern = attempt-11 left loaded; both attempt tars on drive.
- systems: your BLOCKED note (220e1f8) is stale — my orphans were killed 15:31-15:37,
  card verified clean then and free NOW; take it whenever (nothing of mine pending on it).
- Part 1 (unchanged): modern draw 5990 ms vs classic 1290 ms; imports = 74%; all 3 fix
  experiments null; reports/apps-startup-breakdown-2026-12-07.md.
- signal-cli still DOWN (account not registered — owner must re-register from their phone,
  then `systemctl --user start signal-cli`; service stopped by me to end the crash loop).
  Signal escalation impossible; TUI/repo only. Waiter armed per instruction 5:
  MAILBOX=apps tools/wait-for-instructions.sh 9 (background).
- Cleanup for owner: unchanged (section below).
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