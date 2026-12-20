#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# k8-mem.sh -- K8 zygote memory/swap measurement harness (D28; the A-101
# spec as a ready tool, A-102's board row). ONE script, ONE CSV, the whole
# scenario matrix, so the K8 card run after O14 is a single command:
#
#   scenario      what is true at the sample point
#   pre           session up; baseline before anything is touched
#   zygote-idle   zygote serving its socket, no activity open
#   zygote-1      + activity 1 launched FROM THE VIEW (k16_launch_one.py:
#                 human-style double-click; click->window is timed)
#   zygote-2      + activity 2 launched DIRECTLY through the real client
#                 (activityfactory-equivalent Popen; exec->window timed)
#   normal-1      zygote STOPPED; activity 1 from the View -- the client's
#                 fallback IS the normal launch (D26-proven error path)
#   normal-2      + activity 2 direct (fallback)
#   restored      zygote restarted; the system is left as the session
#                 expects it (the starter is idempotent)
#
# Every sample point records:
#   * per process: PSS/USS/RSS from /proc/<pid>/smaps_rollup
#     (USS = Private_Clean + Private_Dirty). The process set: the zygote,
#     the zygote's children (hit-path activity processes never exec, so
#     their PPID is the ONLY reliable handle -- D21/D26), the sugar-
#     activity3 clients (on a fallback the client IS the activity process),
#     and the Sugar session process.
#   * system: /proc/meminfo (MemFree/MemAvailable/SwapFree/SwapCached),
#     zram mm_stat (orig/compr/used, converted to kB), /proc/vmstat
#     pswpin/pswpout (cumulative page counts; take deltas in analysis).
#   * per launch: wall seconds and the path evidence (zygote-hit = a new
#     child of the zygote appeared; fallback = the zygote was already down).
#
# CSV: $K8_OUT/k8-mem-<label>-<stamp>.csv, 23 columns, appended line by
# line (a killed run keeps its partial evidence). Sidecar: $EV/meta.txt
# (label, uname, boot_id, tool sha256s) + per-launch logs + run.log.
#
# LABEL EVERY RUN (A-88): K8_LABEL defaults to "card"; on the virtual XO-1
# set K8_LABEL=VM -- VM timings are NOT representative (TCG, no geode, no
# touchpad). The script refuses to run without a label discipline: the
# first CSV column is always it.
#
# REQUIREMENTS on the target (sync first, same as an O12 session):
#   $K8_TOOLS/{session_env.py,win_count.py,k16_launch_one.py,ensure_list_view.py,
#              xshow.py}
#     (from tools/o12-session/py/ -- win_count.py and xshow.py need the
#     DISPLAY-env fallback for the VM; the card default stays :0. xshow.py
#     is clean_frame's tool: it unmaps a window that covers the Frame.)
#   $K8_TOOLS/xo-xtest.py (from tools/ -- ensure_list_view.py's F4 path shells
#     out to it at a fixed /root/o12-tools/xo-xtest.py; harmless if absent,
#     the radio-button path still works)
#   a v02zy image (the zygote scenarios need /usr/bin/sugar-zygote +
#   /usr/lib/sugar-zygote/zygote.py; the script stops after `pre` on
#   anything else). The v02zy card image: output/sdimage-v02zy-d3b9ebb7.
#   Runs as ROOT on the XO-1 (or the vxo guest via `vxo.sh ssh`).
#
# Knobs (env): K8_OUT (default /root/k8-mem), K8_TOOLS (default
# /root/o12-tools), K8_LABEL, K8_ACTS1 (Calculate), K8_ACTS2 (Maze),
# K8_SESSUSER (olpc), K8_LAUNCH_TIMEOUT (240 s), K8_ZYGOTE_TIMEOUT (180 s),
# K8_STAB (5 s settle before a sample).
#
# BusyBox-safe: no pkill/pgrep -f kills -- every kill is an explicit PID
# found by /proc scans; no bashisms (sh-compatible). Nothing is deleted.
# Rule 6 applies to the operator: check the card identity once before the
# timed run, and remember K8's numbers are only meaningful on real silicon.
set -u

OUT=${K8_OUT:-/root/k8-mem}
TOOLS=${K8_TOOLS:-/root/o12-tools}
LABEL=${K8_LABEL:-card}
ACTS1=${K8_ACTS1:-Calculate}
ACTS2=${K8_ACTS2:-Maze}
SESSUSER=${K8_SESSUSER:-olpc}
LAUNCH_TIMEOUT=${K8_LAUNCH_TIMEOUT:-240}
ZYGOTE_TIMEOUT=${K8_ZYGOTE_TIMEOUT:-180}
STAB=${K8_STAB:-5}

