#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# xo-kernel-deploy.sh XO_ADDRESS xo1|xo4 kernel-BOARD-TAG.tar
#
# Install a test kernel built by scripts/build-alt-kernel.sh onto a running XO: the kernel goes
# to the card's boot partition (\boot\k<TAG>.<board>), its modules to /lib/modules/<release>/.
# Nothing is activated: run `xo-kernel use TAG` on the XO (or tools/kernel-ab.sh) for that.
# Rule 8: the identity check runs in the same SSH command as the write.
set -eu
HOST=${1:?usage: xo-kernel-deploy.sh XO_ADDRESS xo1|xo4 TARBALL}
BOARD=${2:?board}
TAR=${3:?tarball}
case $BOARD in xo1) ARCH=i586 ;; xo4) ARCH=armv7l ;; *) echo "board: xo1 or xo4" >&2; exit 2 ;; esac
[ -f "$TAR" ] || { echo "no $TAR" >&2; exit 1; }
if [ -f "$TAR.sha256" ]; then
  ( cd "$(dirname "$TAR")" && sha256sum -c "$(basename "$TAR").sha256" ) >/dev/null ||
    { echo "checksum mismatch for $TAR" >&2; exit 1; }
fi
K=$(tar -tf "$TAR" | grep "^boot/boot/k.*\.$BOARD\$" | head -1)
[ -n "$K" ] || { echo "$TAR holds no boot/boot/k*.$BOARD" >&2; exit 1; }
need_kb=$(( $(tar -xOf "$TAR" "$K" | wc -c) / 1024 + 1024 ))
SSH="ssh -o BatchMode=yes -o ConnectTimeout=10 root@$HOST"

# identity + room on the boot partition, then unpack, all in one remote command
$SSH "m=\$(uname -m); case \$m in i?86) m=i586;; esac; [ \"\$m\" = $ARCH ] || { echo \"not the $BOARD (\$m)\" >&2; exit 3; }
      [ -f /boot/boot/olpc.fth ] || { echo 'card boot partition not on /boot' >&2; exit 3; }
      free=\$(df -k /boot | awk 'NR==2 {print \$4}'); [ \"\$free\" -gt $need_kb ] || { echo \"boot partition: \${free} KiB free, need $need_kb\" >&2; exit 4; }
      tar -xf - -C / && sync" < "$TAR"

want=$(tar -xOf "$TAR" "$K" | sha256sum | cut -d' ' -f1)
got=$($SSH "sha256sum /$K" | cut -d' ' -f1)
[ "$want" = "$got" ] || { echo "VERIFY FAILED: /$K on the XO differs" >&2; exit 1; }
TAG=${K#boot/boot/k}; TAG=${TAG%.$BOARD}
echo "deployed: /$K ($want) and its modules"
echo "next: ssh root@$HOST xo-kernel use $TAG && reboot   (or tools/kernel-ab.sh)"
