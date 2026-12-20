#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# d67-k12-guest.sh -- the K12 procedure itself, run INSIDE a booted v02cy-line
# guest (or later on the card). Runs as ROOT; D67 (A-144) rehearsal instrument.
# BusyBox-ash safe (the card's shell has no bash/timeout/stat).
#
# The exact K12 steps, ONE arm (A-49 P3: "v02cy vs baseline -- import, launch,
# RSS, smoke; keep only at 10%+"):
#   LAYOUT  what the arm actually ships: .so/.py/.pyc counts under sugar3
#           (proves the compiled-vs-bytecode contrast before any timing)
#   S0      idle anchor: /proc/meminfo + zram mm_stat + sugar procs, untouched
#   IMP     fresh-process import bench: `python3 -c 'import sugar3.activity.activity'`
#           x3 (median in analysis), session env, as the session user;
#           `sugar3.activity.activity` is one of the 58 cythonized leaves
#           (D5 census) -- the module every activity launch imports;
#           one -X importtime run kept as evidence
#   LAUNCH  the nine reference activities (Calculate Chat Maze Memorize Paint
#           Read Terminal TurtleBlocks Write), DIRECT launch -- k8-mem's proven
#           shape + D58 run-3/4 fixes (session env sourced; comm=python3 in the
#           client-pid search). Timed exec -> first window (needle: bundle id).
#           Per A-144 cond a first-attempt failure is RECORDED as a result and
#           retried once. Window up -> PSS/USS/RSS of the client
#           (/proc/<pid>/smaps_rollup) + system meminfo; then stop (TERM, KILL
#           fallback), verify gone, settle. View-click is NOT used: it is
#           unsafe on this rootfs lineage (D58 F2).
#   S1      smoke: Traceback count in the session user's shell.log*, identity,
#           session alive.
#
# CSV: $K12_OUT/k12-<label>-<stamp>.csv, appended line by line (a killed run
# keeps its partial evidence). Sidecar: meta.txt + per-launch/import logs +
# run.log. LABEL EVERY RUN (A-88): K12_LABEL is required ("card" on the card,
# "VM-<arm>" in the rehearsal); it is always the first CSV column.
#
# Env: K12_LABEL (required), K12_TOOLS (/root/d67-tools), K12_OUT
#   (/root/d67-k12), K12_SESSUSER (olpc), K12_LAUNCH_TIMEOUT (240),
#   K12_SETTLE (5), K12_ACTS (the nine, space-separated, in order).
set -u

LABEL=${K12_LABEL:?K12_LABEL required (A-88)}
TOOLS=${K12_TOOLS:-/root/d67-tools}
OUT=${K12_OUT:-/root/d67-k12}
SESSUSER=${K12_SESSUSER:-olpc}
LAUNCH_TIMEOUT=${K12_LAUNCH_TIMEOUT:-240}
SETTLE=${K12_SETTLE:-5}
ACTS=${K12_ACTS:-"Calculate Chat Maze Memorize Paint Read Terminal TurtleBlocks Write"}
SESSION_ENV=/tmp/.d67-session.env

mkdir -p "$OUT" 2>/dev/null
chmod 755 "$OUT" 2>/dev/null
STAMP=$(date -u +%Y%m%dT%H%M%SZ)
CSV="$OUT/k12-$LABEL-$STAMP.csv"

log() { echo "[d67 $(date -u +%FT%TZ)] $*" >> "$OUT/run.log"; echo "[d67] $*"; }
die() { log "FAIL: $*"; echo "K12 $LABEL done: FAIL=1"; exit 1; }
up() { awk '{print $1}' /proc/uptime; }
as_user() { su -s /bin/sh "$SESSUSER" -c "set -a; . '$SESSION_ENV'; set +a; $1"; }
win_count() { as_user "python3 $TOOLS/win_count.py $1" 2>/dev/null | awk '/^COUNT/{print $2}'; }
memline() {  # -> "MemFree MemAvailable SwapFree SwapCached" (kB)
    awk '/^MemFree:/{f=$2} /^MemAvailable:/{a=$2} /^SwapFree:/{sf=$2} /^SwapCached:/{sc=$2}
         END{printf "%s %s %s %s", f, a, sf, sc}' /proc/meminfo
}
csvline() {
    _o=""
    for _a in "$@"; do
        [ -z "$_o" ] && _o=$_a || _o="$_o,$_a"
    done
    printf '%s\n' "$_o" >> "$CSV"
}

