#!/bin/sh
# n46-mcast-route-dispatcher.sh -- NetworkManager dispatcher hook that pins the
# multicast group range (224.0.0.0/4) to eth0, the shared nLan between the two
# N60 item-3 guests.
#
# Why: the XMPP MUC that carries the Sugar collaboration traffic uses multicast
# group addresses (224.0.0.x). On the VM pair the group traffic egresses eth1
# (the management NIC, user-mode netdev) instead of eth0 (the socket-pair nLan),
# so the two guests never see each other's group traffic and the MUC never
# federates -- GetMembers stays ['1'] on both sides even though discovery (mDNS)
# works. The fix, per A-359 section 3 and the 2026-12-22 N46 ruling
# (workshop/reports/n46-two-vm-sharing-2026-12-22.md, "Ruling applied"), is a
# link route:  ip route replace 224.0.0.0/4 dev eth0
#
# It does NOT survive a guest restart unless something re-adds it, so it lives
# here as an NM dispatcher hook: NetworkManager runs every executable file in
# /etc/NetworkManager/dispatcher.d/ when an interface changes state, with
# $1=interface and $2=event. This fires "up" for eth0 on every boot and on every
# re-connect, so the route is re-pinned automatically and idempotently.
#
# Install (as root, inside the guest):
#   cp n46-mcast-route-dispatcher.sh /etc/NetworkManager/dispatcher.d/99-mcast-route
#   chmod 755 /etc/NetworkManager/dispatcher.d/99-mcast-route
#   ip route replace 224.0.0.0/4 dev eth0     # apply now, without waiting for NM
#
# n46-guest-setup.sh installs this on every freshly-created guest so it cannot
# be forgotten (A-359 section 3).

[ "$2" = "up" ] || exit 0
[ "$1" = "eth0" ] || exit 0

# Idempotent: "replace" adds the route if absent, refreshes it if present.
/sbin/ip route replace 224.0.0.0/4 dev eth0
exit 0