#!/bin/bash
# tools/build.sh classic|modern|v01|v02|v02term|v02read|v02write|v02chat|v02cy [BUILDROOT_DIR]
#
# The only way to build an XO-1 image (2026-12-08): always from configs/xo1_defconfig plus one checked-in
# fragment (board/common/sugar-<flavour>.fragment), never from a hand-edited .config. A hand-edited .config
# drifted for days and shipped an image without our kernel patches or the olpc user.
#
# v01 (Instruction 41, 2026-12-12) adds the v0.1 SD card image: after the usual checks it verifies the
# built kernel's config carries MSR/IOPL/DEVMEM (STRICT on, IO_STRICT off) and runs
# scripts/mk-v01-sdimage.sh for the XO-1-only SD image (output/sdimage-v01/beetx-v01-xo1.img).
# v02 (A-29 / Instruction 43 B1, 2026-12-13) is the v0.2-pre build: the v01 stack plus the
# architect-approved deltas (sugar3 0004 res_init, busybox syslog at boot, python ssl +
# ca-certificates, libXtst pinned). Same checks as v01, plus an ssl import probe under
# pentium2; SD image via scripts/mk-v02-sdimage.sh (output/sdimage-v02/beetx-v02pre-xo1.img).
# The v0.1 image and its SHA256SUMS stay untouched. A-33 (2026-12-13): B3 (Terminal) and B4
# (Read) folded into the v02 fragment; the FRESH rebuild carries both stacks and runs their
# stack probes (terminal-stack, read-stack, and since the A-37 fold of B5 on
# 2026-12-13, write-stack) below; the SD image it produces supersedes the
# previous one (the old image is superseded, never on a card).
# v02term (Instruction 43 B3, 2026-12-12) is the Terminal stack experiment: the v02 fragment plus
# BR2_PACKAGE_VTE + the terminal activity, in its own output dir (output/xo1-v02term) so the
# verified v0.2-pre image stays untouched. Same import + ssl probes and kernel check as v02; no
# SD image from this flavour until the stack is folded back into v02.
# v02read (Instruction 43 B4, 2026-12-13) is the Read stack experiment: the v02 fragment plus
# BR2_PACKAGE_EVINCE (libevince + EvinceDocument/EvinceView 3.0 typelibs) + BR2_PACKAGE_LIBHANDY +
# BR2_PACKAGE_POPPLER + the read activity + pycairo, in its own output dir (output/xo1-v02read).
# Same import + ssl probes and kernel check as v02, plus a B4-specific probe that loads the two
# Evince typelibs under pentium2 and checks Read.activity is installed; no SD image from this
# flavour until the stack is folded back into v02.
# v02write (Instruction 43 B5, 2026-12-13) is the Write stack experiment: the v02 fragment plus
# BR2_PACKAGE_GSF + BR2_PACKAGE_WV (AbiWord's unconditional configure deps; gsf carries the Gsf-1
# typelib Abi-3.0 includes), BR2_PACKAGE_ABIWORD (libabiword-3.0 + the Abi-3.0 typelib),
# BR2_PACKAGE_SUGAR_ACTIVITY_WRITE, BR2_PACKAGE_LIBXSLT and BR2_PACKAGE_LIBJPEG, in its own output
# dir (output/xo1-v02write). Same import + ssl probes and kernel check as v02, plus a B5-specific
# probe that loads the Abi-3.0 typelib under pentium2 and checks the abiword binary and
# Write.activity are installed; no SD image from this flavour until the stack is folded back into v02.
# v02chat (Instruction 43 B6, 2026-12-13) is the Chat collaboration stack: the v02 fragment plus
# BR2_PACKAGE_TELEPATHY_GABBLE (gabble 0.16.7 + its bundled Wocky submodule -- the XMPP connection
# manager Chat talks through; salut/MC 5/AccountManager are already in the v02 base), in its own
# output dir (output/xo1-v02chat). Same import + ssl probes and kernel check as v02, plus a B6
# probe that checks the gabble binary and service registration next to the MC/AccountManager/salut
# services. B6b (A-41, 2026-12-14): the fragment also carries A-39's gst1-plugins-good block
# (autoaudiosink) and the flavour is the next card candidate: scripts/mk-v02-sdimage.sh v02chat
# writes output/sdimage-v02chat/beetx-v02chat-xo1.img with its own SHA256SUMS;
# output/sdimage-v02/ stays the owner's write source until an image passes C7 (A-33).
# v02cy (A-49 / D5 import-cost workpackage, N6, 2026-12-16) is the v02chat fragment plus
# BR2_PACKAGE_SUGAR_TOOLKIT_GTK3_CYTHON=y: sugar3's 58 non-test leaf modules get cythonized
# and cross-compiled into i586 .so extensions at package-install time (see the package .mk),
# in its own output dir (output/xo1-v02cy). Same import + ssl + chat probes and kernel check
# as v02chat -- the import probe now also exercises the cythonized extensions under
# qemu-i386 -- and scripts/mk-v02-sdimage.sh v02cy writes its own SD image name.
#
# v02chate16 (WP-10 / Instruction 44 N23, A-87, 2026-12-16) is the v02chat fragment plus the E16
# desktop session (package/e16/, DR16 1.0.32) -- the "desktop" half of SPEC section 9's switch.
# Scratch flavour: same import + ssl + chat probes and kernel check as v02chat (the fragment is
# v02chat verbatim plus BR2_PACKAGE_E16=y and imlib2), and NO SD image -- the case statement below
# says so explicitly; output dir output/xo1-v02chate16. See workshop/reports/n23-e16-scratch-flavour-
# 2026-12-16.md.
# v03a (TASKS row D23, D11 report §4 Tier 1, architect A-85 Q1/Q2 + A-87, 2026-12-17) is the
# v0.3 Tier-1 activity wave: the v02chat fragment VERBATIM plus the ten recipe-only Tier-1
# packages (Speak core-only per A-85 Q2, Record, Log, Measure, ImageViewer, Portfolio, Abacus,
# Pippy, Chart, Clock). Physics is NOT in the delta -- Q-D23-1 (hard pygame+Box2D imports,
# workshop/reports/d23-v03a-tier1-recipes-2026-12-17.md §5). Scratch flavour like v02chate16: same import
# + ssl + chat probes and kernel check as v02chat, plus a ten-bundle presence check; NO SD image
# until the architect folds the wave back; N22 builds it (output/xo1-v03a), the milestone is
# check-elf PASS + the bundles under target/usr/share/sugar/activities.
# v03b (TASKS row D37, D11 report §4 Tier 2, architect A-109 + the A-116 order, 2026-12-18) is the
# v0.3 Tier-2 activity wave: the v03a fragment VERBATIM plus ONE packaged Tier-2 candidate --
# Labyrinth (master d8ce4dd pin: the repo has ZERO upstream tags, so the tag-pin convention of
# the other activity recipes cannot apply -- the recipe documents the deviation; its genuine py2
# core rides the recipe's port patch 0001). Distance and TamTam are FLAGGED, not packaged
# (Q-D37-1 hard numpy + py2-only thread module / Q-D37-2 gtk2 four-component suite --
# workshop/reports/d37-v03b-tier2-recipes-2026-12-18.md §4-§5). Scratch flavour like v03a: same probes
# plus an eleven-bundle presence check (ten Tier-1 + Labyrinth); NO SD image -- the build is
# gated on the N27 space recovery (smarty /home 98 %).
# v01os-lto (Instruction 44 N5 = Instruction 43 B11, A-49) is the WP-19 size measurement: the
# v01os (-Os) stack plus BR2_PACKAGE_PYTHON3_LTO=y (patch 0006 gates CPython's --with-lto behind
# it), in its own output dir (output/xo1-v01os-lto). Same import probe and kernel check as v01os;
# no SD image -- the milestone is the rootfs/libpython sizes against output/xo1-v01os and
# check-elf PASS. The card A/B comes later, in WP-19.
# v01rust (Instruction 44 N7 = Instruction 43 B9, A-68 build lane) is the WP-16 Rust pilot: the
# v01os stack plus powstatd (C/libdbus) and powstatd-rs (Rust/std-only, hand-rolled D-Bus wire
# protocol), both exporting org.beetx.Powstat (GetState -> a{sv}) from /sys/class/power_supply,
# in its own output dir (output/xo1-v01rust). Same import probe and kernel check as v01os; no SD
# image -- the milestone is check-elf PASS + the stripped daemon sizes; card measurement is a
# later card item. Needs BR2_INSTALL_LIBSTDCPP=y (Buildroot's musl gate for host-rust*, see the
# fragment) and host-rust-bin (prebuilt rustc + i586-unknown-linux-musl std).
#
# Output: output/xo1-<flavour> in the Buildroot tree. Runs on smarty in the memory-capped scope (workshop/SMARTY.md)
# and refuses to start with under 10 GB available. After the build: every fragment line must be in .config,
# check-elf must pass, and the rootfs.tar sha256 is printed.
# FRESH=1 deletes the output directory first (a clean build). Without it, the script refuses to build when the
# config differs from the one the output directory was last built with: Buildroot does not rebuild a package
# whose options changed (attempt 12: python3 kept --with-expat=none after PYEXPAT was turned on; no xml module).
# DEDICATED=1: only while the owner has stopped inference on smarty (workshop/SMARTY.md, "Dedicated mode"):
# 12 jobs in a 24 GB scope, and refuses to start under 30 GB available, so it can never meet a running model
# server. Two dedicated builds fit side by side. Default (shared mode): 4 jobs, 4 GB, 10 GB gate.
set -eu
. "$(dirname "$0")/sanitize-ldpath.sh"   # A-189: no empty/"." LD_LIBRARY_PATH elements
flavour=${1:?usage: tools/build.sh classic|modern|v01|v01os|v01os-lto|v01rust|v02|v02term|v02read|v02write|v02chat|v02cy|v02chate16|v02zy|v03a|v03b|v02share|v02next [BUILDROOT_DIR]}
EXT=$(cd "$(dirname "$0")/.." && pwd)
BR=$(cd "${2:-$EXT/../buildroot}" && pwd)
frag=$EXT/board/common/sugar-$flavour.fragment
[ -f "$frag" ] || { echo "no fragment $frag" >&2; exit 2; }
O=output/xo1-$flavour
cd "$BR"
# A-53 item 1: the tree must carry the checked-in patch set before the first make (a fresh clone
# becomes build-complete here; a drifted tree refuses to build).
"$EXT/tools/apply-buildroot-patches.sh" "$BR"