# --- header + meta -----------------------------------------------------------
{
    echo "label,phase,name,attempt,seconds,pss_kb,uss_kb,rss_kb,mem_free_kb,mem_avail_kb,swap_free_kb,swap_cached_kb,note,ts_utc"
} > "$CSV"
{
    echo "label=$LABEL"
    echo "date_utc=$(date -u +%FT%TZ)"
    echo "uname=$(uname -a)"
    echo "boot_id=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null)"
    echo "knobs: K12_TOOLS=$TOOLS K12_LAUNCH_TIMEOUT=$LAUNCH_TIMEOUT K12_SETTLE=$SETTLE"
    echo "acts=$ACTS"
} > "$OUT/meta.txt"

# --- session env (once) ------------------------------------------------------
[ -f "$TOOLS/session_env.py" ] || die "no $TOOLS/session_env.py"
[ -f "$TOOLS/win_count.py" ] || die "no $TOOLS/win_count.py"
ps w 2>/dev/null | grep -q '[j]arabe' || die "no jarabe process -- session not up"
# RAW su, NOT as_user(): as_user() sources $SESSION_ENV, which does not exist
# yet -- this is the step that CREATES it (rehearsal run 1's FAIL; D65 ran it
# raw too).
su -s /bin/sh "$SESSUSER" -c "python3 $TOOLS/session_env.py $SESSION_ENV" >> "$OUT/run.log" 2>&1 \
    || die "session_env.py failed (see run.log)"
chmod 644 "$SESSION_ENV" 2>/dev/null
log "session env ready; jarabe up"

# --- LAYOUT ------------------------------------------------------------------
SP=$(ls -d /usr/lib/python3.1*/site-packages 2>/dev/null | head -1)
[ -n "$SP" ] || die "no site-packages under /usr/lib"
_nso=$(find "$SP/sugar3" -name '*.so' 2>/dev/null | wc -l | tr -d ' ')
_npy=$(find "$SP/sugar3" -name '*.py' 2>/dev/null | wc -l | tr -d ' ')
_npyc=$(find "$SP/sugar3" -name '*.pyc' 2>/dev/null | wc -l | tr -d ' ')
log "LAYOUT: sugar3 under $SP -> .so=$_nso .py=$_npy .pyc=$_npyc"
echo "sugar3_layout: so=$_nso py=$_npy pyc=$_npyc (under $SP)" >> "$OUT/meta.txt"
_mi=$(memline)
csvline "$LABEL" LAYOUT sugar3 0 "" "" "" "" "" "" "" "" "so=$_nso py=$_npy pyc=$_npyc" "$(date -u +%FT%TZ)"

# --- S0 idle anchor ----------------------------------------------------------
_zram=$(cat /sys/block/zram0/mm_stat 2>/dev/null | awk '{print $1" "$2" "$3}')
_nproc=$(ps w 2>/dev/null | grep -c '[s]ugar')
_mi=$(memline)
_mf=$(printf '%s' "$_mi" | awk '{print $1}')
_ma=$(printf '%s' "$_mi" | awk '{print $2}')
_msf=$(printf '%s' "$_mi" | awk '{print $3}')
_msc=$(printf '%s' "$_mi" | awk '{print $4}')
{
    echo "--- S0 $(date -u +%FT%TZ)"
    cat /proc/meminfo
    echo "zram0 mm_stat (orig compr used): ${_zram:-none}"
    ps w
} > "$OUT/S0.txt" 2>&1
log "S0 anchor taken (sugar procs=$_nproc; zram: ${_zram:-none})"
csvline "$LABEL" S0 idle 0 "" "" "" "" "$_mf" "$_ma" "$_msf" "$_msc" "sugar_procs=$_nproc zram=${_zram:-none}" "$(date -u +%FT%TZ)"

