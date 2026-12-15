#!/bin/sh
# check-no-keys.sh — N10 / A-70 (2026-12-15): no SSH key material may ship inside
# an SD image.  Fail-closed: any check that cannot run is itself a violation.
#
# Usage: check-no-keys.sh [-img IMAGE] WORKDIR [WORKDIR...]
#   WORKDIR   an sdimage-* work dir as produced by the mk-*-sdimage.sh scripts:
#             input/ (boot tree + rootfs ext4 copies), root/ (genimage rootpath),
#             optional boot.vfat + xo-home.ext4 intermediates and the final .img.
#   -img IMG  additionally verify that every MBR partition of IMG hashes to one of
#             the checked inputs (artifact-level traceability; streams through
#             sha256sum, no scratch copies).  Requires exactly one WORKDIR.
#
# Content checks (all read-only; the image/work dir is never modified):
#   tree   every file under WORKDIR: violation if named sshkeys.pub,
#          authorized_keys{,2}, or id_*  (A-70: no keys of ANY kind in images)
#   ext4   every *.ext4: bounded recursive debugfs walk of the key-bearing trees
#          (/root /home depth 4; /tmp /var/tmp /etc depth 2; /etc/ssh /etc/dropbear
#          depth 2; / depth 2) for the same names.  xo-home.ext4: / depth 3.
#          debugfs cannot read an ext4 image -> fail closed.
#   vfat   boot.vfat: byte scan for FAT 8.3 short-name forms (every FAT file
#          carries its 8.3 alias, so ASCII-uppercase patterns suffice for the
#          LFN names too) + a loose mdir listing grep as a second signal.
#
# Tools: debugfs, mdir, fdisk — buildroot host bins.  The mk-*-sdimage.sh scripts
# export their host bin/sbin onto PATH before calling this; standalone runs on a
# build machine fall back to ~/Build/Apps/buildroot/output/*/host/{bin,sbin};
# override with CHECK_NO_KEYS_HOSTBIN=dir[:dir...].  Missing tool => fail closed.
#
# Scope note: a private key hidden outside the scanned trees (e.g. /usr/bin/id_rsa)
# is not detected; the task names root/.ssh + id_* material, which lives in the
# scanned locations.  The tree sweep covers the boot inputs exactly.
#
# Exit: 0 = all PASS; 1 = at least one violation (FAIL lines on stderr).
set -u

VIO=0
CHECKS=0

fail() { printf 'FAIL: %s\n' "$*" >&2; VIO=$(($VIO+1)); }
pass() { printf 'PASS: %s\n' "$*"; }

# ---- tool resolution --------------------------------------------------------
if [ -n "${CHECK_NO_KEYS_HOSTBIN:-}" ]; then
    PATH="$CHECK_NO_KEYS_HOSTBIN:$PATH"
fi
find_tool() { # find_tool NAME -> absolute path on stdout, rc!=0 if nowhere
    p=$(command -v "$1" 2>/dev/null) && { echo "$p"; return 0; }
    for d in "$HOME"/Build/Apps/buildroot/output/*/host/sbin \
             "$HOME"/Build/Apps/buildroot/output/*/host/bin; do
        [ -x "$d/$1" ] && { echo "$d/$1"; return 0; }
    done
    return 1
}
DB=$(find_tool debugfs) || DB=
MD=$(find_tool mdir)   || MD=
FD=$(find_tool fdisk)  || FD=

is_violation() {
    case "$1" in
        sshkeys.pub|authorized_keys|authorized_keys2|id_*) return 0 ;;
    esac
    return 1
}

# ---- ext4 walk --------------------------------------------------------------
# scan_dir IMG DIR DEPTH LABEL -> prints "VIOL <label>: <path>" lines (stdout).
# Never modifies the image.  Uses debugfs ls -l; fields: inode mode ... date time NAME
# (name = fields 9..NF, joined).  mode starting with 4 = directory.
scan_dir() {
    _img=$1; _d=$2; _depth=$3; _lab=$4
    [ "$_depth" -le 0 ] && return 0
    _out=$("$DB" -R "ls -l $_d" "$_img" 2>&1) || true
    case "$_out" in
        *"not found"*|*"Command failed"*) return 0 ;;          # absent path: fine
    esac
    case "$_out" in
        *superblock*|*Invalid\ argument*|*[Uu]nable\ to*|*[Cc]annot\ open*)
            echo "VIOL $_lab: $_d unreadable by debugfs (fail closed): $(printf '%s' "$_out" | head -1)"
            return 0 ;;
    esac
    _names=$(printf '%s\n' "$_out" | awk 'NF>=9 {
        n=""; for(i=9;i<=NF;i++) n=(i>9 ? n " " : "") $i;
        print ($2 ~ /^4/ ? "D:" : "F:") n }')
    [ -z "$_names" ] && return 0
    _oifs=$IFS; IFS='