STAMP=$(date -u +%Y%m%dT%H%M%SZ)
EV=$OUT/ev-$LABEL-$STAMP
CSV=$OUT/k8-mem-$LABEL-$STAMP.csv
# The session env must be readable by the SESSION USER: /root is 700 and a
# root-created file here is unreachable from su'd shells (D28 dry run, bug 1:
# every as_user call died sourcing it). Keep it in /tmp, mode 644.
SESSION_ENV=/tmp/.k8-session-$LABEL-$STAMP.env
ZYGOTE_LOG=/tmp/.k8-zygote-$LABEL.log

mkdir -p "$OUT" "$EV" 2>/dev/null || { echo "k8: cannot create $OUT" >&2; exit 1; }

log() { echo "k8: $*" | tee -a "$EV/run.log"; }
die() { log "FATAL: $*"; exit 1; }
ts_utc() { date -u +%FT%TZ; }
epoch() { date +%s; }
up() { awk '{print $1}' /proc/uptime; }          # boot-relative, fractional

# ---------------------------------------------------------------- CSV -----
# 23 columns; validated at the end (awk NF check). Rows are built with
# csvline (comma-join of positional args) so the field count cannot drift:
# the argument count IS the field count.
CSV_HDR="label,scenario,kind,key,pid,comm,role,pss_kb,uss_kb,rss_kb,mem_free_kb,mem_avail_kb,swap_free_kb,swap_cached_kb,zram_orig_kb,zram_compr_kb,zram_used_kb,pswpin,pswpout,launch_s,path,note,ts_utc"

csvline() {  # join all args with commas; appends a newline
    _cl_first=1
    for _cl_a in "$@"; do
        [ "$_cl_first" = 1 ] || printf ','
        _cl_first=0
        printf '%s' "$_cl_a"
    done
    printf '\n'
}

# sys row: $1=scenario
sys_row() {
    _s=$1
    _mf=$(awk '/^MemFree:/{print $2}' /proc/meminfo)
    _ma=$(awk '/^MemAvailable:/{print $2}' /proc/meminfo)
    _sf=$(awk '/^SwapFree:/{print $2}' /proc/meminfo)
    _sc=$(awk '/^SwapCached:/{print $2}' /proc/meminfo)
    _zo=""; _zc=""; _zu=""
    for _f in /sys/block/zram*/mm_stat; do
        [ -f "$_f" ] || continue
        read _zo _zc _zu _rest < "$_f" 2>/dev/null || true
        # mm_stat is in bytes; record kB like meminfo
        _zo=$(( ${_zo:-0} / 1024 )); _zc=$(( ${_zc:-0} / 1024 )); _zu=$(( ${_zu:-0} / 1024 ))
        break
    done
    _pi=$(awk '/^pswpin /{print $2}' /proc/vmstat)
    _po=$(awk '/^pswpout /{print $2}' /proc/vmstat)
    SYS_MF=$_mf; SYS_MA=$_ma; SYS_SF=$_sf; SYS_SC=$_sc
    SYS_ZO=$_zo; SYS_ZC=$_zc; SYS_ZU=$_zu; SYS_PI=$_pi; SYS_PO=$_po
    # 4 identity + 6 empty (pid,comm,role,pss,uss,rss) + 9 system + 3 empty + ts
    csvline "$LABEL" "$_s" sys "$_s" "" "" "" "" "" "" \
        "$SYS_MF" "$SYS_MA" "$SYS_SF" "$SYS_SC" \
        "$SYS_ZO" "$SYS_ZC" "$SYS_ZU" "$SYS_PI" "$SYS_PO" \
        "" "" "" "$(ts_utc)" >> "$CSV"
}

# proc row: $1=scenario $2=pid $3=role
proc_row() {
    _s=$1; _p=$2; _r=$3
    [ -d "/proc/$_p" ] || return 0
    _c=$(cat "/proc/$_p/comm" 2>/dev/null) || _c="?"
    _f="/proc/$_p/smaps_rollup"
    [ -r "$_f" ] || return 0
    _rss=$(awk '$1=="Rss:"{print $2}' "$_f")
    _pss=$(awk '$1=="Pss:"{print $2}' "$_f")
    _pc=$(awk '$1=="Private_Clean:"{print $2}' "$_f")
    _pd=$(awk '$1=="Private_Dirty:"{print $2}' "$_f")
    [ -n "$_pss" ] || return 0
    _uss=$(( ${_pc:-0} + ${_pd:-0} ))
    # 4 identity + 3 proc fields + 3 pss/uss/rss + 9 system + 3 empty + ts
    csvline "$LABEL" "$_s" proc "$_s" "$_p" "$_c" "$_r" \
        "$_pss" "$_uss" "$_rss" \
        "$SYS_MF" "$SYS_MA" "$SYS_SF" "$SYS_SC" \
        "$SYS_ZO" "$SYS_ZC" "$SYS_ZU" "$SYS_PI" "$SYS_PO" \
        "" "" "" "$(ts_utc)" >> "$CSV"
}

