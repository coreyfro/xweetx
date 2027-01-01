#!/bin/sh
# Build the same Python in several ways, to find out which is fastest on an XO-1. Nothing is installed anywhere.
#   build.sh SOURCE HOSTDIR OUT [WAY...]
#     SOURCE   an unpacked Python tree with Buildroot's patches, never built in (copy it: cp -r; make distclean)
#     HOSTDIR  Buildroot's output/<flavour>/host: the XO-1's compiler, its own python3 and qemu-i386
#     OUT      a new folder; what an XO needs of each way ends up in OUT/ready/WAY, for compare.py
# Ways: ship    as our image up to v0.1.1
#       switch  the fast interpreter loop and direct calls inside the library
#       static  the same loop, the library inside the program
#       nopie   static, and at a fixed address in memory
#       trained nopie, compiled again with what the first one learned from train.py (profile-guided): the winner on a
#               real XO-1 (K81), and since then how our image builds it (external.mk)
#       plain   trained, with the slow loop: on the XO-1's old processor the fast one alone gained nothing. Not built
#               unless asked for
set -eu
here=$(cd "$(dirname "$0")" && pwd)
src=$(cd "$1" && pwd) host=$2; mkdir -p "$3"; out=$(cd "$3" && pwd); shift 3
[ $# -gt 0 ] || set -- ship switch static nopie trained
T=${TARGET:-i586-buildroot-linux-musl}
CC=${CC:-$host/bin/$T-gcc} STRIP=${STRIP:-$host/bin/$T-strip}
BUILDPY=${BUILDPY:-$host/bin/python3}
RUN=${RUN-$host/bin/qemu-i386 -cpu pentium2 -L $host/$T/sysroot}   # runs an XO-1 program on this computer
J=${J:-4}
base="-O2 ${ARCHFLAGS:--march=geode}"

fail() { tail -n 5 "$1" >&2; echo "stopped: see $PWD/$1" >&2; exit 1; }

one() {  # one FOLDER CFLAGS LDFLAGS CONFIGURE-OPTIONS...
    d=$out/$1 cf=$2 lf=$3; shift 3
    mkdir -p "$d"; cd "$d"
    CC="$CC" CFLAGS="$base $cf" LDFLAGS="$lf" ac_cv_file__dev_ptmx=yes ac_cv_file__dev_ptc=yes \
        ac_cv_buggy_getaddrinfo=no ac_cv_working_tzset=yes ac_cv_little_endian_double=yes \
        ax_cv_check_cflags__Werror__msse__msse2__msse3__msse4_1__msse4_2=no ax_cv_check_cflags__Werror__mavx2=no \
        "$src/configure" --host="$T" --build="$(sh "$src/config.guess")" --prefix=/usr --with-build-python="$BUILDPY" \
        --without-ensurepip --disable-test-modules "$@" > configure.log 2>&1 || fail configure.log
    targets=python; case " $* " in *" --enable-shared "*) targets="libpython3.14.so python";; esac
    make -j"$J" $targets > make.log 2>&1 || fail make.log
    r=$out/ready/${d##*/}; mkdir -p "$r"
    for f in python libpython3.14.so.1.0; do [ ! -f $f ] || "$STRIP" -o "$r/$f" "$f"; done
    grep -q '^#define HAVE_COMPUTED_GOTOS' pyconfig.h && l=fast || l=slow
    echo "${d##*/}: built, $l loop, $(cat "$r"/* | wc -c) bytes"
}

for way in "$@"; do
    [ ! -e "$out/$way" ] || { echo "$out/$way is there already" >&2; exit 1; }
    case $way in
    ship)   one ship "" "" --enable-shared ;;
    switch) one switch "-fno-semantic-interposition" "" --enable-shared --with-computed-gotos ;;
    static) one static "" "" --disable-shared --with-computed-gotos ;;
    nopie)  one nopie "-fno-pie" "-no-pie" --disable-shared --with-computed-gotos ;;
    trained|plain)
        # Both passes happen in one folder: gcc finds what it learned by the path of each object file.
        loop=--with-computed-gotos; [ $way = trained ] || loop=--without-computed-gotos
        one $way "-fno-pie -fprofile-generate -fprofile-update=single" "-no-pie -fprofile-generate" --disable-shared $loop
        PYTHONPATH=$src/Lib PYTHONDONTWRITEBYTECODE=1 $RUN ./python -S "$here/train.py"
        n=$(find . -name '*.gcda' | wc -l); [ "$n" -gt 100 ] || { echo "$way: only $n profiles" >&2; exit 1; }
        make clean-retain-profile > clean.log 2>&1 || fail clean.log
        one $way "-fno-pie -fprofile-use -fprofile-correction -Wno-missing-profile" "-no-pie -fprofile-use" \
            --disable-shared $loop ;;
    *) echo "no such way: $way" >&2; exit 2 ;;
    esac
done
