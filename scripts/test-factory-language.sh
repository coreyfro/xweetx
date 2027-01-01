#!/bin/sh
# test-factory-language.sh [XKB-DIR] -- xo-factory-language with made-up factory data. Exit 0 = PASS.
# With XKB-DIR (.../share/X11/xkb) the real layouts are used.
set -u
S=$(cd "$(dirname "$0")/.." && pwd)/board/common/rootfs-overlay/usr/sbin/xo-factory-language
T=$(mktemp -d); X=${1:-}; fail=0; k=0
mkdir -p "$T/mo/es/LC_MESSAGES" "$T/mo/pt_BR/LC_MESSAGES" "$T/xkb/symbols"
touch "$T/mo/es/LC_MESSAGES/sugar.mo" "$T/mo/pt_BR/LC_MESSAGES/sugar.mo"
for l in us es ara mn; do printf 'xkb_symbols "olpc" {\nxkb_symbols "olpc2" {\nxkb_symbols "olpcm" {\n' > "$T/xkb/symbols/$l"; done
printf 'xkb_symbols "ps-olpc" {\n' > "$T/xkb/symbols/af"
go() {		# go NAME "TAG=value ..." LANGUAGE MODEL LAYOUTS VARIANTS ("-": nothing written)
	k=$((k + 1)); m=$T/mfg$k; o=$T/out$k; mkdir "$m" "$o"
	for kv in $2; do printf '%s\0' "${kv#*=}" > "$m/${kv%%=*}"; done
	XO_MFG=$m XO_OUT=$o XO_XKB=${X:-$T/xkb} XO_LOCALES=$T/mo sh "$S" > "$o/log" 2>&1
	opt() { sed -n "s/.*\"$1\" \"\(.*\)\"/\1/p" "$o/keyboard.conf" 2>/dev/null; }
	got="$(sed 's/^LANG=//' "$o/language" 2>/dev/null)|$(opt XkbModel)|$(opt XkbLayout)|$(opt XkbVariant)"
	want="$3|$4|$5|$6"
	if [ "$got" = "$want" ]; then echo "ok   $1"; else echo "FAIL $1: $got, not $want"; fail=1; fi
}
go "English XO-1 (the real values)"  "LO=en_US.UTF-8 KL=us KV=olpc KM=olpc"           en_US.utf8 "" us olpc
go "Uruguay, rubber keys"            "LO=es_UY.UTF-8 KL=es KV=olpc KM=olpc"           es_UY.utf8 olpc es olpc
go "Spanish, single keys"            "LO=es_PE.UTF-8 KL=es KV=olpcm KM=olpcm"         es_PE.utf8 olpcm es olpcm
go "two layouts"                     "LO=mn_MN.UTF-8 KL=us,mn KV=olpc2,olpc KM=olpc"  "" "" us,mn olpc2,olpc
go "first one without variant"       "KL=us,es KV=,olpc KM=olpc"                      "" olpc us,es ,olpc
go "Afghanistan without the model"   "KL=af KV=ps-olpc KM=olpc"                       "" "" af ps-olpc
go "Brazil: translation by country"  "LO=pt_BR.UTF-8"                                 pt_BR.utf8 "" "" ""
go "no data at all (XO-4, a VM)"     ""                                               "" "" "" ""
go "unknown layout"                  "LO=es_ES.UTF-8 KL=zz KV=olpc KM=olpc"           es_ES.utf8 "" "" ""
go "unknown variant"                 "KL=us KV=nonsense KM=olpc"                      "" "" "" ""
go "nothing but plain characters"    'LO=es_ES$(touch${IFS}x);.UTF-8 KL=us"'          "" "" us ""
[ $fail = 0 ] && echo PASS || echo FAIL
exit $fail