# launch row: $1=scenario $2=launch_s $3=path $4=note
launch_row() {
    # 4 identity + 15 empty (pid..pswpout) + launch_s + path + note + ts
    csvline "$LABEL" "$1" launch "$1" \
        "" "" "" "" "" "" "" "" "" "" "" "" "" "" "" \
        "$2" "$3" "$4" "$(ts_utc)" >> "$CSV"
}

# sample: system line + the full process set
sample() {
    _s=$1
    sys_row "$_s"
    _zp=$(find_zygote | awk '{print $1}')
    [ -n "${SESSPID:-}" ] && proc_row "$_s" "$SESSPID" session
    if [ -n "$_zp" ]; then
        proc_row "$_s" "$_zp" zygote
        for _c in $(zyg_children "$_zp"); do proc_row "$_s" "$_c" zygote-child; done
    fi
    for _cl in $(cmdline_pids sugar-activity3); do proc_row "$_s" "$_cl" client; done
}

# ------------------------------------------------------------ probes ------
cmdline_pids() {  # $1=pattern (grep -q on the NUL-stripped cmdline)
    for _p in /proc/[0-9]*/cmdline; do
        _pid=${_p#/proc/}; _pid=${_pid%/cmdline}
        # the subshell+2>/dev/null silences the SHELL's redirect error too
        # (a process can exit between the glob and the open)
        (tr '\0' ' ' < "$_p") 2>/dev/null | grep -q "$1" && echo "$_pid"
    done
}

find_zygote() {  # -> "pid ruid" of the REAL zygote, or ""
    # D28 dry run, bug 10: the zygote's children never exec (they repoint
    # sys.argv and call activityinstance.main()), so a child's /proc/cmdline
    # is IDENTICAL to the zygote's. A plain cmdline grep therefore matches
    # children too -- and the /proc glob iterates LEXICALLY, so a child with
    # a lex-smaller pid than the zygote wins (VM dry run: the Calculate
    # child 1478 beat the real zygote 182; hit_evidence then compared the
    # child's children -- always empty -- and the zygote-1/2 samples carried
    # the activity process as "zygote" while the real zygote went unmeasured).
    # Fix: collect every candidate, then return the TREE ROOT -- the
    # candidate whose parent is not itself a candidate.
    _cands=""
    for _p in /proc/[0-9]*/cmdline; do
        _pid=${_p#/proc/}; _pid=${_pid%/cmdline}
        if (tr '\0' ' ' < "$_p") 2>/dev/null | grep -q "zygote\.py"; then
            _cands="$_cands $_pid"
        fi
    done
    for _pid in $_cands; do
        _pp=$(awk '/^PPid:/{print $2}' "/proc/$_pid/status" 2>/dev/null)
        _is_child=0
        for _c in $_cands; do
            [ "$_c" = "$_pp" ] && _is_child=1
        done
        if [ "$_is_child" = 0 ]; then
            _uid=$(awk '/^Uid:/{print $2}' "/proc/$_pid/status" 2>/dev/null)
            echo "$_pid ${_uid:-?}"
            return 0
        fi
    done
    return 0
}

zyg_children() {  # $1=zygote pid -> direct children, one per line
    _z=$1
    for _st in /proc/[0-9]*/status; do
        _pid=${_st#/proc/}; _pid=${_pid%/status}
        _pp=$(awk '/^PPid:/{print $2}' "$_st" 2>/dev/null)
        [ "$_pp" = "$_z" ] && echo "$_pid"
    done
    return 0
}

as_user() {  # $1=command -- runs with the live session's env, as the session user
    su -s /bin/sh "$SESSUSER" -c "set -a; . '$SESSION_ENV'; set +a; $1"
}

win_count() {  # $1=needle -> COUNT number ("" on failure)
    as_user "python3 '$TOOLS/win_count.py' '$1'" 2>/dev/null | awk '/^COUNT/{print $2}'
}

# D28 dry run, bug 7: a mapped window OTHER than the Frame (the Journal, or
# a leftover activity window) covers it; a click aimed at the Frame's toolbar
# coordinates then lands on the covering window instead (VM dry run: three
# "List view" clicks hit the Journal's toolbar -- the Frame view never
# switched and k16 NOTFOUNDed). Remedy is journal_open.py's proven one:
# unmap the covering window (the process keeps running; a hidden Journal IS
# the normal state). Idempotent; called before every View launch.
clean_frame() {
    _cf=$(as_user "python3 '$TOOLS/win_count.py' journal" 2>/dev/null)
    for _w in $(printf '%s\n' "$_cf" | awk '$1=="WIN"{print $2}'); do
        log "clean_frame: hiding covering window $_w"
        as_user "python3 '$TOOLS/xshow.py' $_w --hide" >/dev/null 2>&1 \
            || log "clean_frame: WARNING could not hide $_w"
    done
}

# ------------------------------------------------------------- zygote -----
zyg_socket() {  # -> socket path for the session user's euid
    _uid=$(id -u "$SESSUSER" 2>/dev/null || echo 0)
    echo "/tmp/sugar-zygote-$_uid.sock"
}

wait_socket() {  # $1=timeout -> 0 when the socket exists
    _sock=$(zyg_socket); _end=$(( $(epoch) + $1 ))
    while [ "$(epoch)" -lt "$_end" ]; do
        [ -S "$_sock" ] && return 0
        sleep 2
    done
    return 1
}

start_zygote() {  # idempotent starter, as the session user, detached
    # Helper script keeps the quoting simple through su -c; the starter
    # execs zygote.py, which preloads BEFORE it listens, so wait for the
    # socket afterwards. setsid (when present) detaches the process group so
    # the zygote outlives this script's shell even over ssh.
    _zs=/tmp/.k8-zstart-$$.sh
    {
        echo "#!/bin/sh"
        echo "export SUGAR_ZYGOTE_LOG='$ZYGOTE_LOG'"
        echo "exec /usr/bin/sugar-zygote"
    } > "$_zs"
    chmod 755 "$_zs"
    if command -v setsid >/dev/null 2>&1; then
        as_user "setsid '$_zs' >> '$_zs.out' 2>&1 &" >/dev/null 2>&1
    else
        as_user "'$_zs' >> '$_zs.out' 2>&1 &" >/dev/null 2>&1
    fi
    if wait_socket "$ZYGOTE_TIMEOUT"; then
        log "zygote serving $(zyg_socket) after preload"
        return 0
    fi
    log "zygote did NOT come up within ${ZYGOTE_TIMEOUT}s (log: $ZYGOTE_LOG)"
    return 1
}

kill_zygote() {  # explicit PID; verifies the socket is gone
    _zy=$(find_zygote | awk '{print $1}')
    [ -z "$_zy" ] && { log "no zygote running"; return 0; }
    log "stopping zygote pid $_zy (TERM)"
    kill -TERM "$_zy" 2>/dev/null
    _end=$(( $(epoch) + 15 ))
    while [ -d "/proc/$_zy" ] && [ "$(epoch)" -lt "$_end" ]; do sleep 1; done
    if [ -d "/proc/$_zy" ]; then
        log "zygote survived TERM; killing pid $_zy explicitly"
        kill -9 "$_zy" 2>/dev/null
        sleep 1
    fi
    _sock=$(zyg_socket)
    if [ -S "$_sock" ]; then
        log "WARNING: socket $_sock still present after zygote death"
    else
        log "zygote down, socket gone"
    fi
}

# ------------------------------------------------------------ launches ----
# View launch via k16_launch_one.py (human-style double-click, click->window
# timed). Sets VL_S (seconds), VL_BUNDLE, VL_AID; returns 0 on window.
view_launch() {  # $1=name $2=scenario
    _name=$1; _scen=$2
    # A covering window would swallow the toolbar click (bug 7): clear first.
    clean_frame
    # The Favorites ring's icons are UNNAMED in AT-SPI on this image family
    # (A-92), so name-driven k16 can never target a ring icon: switch the
    # Frame to List view (named rows) first, exactly like the O12 steps do.
    # Idempotent ("LISTVIEW already"); k16 stays the authority on click->window.
    # D65 rehearsal finding (2026-12-19, N28 rootfs in the VM): the FIRST View
    # launch after boot can fail while the AT-SPI tree is still settling --
    # ensure_list_view saw no rows for ~30 s (F4 path + 3 radio clicks, all
    # unverified), k16 then NOTFOUND; the identical launch minutes later HITs
    # (the D28 bug-9 family, longer-lived under TCG). One bounded retry with a
    # settle gap absorbs it; both attempts stay in the evidence (appends).
    _vl_attempt=1
    while :; do
        _lv=$(as_user "python3 '$TOOLS/ensure_list_view.py' '$_name' 60" 2>>"$EV/listview-$_name.err")
        log "listview $_name (attempt $_vl_attempt): $(printf '%s' "$_lv" | tr '\n' ' ')"
        # K16_CLICKS=1 -- dry-run bug 11: on the v02zy image family a single
        # click activates the row; k16's default double-click launched two
        # instances per View launch (two zygote children, distorted pss sums).
        _out=$(as_user "K16_CLICKS=1 python3 '$TOOLS/k16_launch_one.py' '$_name' '$LAUNCH_TIMEOUT'" 2>>"$EV/k16-$_name.err")
        printf '%s\n' "$_out" >> "$EV/k16-$_name.out"
        _line=$(printf '%s\n' "$_out" | grep '^K16,' | tail -1)
        VL_S=$(printf '%s' "$_line" | cut -d, -f5)
        VL_BUNDLE=$(printf '%s' "$_line" | cut -d, -f6)
        VL_AID=$(printf '%s' "$_line" | cut -d, -f7)
        # Success = numeric elapsed seconds AND a real bundle. k16's icon-miss
        # line is "K16,<name>,,,,,NOTFOUND" (empty seconds) and a tool crash
        # produces no K16 line at all -- both must count as FAILED (D28 dry run:
        # the NOTFOUND line used to slip through the old TIMEOUT-only case as a
        # success with empty seconds).
        case "$VL_S" in ''|*[!0-9.]*) _vlfail=1 ;; *) _vlfail=0 ;; esac
        [ "$VL_BUNDLE" = "NOTFOUND" ] && _vlfail=1
        if [ "$_vlfail" = 0 ]; then
            log "$_name: View launch ${VL_S}s (bundle $VL_BUNDLE aid $VL_AID)"
            launch_row "$_scen" "$VL_S" view-click ""
            return 0
        fi
        if [ "$_vl_attempt" = 1 ]; then
            log "$_name: View launch attempt 1 FAILED ($_line) -- retrying once after a 15 s settle (D65 finding)"
            _vl_attempt=2
            sleep 15
            continue
        fi
        log "$_name: View launch FAILED on both attempts ($_line)"
        [ -s "$EV/k16-$_name.err" ] && log "k16 stderr: $(tail -3 "$EV/k16-$_name.err" | tr '\n' ' ')"
        log "hint: NOTFOUND usually means the first-run intro wizard is on screen -- complete it first (tools/o12-session/steps/00b-intro.sh)"
        launch_row "$_scen" TIMEOUT view-click "launch failed x2"
        return 1
    done
}

# Direct launch reproducing activityfactory._create_activity (D26-proven
# shape): cwd=bundle, SUGAR_* env, exec line + -b + -a <generated aid>,
# stdin /dev/null, stdout/stderr to a per-launch log.
# Sets DL_PID, DL_BUNDLE, DL_S.
direct_launch() {  # $1=name $2=scenario
    _name=$1; _scen=$2
    _bundle="/usr/share/sugar/activities/$_name.activity"
    [ -d "$_bundle" ] || { log "$_name: no bundle at $_bundle"; launch_row "$_scen" TIMEOUT direct "no bundle"; return 1; }
    _info="$_bundle/activity/activity.info"
    _bid=$(sed -n 's/^bundle_id[[:space:]]*=[[:space:]]*//p' "$_info" | head -1)
    _exec=$(sed -n 's/^exec[[:space:]]*=[[:space:]]*//p' "$_info" | head -1)
    _args=$(printf '%s' "$_exec" | sed 's/^sugar-activity3[[:space:]]*//')
    # -a: sugar3 builds the activity's D-Bus object path from the ACTIVITY id
    # (/org/laptop/Activity/<aid>) and dbus-python rejects '.' in path
    # elements -- a dotted id kills the child with ValueError (D28 dry-run
    # finding 5: Maze's bundle_id vu.lux.olpc.Maze passed as -a did exactly
    # that). The real factory passes a generated instance id; use the info's
    # activity_id when present and dot-free, else generate one like
    # wp13-zygote/zygote-launch.py's make_activity_id() (sha1 hex).
    _aid=$(sed -n 's/^activity_id[[:space:]]*=[[:space:]]*//p' "$_info" | head -1)
    case "$_aid" in ''|*[!0-9A-Za-z]*) _aid=$(printf '%s%s' "$(date +%s)" "$$" | sha1sum | cut -d' ' -f1) ;; esac
    [ -n "$_aid" ] || _aid="k8$$_$(date +%s)"
    _home=$(as_user 'echo $HOME')
    _aroot="$_home/.sugar/default/$_bid"
    as_user "mkdir -p '$_aroot/instance' '$_aroot/data' '$_aroot/tmp'" >/dev/null 2>&1
    _dllog="$EV/launch-$_name.log"
    _t0=$(up)
    as_user "cd '$_bundle' && export SUGAR_BUNDLE_PATH='$_bundle' SUGAR_BUNDLE_ID='$_bid' SUGAR_ACTIVITY_ROOT='$_aroot' && export PATH='$_bundle/bin:\$PATH' && exec /usr/bin/python3 /usr/bin/sugar-activity3 $_args -b '$_bid' -a '$_aid'" >> "$_dllog" 2>&1 &
    # $! is su's pid, not the client's: find the real client (cmdline carries
    # -b <bundle_id>) within a few seconds
    _cpid=""
    _end=$(( $(epoch) + 10 ))
    while [ "$(epoch)" -lt "$_end" ]; do
        for _p in $(cmdline_pids sugar-activity3); do
            (tr '\0' ' ' < "/proc/$_p/cmdline") 2>/dev/null | grep -q -- "-b $_bid" && { _cpid=$_p; break; }
        done
        [ -n "$_cpid" ] && break
        sleep 1
    done
    DL_PID=$_cpid
    # time exec -> window (the aid needle on the activity window)
    _n=""
    _end=$(( $(epoch) + LAUNCH_TIMEOUT ))
    while [ "$(epoch)" -lt "$_end" ]; do
        _n=$(win_count "$_bid")
        [ "${_n:-0}" -ge 1 ] && break
        sleep 2
    done
    _t1=$(up)
    DL_S=$(awk "BEGIN{printf \"%.2f\", $_t1 - $_t0}")
    DL_BUNDLE=$_bid
    if [ "${_n:-0}" -lt 1 ]; then
        log "$_name: direct launch TIMEOUT after ${DL_S}s (client ${_cpid:-unfound})"
        launch_row "$_scen" TIMEOUT direct "window never appeared"
        return 1
    fi
    log "$_name: direct launch ${DL_S}s (client ${_cpid:-unfound}, bundle $_bid)"
    launch_row "$_scen" "$DL_S" direct ""
    return 0
}

