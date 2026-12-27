#!/bin/bash
# k47.sh - film the original system and ours on one XO-1, with nobody clicking (K47).
#
#   k47.sh check  WORK [N]      N restarts of our own system (4): does the firmware read our card every time? First of all.
#   k47.sh recon  WORK          one trip into the original: shows where its icons are (about 8 min)
#   k47.sh rounds WORK N        N rounds: original boots and opens four activities, then ours does (about 20 min each)
#   k47.sh finish WORK          put our card's boot script back; also done by itself after recon and rounds
#
# Runs on agent. WORK is a folder there with initrd.img and ogclick (tools/k47/README.md); rounds also need
# WORK/positions. Films go to WORK/films, never into the repo. Every step is on a clock: start it, leave it alone,
# read WORK/log when it is over.
#
# On our card's boot partition only: olpc.fth is swapped for olpc-k47.fth and og.img is added; both are undone at the
# end. The original is started by the firmware's one-shot flag, so any next start is ours. Nothing is written to the
# original's flash by us, nobody logs in to it. If the XO doesn't come back, this stops: the owner switches it off and on.
set -u
HERE=$(cd "$(dirname "$0")" && pwd); REPO=$HERE/../..
MODE=${1:-}; W=${2:-}; N=${3:-1}
XO=${XO:-root@192.168.3.152}
FILM=${K47_FILM:-$REPO/tools/cam_film.sh}
OG="python3 $HERE/og.py"
T=${K47_TICK:-1}                                    # only the test makes a second shorter
case $MODE in check|recon|rounds|finish) ;; *) sed -n '2,9p' "$0"; exit 2 ;; esac
[ -d "$W" ] || { echo "k47: no folder $W" >&2; exit 2; }
W=$(cd "$W" && pwd); mkdir -p "$W/films"
xo()  { ssh -o ConnectTimeout=8 -o BatchMode=yes -o ServerAliveInterval=5 -o ServerAliveCountMax=3 "$XO" "$@"; }
log() { echo "[$(date -u +%FT%TZ)] $*" | tee -a "$W/log"; }
CHANGED=
die() {
  log "STOP: $*"
  [ -n "$CHANGED" ] && { xo true 2>/dev/null && finish || log "after the restart, run: k47.sh finish $W"; }
  exit 1
}
nap() { sleep "$(awk "BEGIN{print $1*$T}")"; }
sum() { sha256sum "$1" | cut -d' ' -f1; }

NORMAL=$REPO/boot/olpc.fth; SPECIAL=$HERE/olpc-k47.fth

put() {  # put FILE NAME: onto the card's boot partition, checked, and only then in place
  xo "cat > /boot/boot/k47.tmp && sync" < "$1" || return 1
  [ "$(xo "sha256sum /boot/boot/k47.tmp" | cut -d' ' -f1)" = "$(sum "$1")" ] || return 1
  xo "mv -f /boot/boot/k47.tmp /boot/boot/$2 && sync"
}
finish() {
  put "$NORMAL" olpc.fth || { log "the boot script is NOT back: run 'k47.sh finish $W' when .152 answers"; return 1; }
  xo "rm -f /boot/boot/og.img; printf '\\002' | dd of=/dev/port bs=1 seek=114 count=1 conv=notrunc 2>/dev/null
      printf N | dd of=/dev/port bs=1 seek=115 count=1 conv=notrunc 2>/dev/null; xo-lock release apps; sync"
  CHANGED=
  log "the card is as it was: $(xo 'sha256sum /boot/boot/olpc.fth; ls /boot/boot' | tr '\n' ' ')"
}
prepare() {  # prepare PLAN
  xo true || die ".152 does not answer: is our card in and the XO on?"
  xo '[ -x /usr/sbin/xo-kernel ]' || die "this is not our system"
  case "$(xo "tr -d '\\000' </proc/device-tree/chosen/bootpath")" in *nand*|*usb*) die "it did not start from our card" ;; esac
  have=$(xo "sha256sum /boot/boot/olpc.fth" | cut -d' ' -f1)
  [ "$have" = "$(sum "$NORMAL")" ] || [ "$have" = "$(sum "$SPECIAL")" ] || die "an unknown boot script is on the card"
  xo "xo-lock take apps 'K47 films' --ttl 240" || die "someone else has the XO"
  $OG pack "$W/initrd.img" "$W/ogclick" "$1" "$W/og.img" || die "could not make og.img"
  [ "$(xo "df -k /boot | tail -1 | tr -s ' ' | cut -d' ' -f4")" -gt 8000 ] || die "no room on the boot partition"
  CHANGED=1
  put "$W/og.img" og.img || die "og.img did not arrive whole"
  put "$SPECIAL" olpc.fth || die "the boot script did not arrive whole"
}
owner_free() {  # before every restart: nobody may be working on the XO (A-319). An idle window doesn't count
  local out rc
  out=$(xo "python3 - --tell 'Hermes restarts this XO now (K47). Log in again in about 3 minutes'" < "$REPO/tools/owner-check.py"); rc=$?
  log "$out"
  return $rc
}
GONE="ours did not come back. If .152 answers ping but not SSH, it runs the original: the firmware did not read our card.
  The owner shuts it down, pushes the card in again and switches it on"
