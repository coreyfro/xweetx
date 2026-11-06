#!/bin/sh
# xo-enable-ssh.sh -- enable key-only SSH on a stock OLPC OS (13.2.x / Fedora 18,
# also tries older sysvinit-based OLPC releases). Run as root:
#     su -
#     sh /path/to/xo-enable-ssh.sh
# Put the build host's public key next to this script as  xo.pub  first.

set -u
DIR=$(cd "$(dirname "$0")" && pwd)
KEY="$DIR/xo.pub"
[ "$(id -u)" = 0 ] || { echo "run as root (su -)"; exit 1; }
[ -s "$KEY" ] || { echo "missing $KEY (copy the build host's public key there)"; exit 1; }

echo "== OS: $(cat /etc/olpc-release 2>/dev/null) / $(cat /etc/fedora-release 2>/dev/null)"

# 1. sshd present?
if ! command -v sshd >/dev/null 2>&1 && [ ! -x /usr/sbin/sshd ]; then
    echo "!! openssh-server is NOT installed. Stop here and tell the architect"
    echo "   (rpm -q openssh-server: $(rpm -q openssh-server 2>&1))"
    exit 2
fi
echo "== sshd: $(/usr/sbin/sshd -V 2>&1 | head -1; ssh -V 2>&1)"

# 2. install the key for root and olpc
for u in root olpc; do
    h=$(getent passwd $u | cut -d: -f6); [ -n "$h" ] && [ -d "$h" ] || continue
    mkdir -p "$h/.ssh"
    grep -qxF "$(cat "$KEY")" "$h/.ssh/authorized_keys" 2>/dev/null || cat "$KEY" >> "$h/.ssh/authorized_keys"
    chmod 700 "$h/.ssh"; chmod 600 "$h/.ssh/authorized_keys"
    chown -R $u:$(id -gn $u) "$h/.ssh"
    echo "== key installed for $u ($h/.ssh/authorized_keys)"
done

# 3. enable + start
if command -v systemctl >/dev/null 2>&1; then
    systemctl enable sshd.service && systemctl restart sshd.service
    systemctl --no-pager status sshd.service | head -5
else
    chkconfig sshd on; service sshd restart
fi

# 4. firewall: only add a rule if INPUT would otherwise block port 22
if command -v iptables >/dev/null 2>&1; then
    if iptables -S INPUT 2>/dev/null | grep -qE -- '-P INPUT (DROP|REJECT)|-j (REJECT|DROP)'; then
        iptables -C INPUT -p tcp --dport 22 -j ACCEPT 2>/dev/null || iptables -I INPUT -p tcp --dport 22 -j ACCEPT
        echo "== opened tcp/22 in iptables (runtime)"
        if [ -f /etc/sysconfig/iptables ] && ! grep -q -- '--dport 22' /etc/sysconfig/iptables; then
            iptables-save > /etc/sysconfig/iptables && echo "== saved to /etc/sysconfig/iptables"
        fi
    else
        echo "== iptables does not block input; nothing to do"
    fi
fi

# 5. report
echo "== host keys:"; ls /etc/ssh/ssh_host_*_key.pub 2>/dev/null
echo "== addresses (plug the USB-Ethernet in first; it will be eth1 on the XO-4):"
ip -4 -o addr show 2>/dev/null | awk '{print "   " $2 " " $4}'
echo
echo "NEXT: Sugar > My Settings > Power > turn OFF automatic power management,"
echo "      otherwise the XO suspends when idle and drops the SSH session."