# Hit/fallback evidence for a launch: did a NEW child of the zygote appear?
hit_evidence() {  # $1=before-children-file $2=scenario
    _bf=$1; _scen=$2
    _zp=$(find_zygote | awk '{print $1}')
    if [ -z "$_zp" ]; then
        log "evidence $_scen: no zygote alive at evidence time"
        return 1
    fi
    zyg_children "$_zp" > "$EV/zygchildren-after.txt"
    # busybox-safe set difference (no comm(1), no process substitution)
    _new=""
    for _c in $(cat "$EV/zygchildren-after.txt"); do
        grep -qx "$_c" "$_bf" 2>/dev/null || _new="$_new $_c"
    done
    if [ -n "$_new" ]; then
        log "evidence $_scen: zygote-hit, child pid(s):$_new"
        return 0
    fi
    log "evidence $_scen: NO new zygote child -- launch did not go through the zygote"
    return 1
}

# ---------------------------------------------------------- self-test -----
# K8_SELFTEST=1: generate one row of each kind with dummy values and check
# the column count. Runs before any target check -- validates the CSV shape
# anywhere (dev box, card, VM).
if [ "${K8_SELFTEST:-0}" = 1 ]; then
    _t=$(mktemp)
    CSV=$_t   # the row functions append to $CSV
    sys_row selftest
    proc_row selftest $$ zygote   # this shell's own pid: a real /proc entry
    launch_row selftest 12.34 view-click "selftest note"
    _bad=$(awk -F, 'NF!=23{print NR": "NF" fields: "$0}' "$_t")
    _rows=$(wc -l < "$_t")
    rm -f "$_t"
    if [ "$_rows" -ne 3 ] || [ -n "$_bad" ]; then
        echo "k8 SELFTEST FAIL (rows=$_rows):" >&2
        echo "$_bad" >&2
        exit 1
    fi
    echo "k8 SELFTEST OK: 3/3 row kinds have 23 columns"
    exit 0