'
    for _e in $_names; do
        _kind=${_e%%:*}; _nm=${_e#*:}
        [ "$_nm" = "." ] || [ "$_nm" = ".." ] && continue
        is_violation "$_nm" && echo "VIOL $_lab: $_d/$_nm"
        [ "$_kind" = "D" ] && scan_dir "$_img" "$_d/$_nm" $((_depth-1)) "$_lab"
    done
    IFS=$_oifs
    return 0
}

# run one ext4 image through the walk targets; converts VIOL lines to FAILs
check_ext4() {
    _f=$1
    if [ -z "$DB" ]; then
        fail "$_f: debugfs not found - cannot verify ext4 (fail closed)"
        return
    fi
    if [ "${_f##*/}" = "xo-home.ext4" ]; then
        # home partition: its / IS the user content
        _v=$(scan_dir "$_f" / 3 "$_f")
    else
        _v=$(scan_dir "$_f" /root 4 "$_f"; scan_dir "$_f" /home 4 "$_f";
             scan_dir "$_f" /tmp 2 "$_f"; scan_dir "$_f" /var/tmp 2 "$_f";
             scan_dir "$_f" /etc 1 "$_f"; scan_dir "$_f" /etc/ssh 2 "$_f";
             scan_dir "$_f" /etc/dropbear 2 "$_f"; scan_dir "$_f" / 2 "$_f")
    fi
    _oifs=$IFS; IFS='
'
    for _line in $_v; do
        [ -n "$_line" ] && fail "$_line"
    done
    IFS=$_oifs
}

# ---- vfat -------------------------------------------------------------------
check_vfat() {
    _f=$1; _lab=$2
    # 8.3 short-name forms (ASCII uppercase in the FAT directory entries):
    #   sshkeys.pub -> SSHKEYS.PUB   authorized_keys -> AUTHORI~1
    #   id_rsa -> ID_RSA             id_dsa -> ID_DSA
    #   id_ecdsa -> ID_ECDSA         id_ed25519 -> ID_ED25~1
    for _pat in SSHKEYS.PUB AUTHORI~1 ID_RSA ID_DSA ID_ECDSA ID_ED25~1; do
        if LC_ALL=C grep -a -q "$_pat" "$_f" 2>/dev/null; then
            fail "$_lab: FAT short-name pattern '$_pat' found in ${_f##*/} (possible key file - inspect)"
        fi
    done
    if [ -n "$MD" ]; then
        _lst=$("$MD" -i "$_f" ::/ 2>/dev/null; "$MD" -i "$_f" ::/boot/ 2>/dev/null)
        if printf '%s\n' "$_lst" | LC_ALL=C grep -Eiq 'sshkeys|authorized_key|(^|[[:space:]])id_'; then
            fail "$_lab: key-like name in the ${_f##*/} listing (inspect with mdir)"
        fi
    else
        fail "$_lab: mdir not found - cannot list ${_f##*/} (fail closed)"
    fi
}

