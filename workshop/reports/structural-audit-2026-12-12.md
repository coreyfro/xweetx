# Structural audit — what the stock OLPC OS does at idle that v0.1 doesn't

Instruction 42 Part A, worked as Instruction 43 item C2. **Read-only** — no changes
anywhere: the XOSUGAR drive was mounted `ro,noload` for inspection and unmounted
after; the card was not modified; nothing was started, stopped or killed.

Run: cron 2026-12-12 20:30 PST (2026-12-13 04:3x UTC), card lock
`systems: cron 2030 C2 structural audit`. All commands over SSH to .152 (v0.1) and
read-only file inspection of the trees on the drive.

## Method and sources

| Column | What it is | How inspected |
|---|---|---|
| **OLPC OS 11.3.0 build 883** | the stock OS from .152's own NAND; tree `trees/stock113` on the XOSUGAR drive — "OLPC release 11 (based on Fedora 14)", sysvinit (`id:5:initdefault`), Python 2.7 | tree files: `etc/inittab`, `etc/rc5.d`, `etc/init.d`, `etc/cron.d`, `etc/crontab`, `etc/cron.{daily,hourly}`, `etc/xdg/autostart`, binary/path existence checks |
| **OLPC OS 13.2.11** | the stock OS measured on .65 (xo1-132); tree `trees/stock1311` — "OLPC release 13 (based on Fedora 18)", systemd, kernel dir `3.3.8_xo1-20150317.1153.olpc.7ceb87d` (an XO-1 kernel), Python 2.7.3 | tree files: `etc/systemd/system/*.wants`, `usr/lib/systemd/system/*.wants`, unit/timer existence, `etc/xdg/autostart`, binary/path checks |
| **BEETX v0.1** | running on .152 right now | live at idle: `ps`, per-process VmRSS from `/proc/*/status`, `/proc/meminfo`, `/proc/meminfo`+zram `mm_stat`, `/etc/inittab` + `init.d` listing, binary/path checks |

Tree provenance: both stock trees are the official images unpacked for the M2
rehearsal (`workshop/reports/m2-stock-rehearsal-2026-12-11.md`; source tarballs
`os883.tree.tar.lzma` / `32023o0.tree.tar.lzma` with MD5 records under
`m2-stock/` on the drive; staged by `m2-stock/extract-m2.sh`).

**Stock idle RSS is NOT measured.** It needs the stock OS booted; that is the M2a/M2b
runs' job (M2-STOCK-CHECKLIST: 10-min idle memory over SSH). This audit is the
structural half only: present/not-present, enabled-at-boot, scheduled jobs, and the
v0.1 side measured live.

v0.1 state at measurement (2026-12-13 ~04:35 UTC): uptime 2:03, Sugar at rest on the
home view (no activity launched). MemTotal 229,472 kB · MemFree 40,620 ·
MemAvailable 156,072 · zram SwapTotal 114,732 kB, SwapFree 114,732 (nothing swapped
at idle; zram `orig_data_size` 4 KB).

Gap marks are **proposals**; the architect decides (Instruction 42 Part A).

## The table

Marks: ✓ present/enabled · ✗ absent · (K) legacy-script present but KILLED in
runlevel 5 · n/t not traced this pass.

### Networking