if [ "${DEDICATED:-0}" = 1 ]; then jobs=12 memmax=24G minfree=30; else jobs=4 memmax=4G minfree=10; fi
avail=$(free -g | awk '/^Mem:/ { print $7 }')
[ "${avail:-0}" -ge "$minfree" ] || { echo "only ${avail} GB available (< $minfree): not starting (workshop/SMARTY.md)" >&2; exit 3; }
echo "mode: $([ "${DEDICATED:-0}" = 1 ] && echo dedicated || echo shared), -j$jobs, MemoryMax=$memmax, ${avail} GB available"

if [ "${FRESH:-0}" = 1 ]; then echo "FRESH=1: removing $O"; rm -rf -- "$O"; fi
make BR2_EXTERNAL="$EXT" O="$O" xo1_defconfig
cat "$frag" >> "$O/.config"
sed -i "s/^BR2_JLEVEL=.*/BR2_JLEVEL=$jobs/" "$O/.config"
make O="$O" olddefconfig

# Every fragment line must have survived olddefconfig (a dependency can silently drop one).
bad=0
grep -E '^(BR2_|# BR2_)' "$frag" | while IFS= read -r line; do
  grep -qxF -- "$line" "$O/.config" || { echo "NOT IN .config: $line" >&2; echo x; }
done | grep -q x && bad=1
[ "$bad" = 0 ] || { echo "fragment lines were dropped by olddefconfig: fix the fragment or its dependencies" >&2; exit 4; }

