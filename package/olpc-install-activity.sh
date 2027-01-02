#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# olpc-install-activity.sh SRC TARGET_DIR HOST_DIR -- install one Sugar activity from its source tree, the way
# Sugar's bundlebuilder "install" does, without needing sugar3 on the build host:
#   - the bundle goes to TARGET_DIR/usr/share/sugar/activities/<Name>.activity (Sugar scans that directory);
#   - po/*.po become locale/<lang>/LC_MESSAGES/<bundle_id>.mo (host msgfmt);
#   - left out: git metadata, po/, screenshots/, tests, setup.py, Buildroot's
#     bookkeeping (.files-list*, .applied_patches_list), and prebuilt binaries for other machines
#     (an activity that needs native code builds it for the XO in its own recipe);
#   - the Python files are byte-compiled with the build's own Python (same version as the XO's), so the XO doesn't
#     compile them on every launch (it can't write to /usr/share); the .py files stay, for View Source.
set -eu
SRC=${1:?SRC}; T=${2:?TARGET_DIR}; H=${3:?HOST_DIR}
info="$SRC/activity/activity.info"
[ -f "$info" ] || { echo "olpc-install-activity: no $info" >&2; exit 1; }
val() { sed -n "s/^[[:space:]]*$1[[:space:]]*=[[:space:]]*//p" "$info" | head -1 | sed 's/[[:space:]]*$//'; }
name=$(val name)
bundle_id=$(val bundle_id); [ -n "$bundle_id" ] || bundle_id=$(val service_name)
[ -n "$name" ] && [ -n "$bundle_id" ] || { echo "olpc-install-activity: name or bundle_id missing in $info" >&2; exit 1; }
dest="$T/usr/share/sugar/activities/$(printf '%s' "$name" | tr -d ' ').activity"
rm -rf "$dest"; mkdir -p "$dest"
# Copy the tree, minus what a bundle doesn't ship.
( cd "$SRC" && find . -mindepth 1 \
    \( -name .git -o -name '.git*' -o -name po -o -name screenshots -o -name test -o -name tests \
       -o -name __pycache__ -o -name '*.pyc' -o -name setup.py -o -name '.br_*' -o -name '.stamp_*' \
       -o -name '.files-list*' -o -name '.applied_patches_list' \) -prune \
    -o -print ) | while IFS= read -r f; do
    if [ -d "$SRC/$f" ]; then mkdir -p "$dest/$f"
    else
        # Prebuilt binaries (ELF) come from upstream for other machines: never ship them.
        if head -c4 "$SRC/$f" 2>/dev/null | grep -q 'ELF'; then continue; fi
        cp -p "$SRC/$f" "$dest/$f"
    fi
done
# Translations.
if [ -d "$SRC/po" ]; then
    for po in "$SRC"/po/*.po; do
        [ -f "$po" ] || continue
        lang=$(basename "$po" .po)
        mkdir -p "$dest/locale/$lang/LC_MESSAGES"
        "$H/bin/msgfmt" -o "$dest/locale/$lang/LC_MESSAGES/$bundle_id.mo" "$po" 2>/dev/null \
            || echo "olpc-install-activity: $name: skipped $lang (msgfmt failed)" >&2
    done
fi
# Owner and modes: readable by everyone, scripts keep their execute bit.
find "$dest" -type d -exec chmod 755 {} +
find "$dest" -type f -exec chmod u+rw,go+r,go-w {} +
# Byte-compile for the XO's Python (the build's host python3 is the same version).
"$H/bin/python3" -m compileall -q -j 1 "$dest" >/dev/null || \
    echo "olpc-install-activity: $name: some files did not byte-compile (left as source)" >&2
echo "olpc-install-activity: $name ($bundle_id) -> ${dest#$T}"