| Capability | 11.3.0 b883 | 13.2.11 | v0.1 | v0.1 gap (proposal) |
|---|---|---|---|---|
| NetworkManager | ✓ S23NetworkManager | ✓ NM.service enabled | ✓ S45, running (RSS 8.1 MB) | none |
| wpa_supplicant | ✓ binary; **(K84) in rc5 — see Q1** | ✓ binary | ✓ running `-u` (RSS 5.6 MB) | none |
| avahi (mDNS) | ✓ S24 | ✓ avahi-daemon.service enabled | ✓ S50, running `xo.local` (~2.3 MB both procs) | none |
| iwd | n/t | n/t | binary present, init **disabled** (`disabled.S40iwd`) | none (deliberate) |
| dnsmasq | ✓ binary; (K50) in rc5 | ✗ | ✗ | **[never]** — Sugar's mesh needs no DHCP daemon; hotspot serving is a v0.2 question |
| sshd / dropbear (remote admin) | ✓ sshd binary; (K25) in rc5 | ✓ sshd binary; enablement n/t | ✓ dropbear running (S50; root, key-only, no password) | note: bench feature; the root/no-password posture is the V01-NOTES wart — **[later]** hardening decision |
| Firewall | iptables+ip6tables binaries + init scripts; (K92) in rc5 = off by default | firewalld.service enabled + iptables binary | ✗ no iptables binary, no firewall | **[later]** (hardening; not needed for the wired-bench PoC) |
| rdisc (IPv6 router discovery) | ✓ (K89) | ✓ binary | ✗ | **[never]** |
| netconsole | ✓ init script (K50) | ✗ n/t | ✗ | **[never]** (debug facility) |
| **HTTPS / TLS client** | ✓ curl + openssl + wget | ✓ curl + wget (curl implies libssl; no openssl CLI) | **✗ ABSENT** — no python `_ssl`, no curl/openssl; busybox wget http/ftp-only | **[needed for v0.1]** — Browse + updates need it. Fix = v0.2 delta 3 (python ssl + ca-certificates), building now. Evidence: 17:30-run absorbed record + this run's pre-filled rows in HERMES-STATUS |
| Plain-HTTP client | ✓ | ✓ | ✓ verified working: external fetch RC=0 (via wired) + robot-ap-path fetch server-side **200** (10.42.0.0/24 exists only on wifi) | none |

### Collaboration

| Capability | 11.3.0 b883 | 13.2.11 | v0.1 | v0.1 gap (proposal) |
|---|---|---|---|---|
| telepathy-gabble (XMPP) | ✓ | ✓ | ✗ | **[later]** — queued as build-lane B6 (gabble + salut + glib + mission-control w/ introspection into v02) |
| telepathy-salut (link-local mesh) | ✓ | ✓ | ✓ running (RSS 9.3 MB; provider `/usr/lib/telepathy/salut-0`) | none |
| mission-control | ✓ | ✓ | ✓ running (RSS 5.8 MB) | none structurally; introspection support is in B6 |

### Power management

| Capability | 11.3.0 b883 | 13.2.11 | v0.1 | v0.1 gap (proposal) |
|---|---|---|---|---|
| powerd | ✓ binary | ✓ powerd.service enabled | ✗ | **[later]** — WP-19 performance/power pass |
| upowerd | ✓ (libexec) | ✓ (libexec) | ✓ running (RSS 4.5 MB) | none |
| batti (battery indicator) | ✓ binary + autostart | ✗ (not in usr/bin sweep) | ✗ | **[later]** (part of the power pass) |
| Suspend policy | via powerd | via powerd | kernel states `freeze mem` (S2 idle + S3 mem; no disk/hibernate); no policy daemon | **[later]** |
| DCON access | ✓ S12dcon-access script | no dcon module file found (3.3.8_xo1 kernel handles it differently; n/t) | ✓ `olpc_dcon` module loaded + `dcon` platform device + S12dcon-access script | none (matches 113) |
| olpc-kbdshim (XO-1 key shim) | ✓ udev rule | ✓ olpc-kbdshim.service **enabled** | ✗ no binary, no udev rules found | **[later]** — function/special-key handling; verify what jarabe covers first |

### Sound

| Capability | 11.3.0 b883 | 13.2.11 | v0.1 | v0.1 gap (proposal) |
|---|---|---|---|---|
| ALSA | ✓ stack present (state-restore n/t) | ✓ + alsa-restore.service enabled (basic.target.wants) | ✓ kernel driver + `/dev/snd` (pcmC0D0c/p, controlC0) + alsactl | none |
| PulseAudio | ✗ | ✗ | ✗ | none — nobody ships it |

### Keyring / secrets

| Capability | 11.3.0 b883 | 13.2.11 | v0.1 | v0.1 gap (proposal) |
|---|---|---|---|---|
| gnome-keyring | ✓ daemon + 4 autostart entries (secrets, ssh, gpg, pkcs11) | ✓ same 4 | ✗ | **[later]** — secret storage for Browse/accounts; not in the six activities' core loop |