# Same config as the last build of this output directory, or FRESH=1 (see the header). BR2_JLEVEL may differ, and so
# may BR2_EXTERNAL_*_VERSION, which `make xo1_defconfig` rewrites from the external tree's git state at every commit.
# Location bookkeeping (N56/A-232, 2026-12-24): the same tree checked out in a DIFFERENT worktree changes
# BR2_EXTERNAL_*_PATH, BR2_DEFCONFIG and the external-desc comment (all embed the checkout path, none carries
# build semantics when the tree contents are identical). Those two symbols are ignored and every occurrence of
# the previously recorded path and of the current $EXT is normalised to <EXT> before the diff; every other
# line must still match exactly. FRESH=1 wipes $O, but `make xo1_defconfig` recompiles kconfig into $O/build
# regardless, so the bare directory check cannot tell a fresh tree from a previous build — skip the guard on FRESH.
if [ "${FRESH:-0}" != 1 ] && [ -d "$O/build" ]; then
  [ -f "$O/.config.built" ] || { echo "$O was built without a recorded config: rerun with FRESH=1" >&2; exit 5; }
  ignore='^(BR2_JLEVEL|BR2_EXTERNAL_[A-Z0-9_]*_(VERSION|PATH)|BR2_DEFCONFIG)='
  old_ext=$(sed -n 's|^BR2_EXTERNAL_[A-Z0-9_]*_PATH="\(.*\)"|\1|p' "$O/.config.built" | head -1)
  nb=$(grep -Ev "$ignore" "$O/.config.built"); nn=$(grep -Ev "$ignore" "$O/.config")
  [ -z "$old_ext" ] || nb=${nb//$old_ext/<EXT>}
  nn=${nn//$EXT/<EXT>}
  # An option added after v0.1 and left off builds what v0.1 built (N58: its recipe is unchanged unless it is on).
  off='# BR2_PACKAGE_ABIWORD_COLLAB is not set'
  nb=$(printf '%s\n' "$nb" | grep -vxF -- "$off"); nn=$(printf '%s\n' "$nn" | grep -vxF -- "$off")
  # v0.1.1 (A-271): INSTALL_DELTA="SYMBOL ..." names symbols that only decide which files are installed (the languages to
  # keep, a font package), so the old tree is still good; REINSTALL="package ..." installs those packages again.
  # Any symbol not named still stops the build.
  for sym in ${INSTALL_DELTA:-}; do
    case "$sym" in
      BR2_ENABLE_LOCALE_WHITELIST|BR2_PACKAGE_XWEETX_FONTS) ;;
      BR2_TARGET_TZ_INFO|BR2_TARGET_TZ_ZONELIST|BR2_TARGET_LOCALTIME|BR2_PACKAGE_TZDATA) ;;
      *) echo "INSTALL_DELTA: $sym is not on the list of install-only symbols" >&2; exit 5 ;;
    esac
    nb=$(printf '%s\n' "$nb" | grep -vE "^(# )?$sym[= ]"); nn=$(printf '%s\n' "$nn" | grep -vE "^(# )?$sym[= ]")
  done
  if ! diff <(printf '%s\n' "$nb") <(printf '%s\n' "$nn") >&2; then
    echo "the config changed since $O was built (diff above): rerun with FRESH=1" >&2; exit 5
  fi
fi
cp "$O/.config" "$O/.config.built"

for pkg in ${REINSTALL:-}; do
  systemd-run --user --scope -p MemoryMax=$memmax -p MemorySwapMax=0 nice -n 19 make O="$O" "$pkg-reinstall"
done
systemd-run --user --scope -p MemoryMax=$memmax -p MemorySwapMax=0 nice -n 19 make O="$O"

# Every language the image offers must load, format and have its letters in the fonts (v0.1.1, A-271).
if [ -d "$O/target/usr/share/sugar/activities" ] && [ -x "$O/target/usr/bin/locale" ]; then
  python3 "$EXT/tools/test-languages.py" "$O/target" || exit 6
  # What the settings pages read must be there: a page that fails jams the whole panel (A-295).
  python3 "$EXT/tools/test-settings.py" "$O/target" || exit 6
fi

XO1_OUT="$O" "$EXT/scripts/check-elf.sh" "$BR" xo1
# Modern: the Python modules and GI libraries jarabe needs must load on a CPU without SSE (QEMU user mode,
# pentium2). Catches a stdlib module left out by a config option (attempt 12) or a missing typelib (the first
# real-hardware boot, 2026-12-08) before the tree goes near an XO. v01 runs the same stack, so the same probe.
# sqlite3 is the runtime dep of the Read activity (readdb.py:22); the probe gate below reads this
# flavour's own fragment and only requires sqlite3 where BR2_PACKAGE_SUGAR_ACTIVITY_READ is enabled
# (self-maintaining: folding Read into a fragment later folds the check in too). The v01 line ships no
# Read and never set BR2_PACKAGE_PYTHON3_SQLITE, so N5 attempt 2 (v01os-lto, 2026-12-14) died here on
# "import sqlite3" -- a probe broader than its stack, not an LTO regression (B8s config lacks the
# symbol too). Rule 3 call (tool fix), recorded in HERMES-STATUS.md.
if grep -q "^BR2_PACKAGE_SUGAR_ACTIVITY_READ=y$" "$frag"; then SQLITE_PROBE=1; else SQLITE_PROBE=0; fi
if [ "$flavour" = modern ] || [ "$flavour" = v01 ] || [ "$flavour" = v01os ] || [ "$flavour" = v01os-lto ] || [ "$flavour" = v01rust ] || [ "$flavour" = v02 ] || [ "$flavour" = v02term ] || [ "$flavour" = v02read ] || [ "$flavour" = v02write ] || [ "$flavour" = v02chat ] || [ "$flavour" = v02cy ] || [ "$flavour" = v02chate16 ] || [ "$flavour" = v02zy ] || [ "$flavour" = v03a ] || [ "$flavour" = v03b ] || [ "$flavour" = v02share ] || [ "$flavour" = v02next ]; then
  SQLITE_PROBE="$SQLITE_PROBE" XDG_DATA_DIRS="$O/target/usr/share" "$O"/host/bin/qemu-i386 -cpu pentium2 -L "$O/target" "$O/target/usr/bin/python3" -c '
