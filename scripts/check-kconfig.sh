#!/bin/sh
# check-kconfig.sh KSRC ARCH BASE_DEFCONFIG FRAGMENT...
# Merges fragments onto the base defconfig and reports every requested
# option that did not survive (missing symbol or unmet dependency).
set -eu
KSRC=$1; ARCH=$2; BASE=$3; shift 3
O=$(mktemp -d)
make -s -C "$KSRC" O="$O" ARCH="$ARCH" "$BASE" >/dev/null
"$KSRC/scripts/kconfig/merge_config.sh" -m -O "$O" "$O/.config" "$@" >/dev/null 2>&1
make -s -C "$KSRC" O="$O" ARCH="$ARCH" olddefconfig >/dev/null
R=$(mktemp)
for f in "$@"; do
  grep -hE '^(CONFIG_[A-Za-z0-9_]+=|# CONFIG_[A-Za-z0-9_]+ is not set)' "$f" | while read -r line; do
    case "$line" in
      "# CONFIG_"*) sym=${line#\# }; sym=${sym%% *}; want="n" ;;
      *) sym=${line%%=*}; want=${line#*=} ;;
    esac
    got=$(grep -E "^$sym=|^# $sym is not set" "$O/.config" | head -1)
    case "$got" in "# "*) gv=n ;; "") gv=n ;; *) gv=${got#*=} ;; esac
    [ "$want" = "$gv" ] || echo "  MISMATCH $sym want=$want got=$gv"
  done
done > "$R"
cat "$R"; rc=0; [ -s "$R" ] && rc=1
rm -rf "$O" "$R"
exit $rc