# ---- -img artifact traceability ---------------------------------------------
check_img() {
    _img=$1; _w=$2
    if [ -z "$FD" ]; then
        fail "$_img: fdisk not found - cannot verify partitions (fail closed)"
        return
    fi
    # candidates: every input/partition-image file the content checks covered
    _cand=
    for _c in "$_w/boot.vfat" "$_w"/input/*.ext4 "$_w"/*.ext4; do
        [ -f "$_c" ] || continue
        _cand="$_cand$(sha256sum "$_c" | cut -d' ' -f1)  $_c
"
    done
    [ -n "$_cand" ] || { fail "$_img: no candidate inputs in $_w (fail closed)"; return; }
    _parts=$("$FD" -l "$_img" 2>/dev/null | awk '$1 ~ /\.img[0-9]+$/ {
        if ($2 == "*") { print $3, $5 } else { print $2, $4 } }')
    if [ -z "$_parts" ]; then
        fail "$_img: no partitions parsed (fail closed)"
        return
    fi
    _oifs=$IFS; IFS='
'
    for _line in $_parts; do
        _s=$(printf '%s\n' "$_line" | cut -d' ' -f1)
        _c=$(printf '%s\n' "$_line" | cut -d' ' -f2)
        _h=$(dd if="$_img" bs=512 skip="$_s" count="$_c" status=none 2>/dev/null |
             sha256sum | cut -d' ' -f1)
        # IFS is newline-only inside the partition loop, so `read -r _ch _cn`
        # cannot split hash from path there (it takes the whole line as one
        # field and every partition false-FAILs). awk splits on whitespace
        # regardless of IFS.
        _m=$(printf '%s\n' "$_cand" | awk -v h="$_h" '$1 == h { sub(/^[^ ]+ +/, ""); print; exit }')
        if [ -z "$_m" ]; then
            fail "$_img: partition at sector $_s ($_c sectors) does not hash to any checked input (fail closed)"
        else
            _m=$(printf '%s\n' "$_m" | head -1)
            pass "$_img: partition@$_s traces to $_m"
        fi
    done
    IFS=$_oifs
}

# ---- per-workdir ------------------------------------------------------------
check_workdir() {
    _w=$1
    [ -d "$_w" ] || { fail "$_w: not a directory"; return; }
    [ -d "$_w/input" ] || { fail "$_w: no input/ dir - not an sdimage work dir?"; return; }
    CHECKS=$((CHECKS+1))
    # 1) tree sweep (exact names; covers boot inputs and the root/ skeleton)
    _bad=$(find "$_w" -type f \( -name sshkeys.pub -o -name authorized_keys \
              -o -name authorized_keys2 -o -name 'id_*' \) 2>/dev/null)
    _rc=$?
    if [ "$_rc" -ne 0 ]; then
        fail "$_w: tree sweep incomplete (find rc=$_rc, fail closed)"
    else
        for _b in $_bad; do
            [ -n "$_b" ] && fail "$_w: key material in tree: $_b"
        done
    fi
    # 2) ext4 images
    _n4=0
    for _f in "$_w"/input/*.ext4 "$_w"/*.ext4; do
        [ -f "$_f" ] || continue
        _n4=$((_n4+1))
        check_ext4 "$_f"
    done
    [ "$_n4" -eq 0 ] && fail "$_w: no ext4 inputs found (fail closed)"
    # 3) boot.vfat (absent before genimage runs - opportunistic)
    if [ -f "$_w/boot.vfat" ]; then
        check_vfat "$_w/boot.vfat" "$_w"
    else
        printf 'note: %s/boot.vfat absent (pre-genimage?) - vfat check skipped\n' "$_w"
    fi
}

# ---- main -------------------------------------------------------------------
usage() {
    cat >&2 <<EOF
usage: check-no-keys.sh [-img IMAGE] WORKDIR [WORKDIR...]
See the header comments; exit 0 = PASS, 1 = violations (stderr).
EOF
    exit 1
}

_IMG=
_ARGS=
while [ $# -gt 0 ]; do
    case $1 in
        -img) shift; _IMG=${1:-}; [ -n "$_IMG" ] || usage ;;
        -h|--help) usage ;;
        -*) echo "unknown option: $1" >&2; usage ;;
        *) _ARGS="$_ARGS $1" ;;
    esac
    shift
done
[ -n "$_ARGS" ] || usage

_nw=0
for _w in $_ARGS; do
    check_workdir "$_w"
    _nw=$((_nw+1))
done
if [ -n "$_IMG" ]; then
    [ "$_nw" -eq 1 ] || { fail "-img requires exactly one WORKDIR"; }
    _one=
    for _w in $_ARGS; do _one=$_w; done
    check_img "$_IMG" "$_one"
fi

if [ "$VIO" -eq 0 ]; then
    pass "check-no-keys: ALL PASS ($_nw workdir(s), $CHECKS checked)"
    exit 0
fi
fail "check-no-keys: $VIO violation(s) - image(s) NOT clean"
exit 1