import importlib, os, xml.parsers.expat, dbus, sugar3, jarabe, gi
# Optional stdlib C modules activities need (attempt 22: Memorize died on zipfile without zlib).
import zlib, _decimal, zipfile; assert zlib.decompress(zlib.compress(b"xo")) == b"xo"
# sqlite3 -- the Read activity needs it (readdb.py:22 import; smoke-sweep discovery on the
# v02chat card, 2026-12-14). Gated on SQLITE_PROBE=1, which build.sh sets only when the
# fragment of this flavour enables BR2_PACKAGE_SUGAR_ACTIVITY_READ: the v01 line ships no
# Read and never set BR2_PACKAGE_PYTHON3_SQLITE (N5 attempt 2 died here on v01os-lto -- a
# probe broader than its stack, not an LTO regression). No apostrophes in this comment: it
# sits inside a single-quoted python -c string.
if os.environ.get("SQLITE_PROBE") == "1": import sqlite3
# Plain-Python modules the shell imports at the top level (toolkit activity/i18n.py:23, jarabe/apisocket.py:25).
import dateutil.parser, gwebsockets.server
# Every GI library the shell and the toolkit require (gi.require_version in sugar 0.122 and
# sugar-toolkit-gtk3 0.122), loaded for real. Not WebKit2 (no SSE2 on the XO-1; our sugar3 patch
# makes View Help optional) or Atspi (tests only).
for ns, v in [("TelepathyGLib", "0.12"), ("Gtk", "3.0"), ("Gdk", "3.0"), ("GdkX11", "3.0"), ("GdkPixbuf", "2.0"),
              ("Gst", "1.0"), ("Wnck", "3.0"), ("SugarExt", "1.0"), ("SugarGestures", "1.0"), ("Soup", "3.0"),
              ("Rsvg", "2.0"), ("GtkSource", "3.0"), ("Xkl", "1.0")]:
    gi.require_version(ns, v); importlib.import_module("gi.repository." + ns)
# Resolve one SugarExt GType: this opens libsugarext.so for real (a typelib import alone does not), which is
# where its missing link to libsugar-eventcontroller showed (.152, 2026-12-09).
from gi.repository import SugarExt; SugarExt.VolumeAlsa.__gtype__
# GSettings schemas the shell and metacity read at startup: a missing one is a g_error, which stops the process with
# a trap (attempt 19 on .152: org.sugarlabs.date and org.gnome.metacity). lookup() checks without aborting.
from gi.repository import Gio
src = Gio.SettingsSchemaSource.get_default()
need = ["org.sugarlabs", "org.sugarlabs.user", "org.sugarlabs.date", "org.sugarlabs.font", "org.sugarlabs.desktop",
        "org.sugarlabs.frame", "org.sugarlabs.journal", "org.sugarlabs.sound", "org.sugarlabs.screen",
        "org.sugarlabs.power", "org.sugarlabs.network", "org.sugarlabs.collaboration", "org.sugarlabs.system.proxy",
        "org.sugarlabs.peripherals.keyboard", "org.gnome.desktop.interface", "org.gnome.desktop.wm.preferences",
        "org.gnome.metacity"]
missing = [s for s in need if src is None or src.lookup(s, True) is None]
assert not missing, "GSettings schemas missing: " + " ".join(missing)
print("import probe: OK")' || { echo "import probe FAILED" >&2; exit 6; }
fi
# A-49/N6 (v02cy): import every cythonized sugar3 extension for real. The package hook ships
# the .so and drops its .pyc twin at install time (N18/A-83 -- FileFinder loads the extension
# first, so the twin is dead weight); this exercises each one under the same pentium2 qemu
# as everything above -- including the GI-namespace modules the desk census could not import
# (D5 import-results: 37/58 OK on the desk, 21 blocked only on host typelibs the target tree
# has). Generic: flavours without extensions find nothing and skip silently.
CY_SP=$(ls -d "$O"/target/usr/lib/python3.*/site-packages 2>/dev/null | head -1)
if [ -n "$CY_SP" ] && [ -d "$CY_SP/sugar3" ]; then
  CY_MODS=$(cd "$CY_SP" && find sugar3 -name '*.so' | sed 's|\.so$||; s|/|.|g' | sort | tr '\n' ' ')
  if [ -n "$CY_MODS" ]; then
    CY_MODS="$CY_MODS" XDG_DATA_DIRS="$O/target/usr/share" "$O"/host/bin/qemu-i386 -cpu pentium2 -L "$O/target" "$O/target/usr/bin/python3" -c '
import os, importlib
mods = os.environ["CY_MODS"].split()
for m in mods:
    importlib.import_module(m)
print("cythonized-extension probe: OK,", len(mods), "modules")' || { echo "cythonized-extension probe FAILED ($flavour)" >&2; exit 6; }
  fi
fi
# B3 (Instruction 43; folded into v02 by A-33): the Terminal stack's GI library -- the Vte-2.91
# typelib from BR2_PACKAGE_VTE that terminal-activity drives. Same QEMU user-mode pentium2 trick
# as the shared probe; the activity check mirrors the read-stack one below.
if [ "$flavour" = v02term ] || [ "$flavour" = v02 ] || [ "$flavour" = v03a ] || [ "$flavour" = v03b ]; then
  XDG_DATA_DIRS="$O/target/usr/share" "$O"/host/bin/qemu-i386 -cpu pentium2 -L "$O/target" "$O/target/usr/bin/python3" -c '
import importlib, gi
gi.require_version("Vte", "2.91"); importlib.import_module("gi.repository.Vte")
print("terminal-stack probe: OK")' || { echo "terminal-stack probe FAILED ($flavour)" >&2; exit 6; }
  [ -d "$O/target/usr/share/sugar/activities/Terminal.activity" ] || { echo "Terminal.activity not installed ($flavour)" >&2; exit 6; }
