#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# sabotage.sh ROOT -- does the language test notice when something is broken?
#
# Makes copies of an unpacked image (hard links, so they cost nothing), breaks one thing in each, and runs the language test on them.
# Every one has to fail for the right reason. The image itself isn't changed. Takes about a minute.
set -eu
root=$(cd "${1:?usage: sabotage.sh ROOT}" && pwd)
here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d "$(dirname "$root")/sabotage.XXXXXX")
trap 'rm -rf "$work"' EXIT
share=usr/share

# try NAME LANGUAGE WHAT-THE-SHEET-MUST-SAY FILE... : without these files
try() {
    name=$1 language=$2 expected=$3; shift 3
    cp -al "$root" "$work/$name"
    for file; do rm -r "$work/$name/$file"; done
    status=0
    python3 "$here/language-test.py" "$work/$name" "$work/$name-results" --jobs 1 --languages "$language" \
        --activities org.laptop.Calculate > "$work/$name.log" 2>&1 || status=$?
    if [ $status = 1 ] && grep -q "$expected" "$work/$name.log"; then
        echo "ok    without $name: \"$expected\""
    else
        echo "FAIL  without $name: exit $status, and not \"$expected\""
        tail -5 "$work/$name.log"
        touch "$work/wrong"
    fi
}

try 'the Japanese font' ja_JP 'a letter has no font' $share/fonts/xweetx/DroidSansFallbackFull.ttf &
try 'the texts of Calculate' es_MX 'in English, and there is a translation' $share/locale/es/LC_MESSAGES/org.laptop.Calculate.mo &
try 'the Arabic of GTK' ar_EG 'reads in the wrong direction' $share/locale/ar/LC_MESSAGES/gtk30.mo &
try 'a part of Calculate' es_MX 'does not start' $share/sugar/activities/Calculate.activity/numerals.py &
wait
try 'the list of languages' es_MX 'the Language page offers 0 languages' usr/bin/locale
if [ -e "$work/wrong" ]; then exit 1; fi
echo "The language test notices all five."
