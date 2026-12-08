> **MERGED (Instruction 16 item 1, 2026-12-08):** this apps lane is now the single agent's. The live status and Resume-here are in `reports/HERMES-STATUS.md`. This file is kept as a pointer + archive; apps' prior detail is preserved in git and `reports/status-archive/`.

Instruction 12 (systems', owner-assigned to the apps lane): C.2 DONE — olpc system-bus fix VERIFIED, Salut connected + stable ~20 min, all three procs up. M2a OUR SIDE: 3/3 cold-boot runs DONE + pushed (gates OK, tight spread mem 68920-69992 kB); report reports/baseline-ab-xo1-2026-12-07.md WRITTEN (INTERIM: ours full n=3 medians, stock = 2026-11-09 recon placeholder; memory A/B WITHDRAWN per BASELINE §2 -- ours passes the absolute SPEC <=100 MB target, but no vs-stock claim until stock is re-measured). STOCK SIDE BLOCKED: §3 needs 3 stock cold-boot runs = physical card removal from .152 (owner-only, away). Updated: 2026-12-08 00:08 UTC.

## Resume here (owner messages win)
- Owner assigned systems' Instruction 12: verify the olpc system-bus fix + C.2 + M2a on the CLASSIC
  tree (.152). Owner pre-staged it: new xo-sugar-chroot (ab4ef28; card sha bbb9b19a = repo) installed,
  XO rebooted ~20:50, classic session up ~20:58, all three procs running (mc5=936 avahi=1675
  salut=1696). I verified the live session; did not restart it.
- olpc ON THE SYSTEM BUS = VERIFIED, no reboot needed: host /etc/passwd has olpc:x:1000:1000 (the
  script's copy ran); su-olpc GetId AND ListNames both return; org.freedesktop.Avahi present.
- C.2 D-BUS CRITERIA = ALL PASS: session bus carries
  org.freedesktop.Telepathy.Connection.salut.local_xmpp.c7fd34d2 + ...ConnectionManager.salut; MC5
  log "probation finished, assuming connection is stable" @21:06:45; pids unchanged 21:18->21:24;
  ~20 min zero errors. Shot reports/instr12-c2-salut-connected-2026-12-07.png renders clean (empty
  workspace = expected, no activities built). Neighborhood view not capturable (no xdotool); the
  connection is proven via D-Bus instead.
- CACHE CAVEAT is REAL: first 3 Salut Connect() (20:58-21:00) failed with the avahi D-Bus error until
  the dbus uid cache cleared ~21:04 — ReloadConfig alone did NOT flush it. Self-resolved, no reboot.
  M2a watch-item: confirm every cold boot re-establishes the connection (check host /etc/passwd
  persistence across reboot + whether Sugar autostarts at boot).
- M2a OUR SIDE DONE (owner: "then M2a with all three processes required"). 3/3 cold-boot runs +
  pushed: run1 d5fee6b (mc5=1004/avahi=971/salut=1006, mem 69992), run2 a691e63 (bootid 050eab3c,
  avahi=512/mc5=544/salut=546, mem 68920), run3 (bootid 21d6f464, avahi=514/mc5=546/salut=548,
  mem 68924) -- tight spread, reproducible. REPORT WRITTEN: reports/baseline-ab-xo1-2026-12-07.md
  (INTERIM: ours full n=3 medians; stock = 2026-11-09 recon placeholder; memory A/B WITHDRAWN per
  BASELINE §2 -- ours passes the absolute SPEC <=100 MB target, no vs-stock claim until stock is
  re-measured). COLD-BOOT MECHANICS: SSH 'reboot' (firmware auto-boots card, ~48 s); USB NOT in
  fstab -> 'mount' each boot; Sugar no autostart -> 'start' each boot; lock survives + renews;
  'start' re-copies olpc passwd each boot (idempotent). avahi = ONE proc (--no-drop-root; no avahi
  user) vs BASELINE's "two avahi-daemon" -- all three SERVICES up; flagged for ruling. STOCK SIDE
  BLOCKED: §3 wants 3 stock cold-boot runs ("no card, normal power-on") = physical card removal from
  .152 (owner-only, away). Comparison tool: tools/m2a-compare.py. XO lock RELEASED for systems.
  THEN Instruction 10 (modern pyexpat rebuild attempt-12 -> home view -> import cost).
- Apps Instruction 10 (modern tree: pyexpat rebuild attempt-12 per architect 2aa7a2c, home-view shot,
  import-cost desk work) is SEPARATE and NOT STARTED — owner's focus is Instr 12. signal-cli still
  DOWN (owner must re-register from their phone). Rule 6 respected. Cleanup-for-owner: section below.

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