fi
# B4 (Instruction 43): the Read stack's own GI libraries -- the EvinceDocument/EvinceView 3.0
# typelibs from BR2_PACKAGE_EVINCE that readactivity's evinceadapter requires (evinceadapter.py:7-8).
# Kept out of the shared probe above because v01/v02term have no Evince (it would fail there);
# A-33 (2026-12-13) folded B4 into v02, so the probe now runs for v02 as well.
if [ "$flavour" = v02read ] || [ "$flavour" = v02 ] || [ "$flavour" = v03a ] || [ "$flavour" = v03b ]; then
  XDG_DATA_DIRS="$O/target/usr/share" "$O"/host/bin/qemu-i386 -cpu pentium2 -L "$O/target" "$O/target/usr/bin/python3" -c '
import importlib, gi
for ns, v in [("EvinceDocument", "3.0"), ("EvinceView", "3.0")]:
    gi.require_version(ns, v); importlib.import_module("gi.repository." + ns)
print("read-stack probe: OK")' || { echo "read-stack probe FAILED ($flavour)" >&2; exit 6; }
  [ -d "$O/target/usr/share/sugar/activities/Read.activity" ] || { echo "Read.activity not installed ($flavour)" >&2; exit 6; }
fi
# B5 (Instruction 43): the Write stack's own GI libraries -- the Abi-3.0 typelib from BR2_PACKAGE_ABIWORD
# that write-activity's widgets.py requires (widgets.py: gi.require_version("Abi", "2.9"), falling back to
# "3.0"). A-37 (2026-12-13) folded B5 into v02 after attempt 8 went green, so the probe runs for v02
# as well (same pattern as the read-stack fold above). Also checks the abiword
# binary and the installed activity -- the whole point of B5 is that this runs on an XO, not here.
if [ "$flavour" = v02write ] || [ "$flavour" = v02 ] || [ "$flavour" = v03a ] || [ "$flavour" = v03b ]; then
  XDG_DATA_DIRS="$O/target/usr/share" "$O"/host/bin/qemu-i386 -cpu pentium2 -L "$O/target" "$O/target/usr/bin/python3" -c '
import importlib, gi
gi.require_version("Abi", "3.0"); importlib.import_module("gi.repository.Abi")
print("write-stack probe: OK")' || { echo "$flavour: write-stack probe FAILED" >&2; exit 6; }
  [ -d "$O/target/usr/share/sugar/activities/Write.activity" ] || { echo "$flavour: Write.activity not installed" >&2; exit 6; }
  [ -x "$O/target/usr/bin/abiword" ] || { echo "$flavour: abiword binary not installed" >&2; exit 6; }
fi
# B6 (Instruction 43): the Chat collaboration stack. Gabble registers as MC 5's XMPP connection
# manager; the probe checks its binary and service registration next to the MC/AccountManager/
# salut services v02 already ships -- the "with introspection" half of the queue's B6 check.
# v02cy ships the same stack (A-49/N6: cythonized sugar3 on the v02chat base), so it runs too;
# v02chate16 (N23) likewise (v02chat verbatim + E16); v02zy (N25) likewise (v02chat verbatim
# + the WP-13 zygote); v03a (D23) likewise (v02chat verbatim + the ten Tier-1 activities).
if [ "$flavour" = v02chat ] || [ "$flavour" = v02cy ] || [ "$flavour" = v02chate16 ] || [ "$flavour" = v02zy ] || [ "$flavour" = v03a ] || [ "$flavour" = v03b ] || [ "$flavour" = v02share ] || [ "$flavour" = v02next ]; then
  GFOUND=$(find "$O/target/usr/lib/telepathy" "$O/target/usr/share/telepathy" "$O/target/usr/share/dbus-1" -name '*gabble*' 2>/dev/null)
  echo "$GFOUND" | grep -q "lib/telepathy" || { echo "v02chat: gabble binary not installed under target/usr/lib/telepathy" >&2; exit 6; }
  echo "$GFOUND" | grep -qE '\.(manager|service)$' || { echo "v02chat: gabble service registration (.manager/.service) not installed" >&2; exit 6; }
  # Content check (2026-12-13): a FAILED write-mgr-file run leaves a TRUNCATED-but-empty
  # gabble.manager in the build tree (the > $@ redirect creates it before the exec fails);
  # make then treats it as newer than its .c prereqs and installs the empty file. The
  # existence check above passes on it. Attempt 2 shipped one until this was added.
  MGR="$O/target/usr/share/telepathy/managers/gabble.manager"
  [ -s "$MGR" ] || { echo "v02chat: gabble.manager is EMPTY -- failed write-mgr-file run left a truncated file; 'make telepathy-gabble-dirclean' in the output dir, then resume" >&2; exit 6; }
  head -n1 "$MGR" | grep -q '^\[ConnectionManager\]' || { echo "v02chat: gabble.manager is not a GKeyFile (first line: $(head -n1 "$MGR"))" >&2; exit 6; }
  for svc in MissionControl5 AccountManager salut; do
    find "$O/target/usr/share" \( -name "*${svc}*.service" -o -name "*${svc}*.manager" \) 2>/dev/null | grep -q . || { echo "v02chat: $svc service not installed" >&2; exit 6; }
  done
  echo "chat-stack probe: OK ($(echo "$GFOUND" | head -1))"
fi
# N58 (A-246; A-250): v02share = the v02chat stack plus AbiWord's collab plugin with
# ONLY the Sugar/OLPC backend (BR2_PACKAGE_ABIWORD_COLLAB=y in its fragment). The
# plugin is this flavour's whole reason to exist -- Write's abicollab.olpc share
# commands live in it -- so fail closed when it did not land, and check the interface
# string inside it (a collab.so without the sugar handler would pass an existence
# test). N60 (A-251): v02next copies the v02share fragment, so it carries the plugin
# too and the same probe runs for it.
if [ "$flavour" = v02share ] || [ "$flavour" = v02next ]; then
  COLL="$O/target/usr/lib/abiword-3.0/plugins/collab.so"
  [ -f "$COLL" ] || { echo "$flavour: collab plugin not installed ($COLL)" >&2; exit 6; }
  strings "$COLL" | grep -q "abicollab.olpc" || { echo "$flavour: collab.so lacks the abicollab.olpc interface -- wrong backend set?" >&2; exit 6; }
  echo "collab probe: OK ($COLL; plugins: $(ls "$O/target/usr/lib/abiword-3.0/plugins" | tr '\n' ' '))"
