#!/bin/sh
# build-qemu-fixed.sh -- QEMU 11.0.2 (i386 only) with the x87 store fault fixed (N74, A-292).
# No root, nothing outside DEST. Usage: tools/build-qemu-fixed.sh [DEST] [JOBS]   (default ~/qemu-fixed, 4)
# Then put DEST/bin first in PATH: every VM script of ours finds qemu-system-i386 there.
set -eu
DEST=${1:-$HOME/qemu-fixed}; JOBS=${2:-4}
HERE=$(cd "$(dirname "$0")" && pwd)
V=11.0.2
SHA=3745f6ea88e2e87fe0dc838b2b1d4e0a770bf48e01a1d5a186842a1fff76ccf5
miss=
for p in glib-2.0:libglib2.0-dev pixman-1:libpixman-1-dev slirp:libslirp-dev libpng:libpng-dev zlib:zlib1g-dev; do
    pkg-config --exists "${p%%:*}" 2>/dev/null || miss="$miss ${p##*:}"
done
command -v ninja >/dev/null || miss="$miss ninja-build"
python3 -c 'import ensurepip, venv' 2>/dev/null || miss="$miss python3-venv"
if [ -n "$miss" ]; then
    echo "Missing. For the owner: sudo apt-get install -y$miss" >&2; exit 3
fi
mkdir -p "$DEST"; cd "$DEST"
[ -f "qemu-$V.tar.xz" ] || curl -fL -o "qemu-$V.tar.xz" "https://download.qemu.org/qemu-$V.tar.xz"
echo "$SHA  qemu-$V.tar.xz" | sha256sum -c -
if [ ! -f "qemu-$V/.patched" ]; then
    [ -d "qemu-$V" ] || tar xJf "qemu-$V.tar.xz"
    patch -d "qemu-$V" -p1 < "$HERE/qemu-fix/0001-access_ptr-size-check.patch"
    touch "qemu-$V/.patched"
fi
mkdir -p build; cd build
[ -f build.ninja ] || "../qemu-$V/configure" --prefix="$DEST" --target-list=i386-softmmu --without-default-features \
    --enable-tcg --enable-pixman --enable-slirp --enable-png --disable-docs --disable-tools --disable-guest-agent \
    --with-pkgversion=x87fix > configure.log 2>&1 || { tail -20 configure.log >&2; exit 1; }
nice -n 19 ninja -j "$JOBS" > ninja.log 2>&1 || { tail -20 ninja.log >&2; exit 1; }
ninja install > install.log 2>&1
"$DEST/bin/qemu-system-i386" --version | head -1