### Journal / datastore

| Capability | 11.3.0 b883 | 13.2.11 | v0.1 | v0.1 gap (proposal) |
|---|---|---|---|---|
| datastore index service | ✓ datastore-service | ✓ datastore-service | ✓ running (RSS 25.0 MB; bucket dirs under `/home/olpc/.sugar/default/datastore`) | none |
| copy-to/from-journal tools | ✓ | ✓ | ✓ both present | none |
| **Journal backup** | ✓ ds-backup cron: `*/30 * * * * olpc /usr/bin/ds-backup.sh` | ✓ ds-backup.timer **enabled** | ✗ — no backup tooling at all (no rsync/rdiff-backup/storetar; zero cron jobs) | **[later]** — data safety before real use; small job once the datastore layout is settled |

### Updates

| Capability | 11.3.0 b883 | 13.2.11 | v0.1 | v0.1 gap (proposal) |
|---|---|---|---|---|
| olpc-update | ✓ binary + query cron `*/15 * * * * root /usr/sbin/olpc-update-query --auto -s 10` | ✓ binary + olpc-update-query.timer **enabled** | ✗ | **[never]** as a direct analog — BEETX's update path is a new SD image; a query daemon against OLPC's update server has no target |

### Time sync

| Capability | 11.3.0 b883 | 13.2.11 | v0.1 | v0.1 gap (proposal) |
|---|---|---|---|---|
| NTP client | ✗ no ntpd/chronyd/ntpdate binary found | ntpdate.service + time-sync.target shipped; enabled path beyond unit files not traced (see Q5) | ✓ chronyd enabled (S49) and **synced at measurement**: stratum 2, system clock 62 µs fast of NTP time (via eth0) | none — v0.1 is the strongest of the three here |

### Logging

| Capability | 11.3.0 b883 | 13.2.11 | v0.1 | v0.1 gap (proposal) |
|---|---|---|---|---|
| syslog daemon | ✓ rsyslogd (S12; `/sbin/rsyslogd`) | ✓ rsyslogd + syslog.service (journald.conf present) | ✓ busybox syslogd + klogd (S01/S02) → ring `/var/lib/xo-log/messages` (`-s 256 -b 4`; rotation files messages.0–.3, oldest held Dec 12 16:44) + klogd | none (different implementation; smaller retention — next row) |
| log rotation | ✓ logrotate + cron.daily/logrotate | logrotate binary present; no schedule unit found this pass | ✗ no logrotate; syslogd's own ring only; crond has zero crontabs | **[later]** minor (rootfs is small and mostly static) |

### Cron / scheduled jobs

| Capability | 11.3.0 b883 | 13.2.11 | v0.1 | v0.1 gap (proposal) |
|---|---|---|---|---|
| cron daemon | ✓ crond S90 + cron.hourly (0anacron) + cron.daily (logrotate) | no cron.d/crontab found; timers instead | ✓ crond running (S50) but **ZERO crontabs** (`/etc/crontabs`, `/etc/cron.d`, `/var/spool/cron` all absent) | see Q2: an empty crond costs 0.9 MB RSS for nothing — disable, or give it jobs |
| OLPC cron jobs | ds-backup (*/30), olpc-update-query (*/15), 0hourly run-parts | ds-backup.timer, olpc-update-query.timer, systemd-tmpfiles-clean.timer (all enabled) | none | backup → **[later]** (above); update-query → **[never]**; tmpfiles-clean → **[never]** (our /tmp hygiene is boot-time) |

### Swap / zram

| Capability | 11.3.0 b883 | 13.2.11 | v0.1 | v0.1 gap (proposal) |
|---|---|---|---|---|
| zram / swap | no zram entry found in tree (fstab clean, no units/scripts; not traced further) | same | ✓ zram0 112 MB via S02zram; idle (nothing swapped; orig_data 4 KB) | none — v0.1 has what the trees don't show (stock may set swap up outside the tree; untraced) |