fi
# N25/A-98 (WP-13): the v02zy zygote flavour; N60 (A-251): v02next carries the same
# zygote -- with N65's start -- on the v02share stack, so the same checks run for
# both, with one exception: python-gobject 0002 (A-99: the lazy-docstring fix rides
# N25) lives in patches/perf, which only v02zy reads; the zygote is proven without
# it on a VM (N65 phase 2), so that check stays v02zy-only. Static checks first: the
# installed sugar-activity3 must be the D26 client (grep its "zygote hit" marker --
# the toolkit's two-line wrapper installs the SAME path; our package depends on the
# toolkit so ours lands last, and this catches any regression), the zygote, the
# session starter and the N65/A-347 watcher must be installed. Then the live proof
# under pentium2 qemu against the target tree (the D26 harness shape, minus the
# X-dependent half): the zygote preloads, AUDITS clean (D21's fail-closed
# contract: no X connections, no dbus connections held) and reaches LISTENING.
# Bounded wait (the zygote dies early on an audit failure, so also watch for
# process death), then TERM -- its handler unlinks the socket on the way out.
if [ "$flavour" = v02zy ] || [ "$flavour" = v02next ]; then
  CLI="$O/target/usr/bin/sugar-activity3"
  [ -f "$CLI" ] || { echo "$flavour: $CLI not installed" >&2; exit 6; }
  grep -q "zygote hit" "$CLI" || { echo "$flavour: $CLI is not the D26 zygote client (no 'zygote hit' marker) -- did sugar-toolkit-gtk3's wrapper overwrite it?" >&2; exit 6; }
  [ -f "$O/target/usr/lib/sugar-zygote/zygote.py" ] || { echo "$flavour: zygote.py not installed under target/usr/lib/sugar-zygote" >&2; exit 6; }
  [ -x "$O/target/usr/bin/sugar-zygote" ] || { echo "$flavour: the sugar-zygote session starter not installed" >&2; exit 6; }
  [ -x "$O/target/usr/bin/sugar-zygote-watch" ] || { echo "$flavour: the N65/A-347 zygote watcher not installed" >&2; exit 6; }
  if [ "$flavour" = v02zy ]; then
    PYGI=$(ls -d "$O"/build/python-gobject-*/ 2>/dev/null | head -1)
    { [ -n "$PYGI" ] && grep -q "_quiet_docstrings" "${PYGI}gi/types.py"; } || { echo "v02zy: python-gobject 0002 (A-99 lazy docstrings) not in the built tree (${PYGI:-none})" >&2; exit 6; }
  fi
  # N60 (2026-12-28): the live probe is structurally impossible under qemu-user
  # on this host, verified two ways: (1) ANY guest process sees tasks=2 in
  # /proc/self/task (a trivial script included -- /proc passes through and
  # qemu-i386 10.2.0 runs two host threads), so the fail-closed audit ("no
  # socket and one thread") can never pass; (2) the 0.3 self-reexec dies
  # because the guest execve passes through to the host kernel, which lacks
  # the target's musl INTERP (/lib/ld-musl-i386.so.1 ships only inside the
  # image, and the build host has no sudo to place it). The zygote itself is
  # proven on real targets: N68 (VM: threads=1, LISTENING), K43 (card: 120/120
  # launches, no re-exec), N45 (VM: LISTENING). SKIP_ZYGOTE_LIVE_PROBE=1 skips
  # the live half only (the static install checks above still run) -- for a
  # build whose zygote is proven elsewhere and whose VM checklist re-proves it
  # live; the N60 report carries the full diagnosis. Never set this to skip a
  # real fault.
  if [ -n "${SKIP_ZYGOTE_LIVE_PROBE:-}" ]; then
    echo "$flavour: zygote live probe SKIPPED (SKIP_ZYGOTE_LIVE_PROBE set; qemu-user shows tasks=2 to every guest -- see the N60 report; the VM proof must cover the zygote)"
  else
    ZRUN="$O/../$flavour-zygote-probe"
    rm -rf "$ZRUN"; mkdir -p "$ZRUN/home"
    ZLOGF="$ZRUN/zygote.log"
    env HOME="$ZRUN/home" SUGAR_HOME="$ZRUN/sugar-home" SUGAR_PROFILE=default \
        XDG_DATA_DIRS="$O/target/usr/share" GI_TYPELIB_PATH="$O/target/usr/lib/girepository-1.0" \
        GDK_BACKEND=x11 GDK_GL=disable NO_AT_BRIDGE=1 \
        "$O/host/bin/qemu-i386" -cpu pentium2 -L "$O/target" "$O/target/usr/bin/python3" \
        "$O/target/usr/lib/sugar-zygote/zygote.py" --socket "$ZRUN/zygote.sock" --log "$ZLOGF" &
    ZPID=$!
    zt=0
    while [ $zt -lt 240 ] && ! grep -q "LISTENING" "$ZLOGF" 2>/dev/null && kill -0 $ZPID 2>/dev/null; do
      sleep 2; zt=$((zt + 2))
    done
    if grep -q "LISTENING" "$ZLOGF" 2>/dev/null && grep -q "AUDIT: no X11 connections, no dbus connections" "$ZLOGF"; then
      echo "zygote probe: OK (LISTENING after ${zt}s; AUDIT clean: no X11, no dbus)"
    else
      kill $ZPID 2>/dev/null || true
      echo "$flavour: zygote probe FAILED -- log tail:" >&2
      tail -5 "$ZLOGF" >&2 2>/dev/null || true
      exit 6
    fi
    kill $ZPID 2>/dev/null || true
    wait $ZPID 2>/dev/null || true
    rm -rf "$ZRUN"
  fi
fi
# N60 (A-251/A-339): v02next installs the XO-1's own-keys udev rule (D96) via
# post-build.sh ("v02next" in the post-build args). It is not a package patch, so
# nothing else would catch its absence -- fail closed here, before the tree goes
# near a card. Proven on a VM (A-340/A-341); hardware checks: K34, O24.
if [ "$flavour" = v02next ]; then
  [ -f "$O/target/lib/udev/rules.d/90-olpc-xo1-own-keys.rules" ] || { echo "v02next: D96 udev rule not installed under target/lib/udev/rules.d (post-build 'v02next' arg missing?)" >&2; exit 6; }
  echo "v02next: D96 udev rule installed (90-olpc-xo1-own-keys.rules)"