# --- IMP import bench --------------------------------------------------------
log "IMP: fresh-process 'import sugar3.activity.activity' x3 (session env)"
_i=1
while [ $_i -le 3 ]; do
    _t0=$(up)
    as_user "python3 -c 'import sugar3.activity.activity'" > "$OUT/import-$_i.log" 2>&1
    _rc=$?
    _t1=$(up)
    _s=$(awk -v a="$_t0" -v b="$_t1" 'BEGIN{printf "%.2f", b-a}')
    csvline "$LABEL" IMP "import$_i" 1 "$_s" "" "" "" "" "" "" "" "rc=$_rc" "$(date -u +%FT%TZ)"
    log "IMP import$_i: ${_s}s rc=$_rc"
    _i=$((_i+1))
done
as_user "python3 -X importtime -c 'import sugar3.activity.activity'" > "$OUT/importtime-sugar3.log" 2>&1
log "IMP: -X importtime evidence kept (importtime-sugar3.log)"

# --- LAUNCH: the nine, direct, one at a time ---------------------------------
_first=1
for _act in $ACTS; do
    _bundle="/usr/share/sugar/activities/${_act}.activity"
    if [ ! -d "$_bundle" ]; then
        log "$_act: NO BUNDLE at $_bundle"
        csvline "$LABEL" LAUNCH "$_act" 0 TIMEOUT "" "" "" "" "" "" "" "no bundle" "$(date -u +%FT%TZ)"
        continue
    fi
    _info="$_bundle/activity/activity.info"
    _bid=$(sed -n 's/^bundle_id[[:space:]]*=[[:space:]]*//p' "$_info" | head -1)
    _exec=$(sed -n 's/^exec[[:space:]]*=[[:space:]]*//p' "$_info" | head -1)
    _args=$(printf '%s' "$_exec" | sed 's/^sugar-activity3[[:space:]]*//')
    # -a: sugar3 builds the D-Bus object path from the activity id; dbus-python
    # rejects dots in path elements (D28 dry-run finding 5). Real factory ids
    # are dot-free; else generate one like wp13-zygote's make_activity_id().
    _aid=$(sed -n 's/^activity_id[[:space:]]*=[[:space:]]*//p' "$_info" | head -1)
    case "$_aid" in
        ''|*[!0-9A-Za-z]*) _aid=$(printf '%s%s' "$(date +%s)" "$$" | sha1sum | cut -d' ' -f1) ;;
    esac
    _home=$(as_user 'echo $HOME')
    if [ -z "$_home" ]; then
        log "$_act: session user HOME unresolvable -- recording, moving on"
        csvline "$LABEL" LAUNCH "$_act" 0 TIMEOUT "" "" "" "" "" "" "" "no session env" "$(date -u +%FT%TZ)"
        continue
    fi
    _aroot="$_home/.sugar/default/$_bid"
    as_user "mkdir -p '$_aroot/instance' '$_aroot/data' '$_aroot/tmp'" >/dev/null 2>&1

    _att=1
    _hit=0
    while [ $_att -le 2 ]; do
        _note=""
        [ "$_first" = 1 ] && [ $_att = 1 ] && _note="first-after-boot"
        _dllog="$OUT/launch-${_act}-att${_att}.log"
        _t0=$(up)
        as_user "cd '$_bundle' && export SUGAR_BUNDLE_PATH='$_bundle' SUGAR_BUNDLE_ID='$_bid' SUGAR_ACTIVITY_ROOT='$_aroot' && export PATH='$_bundle/bin:\$PATH' && exec /usr/bin/python3 /usr/bin/sugar-activity3 $_args -b '$_bid' -a '$_aid'" >> "$_dllog" 2>&1 &
        # client pid: comm=python3 AND cmdline carries "-b <bid>" -- the su/sh
        # wrappers carry the same string; a naive cmdline search matches them
        # (D58 run-3 lesson).
        _cpid=""
        _w=0
        while [ $_w -lt 10 ]; do
            for _p in /proc/[0-9]*; do
                _pid=${_p#/proc/}
                [ "$(cat "/proc/$_pid/comm" 2>/dev/null)" = "python3" ] || continue
                tr '\0' ' ' < "/proc/$_pid/cmdline" 2>/dev/null | grep -q -- " -b $_bid" || continue
                _cpid=$_pid
                break
            done
            [ -n "$_cpid" ] && break
            sleep 1
            _w=$((_w+1))
        done
        # exec -> first window (needle: the bundle id on the activity window)
        _n=""
        _end=$(( $(date +%s) + LAUNCH_TIMEOUT ))
        while [ "$(date +%s)" -lt "$_end" ]; do
            _n=$(win_count "$_bid")
            [ "${_n:-0}" -ge 1 ] 2>/dev/null && break
            sleep 2
        done
        _t1=$(up)
        _s=$(awk -v a="$_t0" -v b="$_t1" 'BEGIN{printf "%.2f", b-a}')
        if [ "${_n:-0}" -ge 1 ] 2>/dev/null; then
            _mi=$(memline)
            _mf=$(printf '%s' "$_mi" | awk '{print $1}')
            _ma=$(printf '%s' "$_mi" | awk '{print $2}')
            _msf=$(printf '%s' "$_mi" | awk '{print $3}')
            _msc=$(printf '%s' "$_mi" | awk '{print $4}')
            _pss=""; _uss=""; _rss=""
            if [ -n "$_cpid" ] && [ -r "/proc/$_cpid/smaps_rollup" ]; then
                _pss=$(awk '$1=="Pss:"{print $2}' "/proc/$_cpid/smaps_rollup")
                _rss=$(awk '$1=="Rss:"{print $2}' "/proc/$_cpid/smaps_rollup")
                _uss=$(awk '$1=="Private_Clean:"{c=$2} $1=="Private_Dirty:"{d=$2} END{printf "%d", c+d}' "/proc/$_cpid/smaps_rollup")
            fi
            csvline "$LABEL" LAUNCH "$_act" "$_att" "$_s" "${_pss:-}" "${_uss:-}" "${_rss:-}" "$_mf" "$_ma" "$_msf" "$_msc" "$_note" "$(date -u +%FT%TZ)"
            log "$_act: attempt $_att HIT in ${_s}s (client ${_cpid:-unfound}; pss ${_pss:-?} rss ${_rss:-?})"
            _hit=1
            _first=0
            # stop + verify gone + settle (the hand test's "then Stop")
            if [ -n "$_cpid" ]; then
                kill $_cpid 2>/dev/null
                _w=0
                while [ $_w -lt 10 ] && [ -d "/proc/$_cpid" ]; do sleep 1; _w=$((_w+1)); done
                [ -d "/proc/$_cpid" ] && { kill -9 $_cpid 2>/dev/null; sleep 2; }
            fi
            sleep "$SETTLE"
            break
        else
            # A-144 cond: a first-attempt failure is a RESULT, recorded, then one retry.
            log "$_act: attempt $_att TIMEOUT after ${_s}s (client ${_cpid:-unfound})"
            csvline "$LABEL" LAUNCH "$_act" "$_att" TIMEOUT "" "" "" "" "" "" "" "window never appeared" "$(date -u +%FT%TZ)"
            if [ -n "$_cpid" ]; then
                kill $_cpid 2>/dev/null
                sleep 3
                kill -9 $_cpid 2>/dev/null
            fi
            _att=$((_att+1))
        fi
    done
    [ $_hit = 1 ] || log "$_act: BOTH attempts failed -- recorded, moving on"
done

# --- S1 smoke ----------------------------------------------------------------
_tb=$(grep -c Traceback /home/$SESSUSER/.sugar/shell.log* 2>/dev/null | awk -F: '{s+=$NF} END{print s+0}')
_uname=$(uname -m)
case "$_uname" in i?86) _uname=i586 ;; esac
_ses=$(ps w 2>/dev/null | grep -c '[j]arabe')
_sugar=$(ps w 2>/dev/null | grep -c '[s]ugar')
_mi=$(memline)
{
    echo "--- S1 $(date -u +%FT%TZ)"
    cat /proc/meminfo
    ps w
} > "$OUT/S1.txt" 2>&1
log "S1 smoke: tracebacks=$_tb identity=$_uname jarabe=$_ses sugar_procs=$_sugar"
csvline "$LABEL" S1 smoke 0 "" "" "" "" "" "" "" "" "tracebacks=$_tb identity=$_uname jarabe=$_ses sugar_procs=$_sugar" "$(date -u +%FT%TZ)"

log "done: CSV=$CSV"
echo "K12 $LABEL done: FAIL=0"
exit 0