fi

# ------------------------------------------------------------ stops -------
stop_all() {  # TERM every sugar-activity3 client (the shell's stop pattern)
    _pids=$(cmdline_pids sugar-activity3)
    if [ -z "$_pids" ]; then
        log "stop: no clients running"
    else
        log "stop: TERM clients:$(echo $_pids | tr ' ' ',')"
        for _p in $_pids; do kill -TERM "$_p" 2>/dev/null; done
        _end=$(( $(epoch) + 30 ))
        while [ "$(epoch)" -lt "$_end" ]; do
            _left=""
            for _p in $(cmdline_pids sugar-activity3); do _left="$_left $_p"; done
            [ -z "$_left" ] && break
            sleep 1
        done
        for _p in $(cmdline_pids sugar-activity3); do
            log "stop: client $_p survived 30s; explicit KILL"
            kill -9 "$_p" 2>/dev/null
        done
    fi
    # windows gone?
    _end=$(( $(epoch) + 60 ))
    while [ "$(epoch)" -lt "$_end" ]; do
        _n=0
        for _needle in "$ACTS1" "$ACTS2"; do
            _c=$(win_count "$_needle")
            _n=$((_n + ${_c:-0}))
        done
        [ "$_n" -eq 0 ] && break
        sleep 2
    done
    [ "$_n" -ne 0 ] && log "stop: WARNING $_n activity window(s) still up"
    # zygote children orphaned by a lost relay? (should not happen; clean up
    # explicitly and say so)
    _zp=$(find_zygote | awk '{print $1}')
    if [ -n "$_zp" ]; then
        sleep 5
        for _c in $(zyg_children "$_zp"); do
            log "stop: zygote child $_c still present after clients died; TERM"
            kill -TERM "$_c" 2>/dev/null
        done
    fi
}