fi
# v02 (A-29 delta 3): the ssl module must really import under pentium2 (no SSE) -- A-28's card
# check found no TLS client at all in v0.1; this delta adds it, and this probe is where a
# missing or broken one gets caught before the tree goes near an XO.
if [ "$flavour" = v02 ] || [ "$flavour" = v02term ] || [ "$flavour" = v02read ] || [ "$flavour" = v02write ] || [ "$flavour" = v02chat ] || [ "$flavour" = v02cy ] || [ "$flavour" = v02chate16 ] || [ "$flavour" = v02zy ] || [ "$flavour" = v03a ] || [ "$flavour" = v03b ] || [ "$flavour" = v02share ] || [ "$flavour" = v02next ]; then
  XDG_DATA_DIRS="$O/target/usr/share" "$O"/host/bin/qemu-i386 -cpu pentium2 -L "$O/target" "$O/target/usr/bin/python3" -c 'import ssl; print("ssl probe: OK,", ssl.OPENSSL_VERSION)' || { echo "v02 line: ssl probe FAILED" >&2; exit 6; }
fi
# D23/D37: v03a ships the ten Tier-1 bundles and v03b adds Labyrinth (the one packaged
# Tier-2 candidate) on top -- verify each landed under the target tree and that Speak's
# core-only install really dropped bot/ (A-85 Q2). Bundle dir names follow
# olpc-install-activity.sh: activity.info's name, spaces stripped.
if [ "$flavour" = v03a ] || [ "$flavour" = v03b ]; then
  V03_BUNDLES="Speak Record Log Measure ImageViewer Portfolio Abacus Pippy Chart Clock"
  if [ "$flavour" = v03b ]; then V03_BUNDLES="$V03_BUNDLES Labyrinth"; fi
  for b in $V03_BUNDLES; do
    [ -d "$O/target/usr/share/sugar/activities/$b.activity" ] || { echo "$flavour: $b.activity not installed under target/usr/share/sugar/activities" >&2; exit 6; }
  done
  [ ! -e "$O/target/usr/share/sugar/activities/Speak.activity/bot" ] || { echo "$flavour: Speak shipped bot/ -- core-only violation (A-85 Q2)" >&2; exit 6; }
  echo "$flavour bundle check ok: ten Tier-1 activities (+ Labyrinth on v03b) installed, Speak core-only (no bot/)"