ours_back() {  # wait up to 8 min for our system
  local i
  for i in $(seq 1 48); do xo true 2>/dev/null && { log "ours is back"; return 0; }; nap 10; done
  return 1
}
film() { CAM_FPS=15 "$FILM" "$1" "$W/films/$2" >>"$W/log" 2>&1 || log "WARNING: film $2 failed"; }
to_original() {  # one start of the original: the firmware clears the flag itself
  owner_free || die "someone is using the XO (or it could not be asked): not restarted"
  xo "printf '\\002' | dd of=/dev/port bs=1 seek=114 count=1 conv=notrunc 2>/dev/null
      printf A | dd of=/dev/port bs=1 seek=115 count=1 conv=notrunc 2>/dev/null
      printf '\\002' | dd of=/dev/port bs=1 seek=114 count=1 conv=notrunc 2>/dev/null
      [ \"\$(dd if=/dev/port bs=1 skip=115 count=1 2>/dev/null)\" = A ]" || die "the one-shot flag did not stick"
  log "restarting into the original"
  xo "sync; (sleep 2; reboot) >/dev/null 2>&1 </dev/null &"
}

[ "$MODE" = finish ] && { finish; exit; }

if [ "$MODE" = check ]; then
  [ "$N" -gt 1 ] || N=4
  id() { xo "cat /proc/sys/kernel/random/boot_id" 2>/dev/null; }
  was=$(id); [ -n "$was" ] || die ".152 does not answer: is our card in and the XO on?"
  xo '[ -x /usr/sbin/xo-kernel ]' || die "this is not our system"
  xo "xo-lock take apps 'K47 restart check' --ttl 60" || die "someone else has the XO"
  for r in $(seq 1 "$N"); do
    owner_free || { xo "xo-lock release apps"; die "stopped before restart $r of $N: someone is using the XO (or it could not be asked)"; }
    xo "sync; (sleep 2; reboot) >/dev/null 2>&1 </dev/null &"
    now=
    for i in $(seq 1 36); do nap 10; now=$(id); [ -n "$now" ] && [ "$now" != "$was" ] && break; now=; done
    [ -n "$now" ] || die "restart $r of $N: $GONE"
    log "restart $r of $N: ours, after about $((i * 10)) s; card errors in dmesg: $(xo 'dmesg | grep -ci "mmc.*error"')"
    was=$now
  done
  xo "xo-lock release apps"
  log "the card was read at all $N restarts"; exit
fi

FREE=$(df -k "$W" | tail -1 | awk '{print $4}')
[ "$FREE" -gt $((3000000 * N)) ] || die "not enough room for the films in $W"

if [ "$MODE" = recon ]; then
  $OG plan recon > "$W/recon.plan" || die "no recon plan"
  prepare "$W/recon.plan"
  to_original
  film 360 "recon-$(date -u +%H%M).avi"
  ours_back || die "$GONE"
  finish; exit
fi

[ -f "$W/positions" ] || die "no $W/positions: make it from the recon film first"
$OG plan round "$W/positions" > "$W/round.plan" || die "no round plan"
$OG plan ours > "$W/ours.plan" || die "no plan for ours"
prepare "$W/round.plan"
for r in $(seq 1 "$N"); do
  log "round $r of $N"
  S=$(date -u +%H%M)
  to_original
  film 170 "$S-r$r-original-boot.avi"
  film 290 "$S-r$r-original-open.avi"
  film 300 "$S-r$r-ours-boot.avi"
  ours_back || die "$GONE"
  xo "cat > /tmp/ogclick && chmod 755 /tmp/ogclick" < "$W/ogclick"
  xo "cat > /tmp/ours.plan" < "$W/ours.plan"
  film 240 "$S-r$r-ours-open.avi" &
  nap 4
  xo "/tmp/ogclick /tmp/ours.plan </dev/null >/dev/null 2>&1" || log "WARNING: our side's clicks did not start"
  wait
done
finish && xo "(sleep 2; reboot) >/dev/null 2>&1 </dev/null &"
log "all rounds done, .152 restarts into ours; nothing has been looked at yet"