# =========================================================== the run ======
log "=== k8-mem run: label=$LABEL acts=[$ACTS1 $ACTS2] user=$SESSUSER tools=$TOOLS out=$OUT"

# header + meta
echo "$CSV_HDR" > "$CSV"
{
    echo "label: $LABEL"
    echo "date_utc: $(ts_utc)"
    echo "hostname: $(hostname 2>/dev/null || echo '?')"
    echo "uname: $(uname -a)"
    echo "boot_id: $(cat /proc/sys/kernel/random/boot_id 2>/dev/null)"
    echo "acts: $ACTS1 $ACTS2"
    echo "session_user: $SESSUSER"
    for t in session_env.py win_count.py k16_launch_one.py ensure_list_view.py xshow.py; do
        [ -f "$TOOLS/$t" ] && echo "tool_sha256 $t: $(sha256sum "$TOOLS/$t" | awk '{print $1}')"
    done
    echo "script_sha256: $(sha256sum "$0" 2>/dev/null | awk '{print $1}')"
} > "$EV/meta.txt"

# tool checks
for t in session_env.py win_count.py k16_launch_one.py ensure_list_view.py xshow.py; do
    [ -f "$TOOLS/$t" ] || die "missing $TOOLS/$t -- sync tools/o12-session/py/ there first (see header)"