fi
# A-247 section 4 (2026-12-24): on a tree where step 2 (scripts/build-alt-kernel.sh)
# has not run yet, the alt-kernel tarball does not exist and the SD-image substep
# cannot cut an image. That is not a build failure -- the system and kernel builds
# are complete at that point -- so say what to do next and let build.sh exit 0.
# mk-v02-sdimage.sh itself stays fail-closed: step 3 run directly on a tarball-less
# tree must still fail (A-247). The guard never masks a present tarball nor a
# slot-check config error; both fall through to the real substep, which polices them.
alt_kernel_guard() {
  [ -n "${ALT_KERNEL_TAR:-}" ] && return 1   # explicit tarball: mk-v02-sdimage polices it
  local want akt
  want=$(sh "$EXT/scripts/alt-kernel-slot-check.sh" want 2>/dev/null) || return 1
  akt=$BR/output/alt-kernels/kernel-xo1-$want.tar
  [ -f "$akt" ] && return 1                  # tarball present: run the real substep
  echo "build.sh [$flavour]: no alt-kernel tarball at $akt -- now build the 7.4 kernel, step 2"
  echo "  (docs/BUILDING.md step 2: ALT_KERNEL_HOST_DIR=$BR/$O/host scripts/build-alt-kernel.sh xo1 <linux-7.4-src> $want $BR),"
  echo "  then re-run this flavour's SD-image step. System and kernel builds are complete; exiting 0. (A-247 section 4.)"
  return 0
}
# v01 (Instruction 41): the image's kernel must be the one 38 measured as 'devmem' -- verify it in
# the built kernel's config, don't assume. Then build the XO-1-only SD image. v02 keeps the same
# kernel requirement and builds its own SD image name (beetx-v02pre-xo1.img).
if [ "$flavour" = v01 ] || [ "$flavour" = v01os ] || [ "$flavour" = v01os-lto ] || [ "$flavour" = v01rust ] || [ "$flavour" = v02 ] || [ "$flavour" = v02term ] || [ "$flavour" = v02read ] || [ "$flavour" = v02write ] || [ "$flavour" = v02chat ] || [ "$flavour" = v02cy ] || [ "$flavour" = v02chate16 ] || [ "$flavour" = v02zy ] || [ "$flavour" = v03a ] || [ "$flavour" = v03b ] || [ "$flavour" = v02share ] || [ "$flavour" = v02next ]; then
  KCONF=$(ls "$O"/build/linux-*/.config 2>/dev/null | head -1)
  [ -n "$KCONF" ] || { echo "kernel: no built kernel config found under $O/build" >&2; exit 7; }
  for opt in CONFIG_X86_MSR CONFIG_X86_IOPL_IOPERM CONFIG_DEVMEM CONFIG_STRICT_DEVMEM; do
    grep -q "^$opt=y$" "$KCONF" || { echo "kernel: config missing $opt=y ($KCONF)" >&2; exit 7; }
  done
  grep -q '^# CONFIG_IO_STRICT_DEVMEM is not set$' "$KCONF" || { echo "kernel: CONFIG_IO_STRICT_DEVMEM must be off ($KCONF)" >&2; exit 7; }
  echo "kernel config check ok ($KCONF): MSR, IOPL/IOPERM, DEVMEM, STRICT_DEVMEM on; IO_STRICT off"
  case "$flavour" in
    v02)     if ! alt_kernel_guard; then "$EXT/scripts/mk-v02-sdimage.sh" "$BR" "$O"; fi ;;
    v01)     "$EXT/scripts/mk-v01-sdimage.sh" "$BR" "$O" ;;
    # B8 (Instruction 43): v01os is the v0.1 stack at -Os for the WP-19 size measurement.
    # Build only: no SD image -- the shipped v0.1 image stays untouched by a measurement flavour.
    v01os)   echo "v01os: no SD image (B8 measurement build; rootfs + checks are the milestone)" ;;
    # B11/N5 (Instruction 44): v01os-lto is the LTO libpython measurement on the same -Os config.
    v01os-lto) echo "v01os-lto: no SD image (B11 measurement build; sizes vs v01os + checks are the milestone)" ;;
    # B9/N7 (Instruction 44, A-68 build lane): v01rust is the WP-16 Rust pilot --
    # the v01os stack plus powstatd (C/libdbus) and powstatd-rs (Rust/std-only),
    # same org.beetx.Powstat interface. Build only: the milestone is check-elf
    # PASS + the stripped daemon sizes; card measurement is a later card item.
    v01rust)  echo "v01rust: no SD image (B9/WP-16 pilot; check-elf + daemon sizes are the milestone)" ;;
    # B3 milestone = rootfs + checks in output/xo1-v02term; the verified v0.2-pre SD image stays
    # untouched, and no v02term SD image ships until the stack is folded back into v02.
    v02term) echo "v02term: no SD image (rootfs + checks are the milestone; see the fragment header)" ;;
    # B4 milestone = rootfs + checks in output/xo1-v02read; same reasoning as v02term.
    v02read) echo "v02read: no SD image (rootfs + checks are the milestone; see the fragment header)" ;;
    # B5 milestone = rootfs + checks in output/xo1-v02write; same reasoning as v02read.
    v02write) echo "v02write: no SD image (rootfs + checks are the milestone; see the fragment header)" ;;
    # B6b (A-41, 2026-12-14): v02chat is the next card candidate (v02 + Chat + audio):
    # its own SD image directory with its own SHA256SUMS; sdimage-v02 stays untouched.
    v02chat) if ! alt_kernel_guard; then "$EXT/scripts/mk-v02-sdimage.sh" "$BR" "$O" v02chat; fi ;;
    # A-49/N6 (D5 import-cost workpackage, 2026-12-16): v02cy is the v02chat stack with the
    # sugar3 leaves cythonized into i586 .so extensions (BR2_PACKAGE_SUGAR_TOOLKIT_GTK3_CYTHON).
    # Its own SD image name + directory (beetx-v02cy-xo1.img under output/sdimage-v02cy);
    # sdimage-v02chat stays the B6b candidate until an image carries this and passes on a card.
    v02cy)   if ! alt_kernel_guard; then "$EXT/scripts/mk-v02-sdimage.sh" "$BR" "$O" v02cy; fi ;;
    # WP-10/N23 (A-87, 2026-12-16): v02chate16 is the E16 desktop-session
    # scratch flavour (v02chat verbatim + package/e16, DR16 1.0.32). Build
    # only: the milestone is check-elf PASS + the e16 binary in the target
    # tree; no SD image is cut from it (N23: "no image change to any shipped
    # flavour" -- and none from this one either until the architect says so).
    v02chate16) echo "v02chate16: no SD image (scratch flavour; check-elf + the e16 binary are the milestone)" ;;
    # WP-13/N25 (A-98, 2026-12-17): v02zy is the v02chat stack plus the D26-proven
    # activity zygote (package/sugar-zygote + the session starter). It IS K8's card
    # image after O14: own image name + directory (beetx-v02zy-xo1.img under
    # output/sdimage-v02zy); sdimage-v02chat and sdimage-v02cy stay untouched.
    v02zy)   if ! alt_kernel_guard; then "$EXT/scripts/mk-v02-sdimage.sh" "$BR" "$O" v02zy; fi ;;
    # N58 (A-246; redirected by A-250, 2026-12-24): v02share is the v02chat stack plus
    # AbiWord's collab plugin (Sugar/OLPC backend only) -- Write's text sharing. Made the
    # way v02cy was: own fragment, own image name + directory (beetx-v02share-xo1.img
    # under output/sdimage-v02share); sdimage-v02chat stays the frozen v0.1 recipe's
    # output (A-250: nothing for v0.2 goes into v02chat or a default it uses).
    v02share) if ! alt_kernel_guard; then "$EXT/scripts/mk-v02-sdimage.sh" "$BR" "$O" v02share; fi ;;
    # N60 (A-251, 2026-12-28): v02next is the v0.2 test image -- the v02share stack
    # plus patches/v0.2 and the zygote with N65's start; own image name + directory
    # (beetx-v02next-xo1.img under output/sdimage-v02next); nothing else is touched.
    v02next) if ! alt_kernel_guard; then "$EXT/scripts/mk-v02-sdimage.sh" "$BR" "$O" v02next; fi ;;
    # D23 (TASKS row D23; D11 §4 Tier 1; A-85 Q1/Q2 + A-87, 2026-12-17): v03a is
    # the v0.3 Tier-1 activity wave -- v02chat verbatim plus the ten recipe-only
    # packages (Speak core-only per A-85 Q2). Scratch flavour like v02chate16:
    # build only; N22's milestone is check-elf PASS + the ten bundles in the
    # target tree; no SD image is cut from it until the architect folds the wave
    # back. Physics is not in the delta (Q-D23-1, report §5).
    v03a)    echo "v03a: no SD image (scratch flavour; check-elf + the ten Tier-1 bundles are the milestone)" ;;
    # D37 (TASKS row D37; D11 §4 Tier 2; A-109 + the A-116 order, 2026-12-18): v03b is
    # the v0.3 Tier-2 wave -- v03a verbatim plus Labyrinth (the one Tier-2 candidate the
    # audit packaged; Distance/TamTam flagged -- Q-D37-1/Q-D37-2, report §4-§5). Scratch
    # flavour: build only; no SD image; gated on the N27 space recovery.
    v03b)    echo "v03b: no SD image (scratch flavour; check-elf + the Tier-1+Labyrinth bundles are the milestone)" ;;
  esac
fi
for f in rootfs.tar rootfs.ext2; do [ -f "$O/images/$f" ] && echo "$f: $(sha256sum "$O/images/$f")"; done
true