### Fonts and input methods

| Capability | 11.3.0 b883 | 13.2.11 | v0.1 | v0.1 gap (proposal) |
|---|---|---|---|---|
| Fonts | 9 families (default, dejavu, google-droid, kacst, khmeros, lohit-devanagari, lyx, nafees-web-naskh, sil-abyssinica) | 11 (+ abattis-cantarell, gnu-free) | 2 dirs (X11, dejavu); `fc-list` = 21 faces | **[later]** — localization: Indic/Khmer/Lao/Naskh/Amharic faces matter for OLPC's multilingual goal; v0.1 is English-first |
| Input methods | imsettings-start autostarted (ibus daemon binary not at usr/bin; other locations n/t) | imsettings-start autostarted (same caveat) | ✗ no imsettings; GTK3 immodules present (xim, cedilla, cyrillic-translit, thai, multipress, am-et, ipa, ti-er, ti-et, viqr, inuktitut — 11) | **[later]** (localization) |

### Anything else running at idle / structural extras

| Item | 11.3.0 b883 | 13.2.11 | v0.1 | note / proposal |
|---|---|---|---|---|
| Desktop session | Sugar (olpc-switch-to-sugar; sugar binary) | Sugar + olpc-dm.service (display manager) | xweetx-session → jarabe.main (python3) + metacity | v0.1 *is* Sugar — no gap |
| nm-applet (network tray) | ✓ autostart | ✓ autostart | ✗ | none — Sugar's Neighborhood replaces it |
| gnome-settings-daemon | ✓ autostart | ✓ autostart | ✗ | **[never]** for v0.1 scope — Sugar's control panel + jarabe own settings; gs-d is a GNOME-session component (media-key behavior untested — noted, not proposed) |
| polkit + auth agent | ✓ polkit-1 infra + polkit-gnome agent (autostart) | ✓ polkitd + agent helper | ✗ no polkitd, no agent | **[later]** — authorization framework; today everything runs as root (the V01-NOTES wart); relevant once non-root users exist |
| Accessibility (at-spi) | ✓ gnome-at-session autostart | ✓ at-spi-dbus-bus autostart | ✓ at-spi2-registryd + bus-launcher running (~10.2 MB combined; GTK auto-start) | none |
| nautilus autostart | ✗ | ✓ (1311 only) | ✗ | **[never]** — the Journal is v0.1's file view |
| Boot splash | — | ✓ plymouth-start.service (+ halt/switch-root wants) | ✗ console text → X | **[never]** cosmetic |
| systemd-readahead | — | ✓ readahead-collect.service + done.timer | ✗ | **[later]** — boot-time perf, WP-19 |
| First-boot config | ✓ olpc-configure (S01) | fedora-configure.service (basic.target.wants) | ✗ | **[never]** — our first boot is image-based, different pipeline |
| Flash-full protection | ✓ diskspacecheck (S02) + diskspacerecover (S03) | n/t | ✗ | **[later]** — genuinely useful on a 2 GB card with a growing Journal |
| mdmonitor (RAID) | ✓ (K85) | ✗ n/t | ✗ | **[never]** — no RAID on XO-1 |
| ul-warning | ✓ S01 | ✗ n/t | ✗ | observation — OLPC-specific; purpose not traced this pass; **[never]** |
| Serial console | — | — | xo-serial-console respawn (inittab) + getty tty2 | bench feature; part of the "test image, not a child's daily use" note |
| GConf schemas | — | — | S36gconf-schemas runs gconftool-2 at boot; **no gconfd running** | observation — vestige of the Sugar settings path; v0.2 cleanup candidate (Q4) |
| Module loading / RNG seed | udev-post (S26) | fedora-loadmodules, fedora-autorelabel×2, systemd-random-seed-save | S10udevd + S11modules + S01seedrng | covered — no meaningful gap |

## v0.1 idle process table (measured, 2026-12-13 ~04:35 UTC)

VmRSS per process, Sugar at rest on the home view. (Stock columns unmeasured —
see Method.)