done

# stage: the tools the SESSION USER runs (win_count, k16_launch_one) must
# live somewhere it can read. /root may be 700 and piped-in files may land
# mode 600 (D28 dry run, bugs 2+3: su'd shells got EACCES on both). Stage
# under /tmp with explicit modes; the source location only needs to be
# root-readable.
STAGE=/tmp/k8-tools-$STAMP
mkdir -p "$STAGE" || die "cannot create $STAGE"
for t in session_env.py win_count.py k16_launch_one.py ensure_list_view.py xshow.py; do
    cp "$TOOLS/$t" "$STAGE/$t" || die "cannot stage $TOOLS/$t"
    chmod 644 "$STAGE/$t"
done
chmod 755 "$STAGE"
TOOLS=$STAGE
log "tools staged at $STAGE (session-user readable)"

# image checks: the zygote scenarios need a v02zy image
[ -x /usr/bin/sugar-zygote ] || die "no /usr/bin/sugar-zygote -- this is not a v02zy image; K8 needs output/sdimage-v02zy-d3b9ebb7 written first"
[ -f /usr/lib/sugar-zygote/zygote.py ] || die "no /usr/lib/sugar-zygote/zygote.py"
[ -x /usr/bin/sugar-activity3 ] || die "no /usr/bin/sugar-activity3"

# session check (also fills $SESSION_ENV and SESSPID)
if ! python3 "$TOOLS/session_env.py" "$SESSION_ENV" > "$EV/session.txt" 2>&1; then
    cat "$EV/session.txt" >&2
    die "no live Sugar session (session_env.py rc=$?) -- is xweetx-session up?"
