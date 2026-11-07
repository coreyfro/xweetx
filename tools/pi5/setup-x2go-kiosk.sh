#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# setup-x2go-kiosk.sh -- let XOs open the CoderBot UI on this Pi 5 over X2Go/NX.
#
#   sudo ./setup-x2go-kiosk.sh [CODERBOT_URL]      (default http://localhost/)
#
# Creates a "robot" account whose X2Go session is a full-screen Chromium on the
# CoderBot web UI.  Chromium runs on the Pi; the XO only displays it.
# Logins are key-only: add each XO's public key with add-xo-key.sh.
# STATUS: written without a Pi to test on.
set -eu
URL=${1:-http://localhost/}
[ "$(id -u)" = 0 ] || { echo "run with sudo" >&2; exit 1; }

apt-get update
apt-get install -y x2goserver x2goserver-xsession chromium

id robot >/dev/null 2>&1 || adduser --disabled-password --gecos "CoderBot XO client" robot
install -d -m 700 -o robot -g robot /home/robot/.ssh
touch /home/robot/.ssh/authorized_keys
chown robot:robot /home/robot/.ssh/authorized_keys; chmod 600 /home/robot/.ssh/authorized_keys

# The kiosk command the XO asks for (pyhoca-cli -c /usr/local/bin/coderbot-kiosk)
cat > /usr/local/bin/coderbot-kiosk <<EOK
#!/bin/sh
# 1200x900 matches the XO screen; no GPU inside an NX session.
exec chromium --kiosk --incognito --no-first-run --noerrdialogs \\
    --disable-gpu --disable-smooth-scrolling --disable-features=Translate \\
    --force-device-scale-factor=1 --window-size=1200,900 \\
    --force-dark-mode=false "$URL"
EOK
chmod 755 /usr/local/bin/coderbot-kiosk

systemctl enable --now ssh
echo "Done. Kiosk command: /usr/local/bin/coderbot-kiosk -> $URL"
echo "Next: ./add-xo-key.sh <xo-public-key-file> for each XO."
