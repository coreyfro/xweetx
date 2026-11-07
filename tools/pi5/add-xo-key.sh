#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# add-xo-key.sh KEYFILE -- allow one XO (its SSH public key) to open the kiosk.
set -eu
K=${1:?usage: $0 xo-key.pub}
[ "$(id -u)" = 0 ] || { echo "run with sudo" >&2; exit 1; }
grep -qxF "$(cat "$K")" /home/robot/.ssh/authorized_keys 2>/dev/null || cat "$K" >> /home/robot/.ssh/authorized_keys
echo "added $(cut -d' ' -f3 "$K") ($(wc -l < /home/robot/.ssh/authorized_keys) keys total)"