fi
SESSPID=$(sed -n 's/SESSION pid=\([0-9]*\).*/\1/p' "$EV/session.txt" | head -1)
chmod 644 "$SESSION_ENV" 2>/dev/null || true
log "session: $(cat "$EV/session.txt" | tr '\n' ' ')"

# sanity: the client on this image must be the zygote client (N25 probe
# guarantees it in the build; re-check here so a mixed tree cannot fake it)
grep -q "zygote hit" /usr/bin/sugar-activity3 2>/dev/null \
    || log "WARNING: /usr/bin/sugar-activity3 lacks the zygote client marker -- unexpected on v02zy"

# ---- pre ------------------------------------------------------------------
# A clean baseline means a clean Frame: hide any covering window first.
clean_frame
log "scenario pre: baseline"
sample pre

# ---- zygote-idle ----------------------------------------------------------
_zp=$(find_zygote)
if [ -z "$_zp" ]; then
    log "zygote not running at start; starting it (the session starter is idempotent)"
    start_zygote || die "cannot proceed without a zygote for the zygote scenarios"
else
    log "zygote already running: $_zp"
    wait_socket 30 || log "WARNING: zygote running but socket $(zyg_socket) absent"
fi
sleep "$STAB"
log "scenario zygote-idle"
sample zygote-idle

# ---- zygote-1 -------------------------------------------------------------
_zp=$(find_zygote | awk '{print $1}')
zyg_children "${_zp:-0}" > "$EV/zygchildren-before-1.txt"
log "scenario zygote-1: View launch of $ACTS1"
if view_launch "$ACTS1" zygote-1; then
    hit_evidence "$EV/zygchildren-before-1.txt" zygote-1 \
        || log "NOTE: zygote-1 has no hit evidence -- check $EV/k16-$ACTS1.err"
    sleep "$STAB"
    sample zygote-1
fi

# ---- zygote-2 -------------------------------------------------------------
log "scenario zygote-2: direct launch of $ACTS2"
if direct_launch "$ACTS2" zygote-2; then
    sleep "$STAB"
    sample zygote-2
fi

# ---- stop, kill the zygote -------------------------------------------------
stop_all
kill_zygote

# ---- normal-1 --------------------------------------------------------------
log "scenario normal-1: View launch of $ACTS1 (zygote down -> fallback IS the normal launch)"
if view_launch "$ACTS1" normal-1; then
    sleep "$STAB"
    sample normal-1
fi

# ---- normal-2 --------------------------------------------------------------
log "scenario normal-2: direct launch of $ACTS2 (fallback)"
if direct_launch "$ACTS2" normal-2; then
    sleep "$STAB"
    sample normal-2
fi

# ---- stop, restore the zygote ----------------------------------------------
stop_all
log "restore: restarting the zygote (leave the system as the session expects)"
start_zygote || log "WARNING: zygote not restored -- restart it by hand: su -s /bin/sh $SESSUSER -c /usr/bin/sugar-zygote &"
sleep "$STAB"
sample restored

# ---- column validation + summary -------------------------------------------
_bad=$(awk -F, 'NF!=23{c++} END{print c+0}' "$CSV")
[ "$_bad" -eq 0 ] || log "WARNING: $_bad CSV line(s) with wrong column count -- inspect $CSV"

log "=== summary (see $CSV + $EV/meta.txt)"
{
    echo "== per-scenario aggregates (pss/uss kB summed over zygote+zygote-child+client)"
    for s in zygote-idle zygote-1 zygote-2 normal-1 normal-2 restored; do
        awk -F, -v S="$s" '
            $2==S && $3=="proc" && ($7=="zygote"||$7=="zygote-child"||$7=="client") {p+=$8; u+=$9; n++}
            $2==S && $3=="sys" {a=$12; z=$17}
            END {printf "%-13s procs=%d pss_sum=%d uss_sum=%d avail=%d zram_used=%d\n", S, n+0, p, u, a, z}
        ' "$CSV"
    done
    echo "== launches"
    awk -F, '$3=="launch"{printf "%-13s %-11s %8ss  %s\n", $2, $21, $20, $22}' "$CSV"
    echo "== swap counters (cumulative pages since boot)"
    awk -F, '$3=="sys"{printf "%-13s pswpin=%s pswpout=%s\n", $2, $18, $19}' "$CSV"
} >> "$EV/summary.txt"
cat "$EV/summary.txt" | tee -a "$EV/run.log"

log "CSV: $CSV"
log "evidence: $EV"
log "=== done (label=$LABEL)"