| RSS kB | PID | Process |
|---:|---:|---|
| 62,548 | 240 | python3 (jarabe shell) |
| 24,992 | 363 | python3 (datastore-service) |
| 16,956 | 331 | metacity |
| 12,148 | 175 | Xorg |
| 9,320 | 347 | telepathy-salut |
| 8,144 | 184 | NetworkManager |
| 5,764 | 345 | mission-control |
| 5,648 | 255 | wpa_supplicant |
| 5,408 | 339 | at-spi2-registryd |
| 4,780 | 312 | at-spi-bus-launcher |
| 4,452 | 367 | upowerd |
| 2,388 | 116 | udevd |
| 1,424 | 204 | avahi-daemon |
| 1,420 | 317 | dbus-daemon (at-spi session) |
| 1,320 | 161 | dbus-daemon (system) |
| 1,280 | 220 | xweetx-session |
| 1,244 | 191 | chronyd |
| 1,236 | 245 | dbus-daemon (Sugar session) |
| 1,184 | 244 | dbus-launch |
| 1,172 | 224 | sh (login shell, SSH) |
| 1,088 | 913 | dropbear |
| 1,016 | 59 | syslogd |
| 1,000 | 221 | getty tty2 |
| 920 | 211 | crond (empty — zero crontabs) |
| 900 | 63 | klogd |
| 880 | 205 | avahi-daemon (chroot helper) |
| 856 | 1 | init |
| 800 | 216 | dropbear |

Plus kernel threads (not listed) and the SSH command's own `sh`/`ps`. Sugar shell
(jarabe) dominates at 62.5 MB of the 224 MB total; MemAvailable was 156 MB at idle.

## Questions for the architect (marked `[?]` in status; none block the rest)

- **Q1 — stock113 rc5 oddity:** runlevel 5 is `initdefault`, yet rc5.d carries K-links
  that STOP sshd, dnsmasq, netconsole, wpa_supplicant, mdmonitor, rdisc, network,
  ip6tables, iptables, netfs while S-links start NM, avahi, rsyslog, crond,
  olpc-configure, diskspacecheck/recover, ul-warning. How does stock 113 do Wi-Fi with
  wpa_supplicant killed at boot? (NM spawning/managing it another way, or stale links?)
  Recorded as-is; not resolved.
- **Q2 — v0.1's empty crond:** crond runs with zero crontabs (0.9 MB RSS). Disable it,
  or give it the jobs v0.1 will eventually want (log rotation, Journal backup)?
- **Q3 — dnsmasq in 113 but disabled by default (K50):** consistent with "hotspot is
  not a default feature"? Just recording the pattern.
- **Q4 — gconf vestige:** v0.1's S36gconf-schemas registers GConf schemas at boot but
  no gconfd runs. Remove in v0.2, or does something still read those schemas?
- **Q5 — 1311 time sync:** ntpdate.service ships but no enabled path was traced;
  v0.1's chronyd is synced and stronger. No action proposed.

## Summary of v0.1 gaps (all proposals — architect decides)

**[needed for v0.1]:** TLS client (only one; fix already building as v0.2 delta 3).
**[later]:** telepathy-gabble (B6), Journal backup (ds-backup analog), powerd/batti/
suspend policy, gnome-keyring, logrotate, fonts for localization, input-method
framework, polkit + non-root model, kbdshim/special keys, flash-full protection
(diskspacecheck analog), readahead/boot perf, firewall hardening, SSH posture.
**[never]:** olpc-update query daemon, dnsmasq, rdisc, netconsole, mdmonitor,
ul-warning, nautilus, plymouth, gnome-settings-daemon, olpc-configure, tmpfiles-clean
cron. **No gap:** NM, wpa_supplicant, avahi, salut, mission-control, upowerd, ALSA,
datastore indexing, copy-journal tools, chronyd (strongest), syslog, zram, DCON,
at-spi, Sugar session itself.

The honest headline: v0.1 is structurally complete for the six activities' core loop
and for networking/mesh/time/logging; nearly every gap is either localization, power,
secrets, or backup — all `[later]` candidates — plus the one hard requirement (TLS)
already in flight.