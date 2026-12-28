# READONLY-ROOT — D99: what writes to the system partition, and the route to an immutable root

**Status (Hermes, 2026-12-28, Instruction 44):** First-boot and per-boot write enumeration is
**complete**, and the **empirical read-only boot test is now done** (see *Boot-ro empirical test*):
the image's own `/etc/inittab` forces root r/w at boot (`::sysinit:/bin/mount -o remount,rw /`),
which is the single blocker; with that one line commented out **in a throwaway copy**, the whole
system — session, first-boot wizard, Write incl. journal save, clean shutdown — runs on a read-only
root with **zero writes to the root disk** (sha256 identical before/after). The architect has now
ruled (A-344, 2026-12-28 — see *Architect decisions*): five design points decided, boot-ro method
confirmed. Remaining: a real Wi-Fi join (needs `.152` or a Wi-Fi-emulated guest) and implementation
of the decided layout. The board row stays **open** — nothing here changes the image yet.

**Task (D99, owner 2026-12-24: "explore an immutable system"):** list every file on the root (not
`/home`) that changes over first boot, second boot, joining Wi-Fi, using and closing Write, and
Shutdown; then remount the root read-only and record what fails, with the log line. For each writer
choose: stop it, move it to tmpfs, or bind-mount a named folder under `/home/.system` into place.
Prefer a few bind mounts to an overlay. Persist by default: Wi-Fi networks, SSH host keys, the clock
file, a root password the owner has changed. Output: this file, one table per phase.

## Method

- **VM:** `tools/d74-vm-harness.sh up --port 2291 --work ~/scratch/d99vm` on smarty, sourced from
  `sdimage-v02chat-c3031f8f` (the v0.1 released artifact), as a **throwaway sparse copy** — the built
  image is never touched. Guest: kernel `6.18.68-olpcmodern`, TCG, 256 MB, `-cpu pentium2`.
- **Why `find -newer` is clean here:** the harness copies the *ext4 image file* (block level), so the
  in-image file mtimes survive. Build files keep their **Dec 24** build mtime; anything written at
  boot gets a **Dec 28** boot mtime. The two are far apart, so mtime separates them cleanly.
- **Capture:** `find / -xdev -newer <marker>`. `-xdev` keeps to the root filesystem — it skips `/home`
  (vdc), `/boot` (vdb) and the tmpfs/proc/sysfs/devtmpfs mounts.
- **Second boot (the clean per-boot list):** place `/D99-MARKER`, `sync; reboot` (same QEMU process —
  the harness runs without `-no-reboot`), wait for SSH, then `find -newer /D99-MARKER`. The marker
  survives the reboot because it lives on the rootfs.
- **First boot:** the VM's first boot after the copy. One-time artifacts were confirmed by direct
  inspection (they pre-date the marker, so the second-boot find cannot show them).
- **Writers** were named by reading the `/etc/init.d/S*` script that owns each path.

## Guest filesystem layout

| Mount | Device | Fstype | Opts | Note |
|---|---|---|---|---|
| `/` | `/dev/root` (vda) | ext4 | rw,relatime | **the system partition — this audit's subject** |
| `/boot` | vdb | vfat | rw | separate; kernel A/B slots (`xo-kernel`) |
| `/home` | vdc | ext4 | rw | Journal + user data — out of scope |
| `/tmp` | tmpfs | | rw | RAM |
| `/run` | tmpfs | | rw | RAM |
| `/dev/shm` | tmpfs | | rw | RAM |
| `/dev` `/proc` `/sys` | devtmpfs/proc/sysfs | | rw | kernel |

`/tmp` and `/run` are **already tmpfs** (RAM) — immutability-friendly. The `find` output lists
`/dev /proc /run /sys /tmp` only because their mount-point directory inodes on root were touched at
boot; their *contents* live in RAM/kernel, **not** on the root disk, so they are not root writers.

## Per-boot writers (every boot — clean list from the second-boot marker capture)

| Path | Writer (init script) | Note |
|---|---|---|
| `/root/.ssh/authorized_keys` | **S49sshkeys** | `tr -d '\r' < /boot/sshkeys.pub > …` each boot; removed if the card file is absent |
| `/usr/share/X11/xkb/compiled` | Xorg via **S40xorg** | XKB keymaps recompiled/touched each boot |
| `/var/lib/NetworkManager/NetworkManager.state` | **S45NetworkManager** | radio/state |
| `/var/lib/NetworkManager/internal-*-eth0.lease` | S45 (dhclient) | DHCP lease |
| `/var/lib/NetworkManager/seen-bssids` | S45 | BSSIDs seen |
| `/var/lib/NetworkManager/timestamps` | S45 | |
| `/var/lib/chrony/drift` | **S49chronyd** | **the clock file** — frequency offset, rewritten each boot |
| `/var/lib/seedrng/seed.credit` | **S01seedrng** | first boot wrote `seed.no-credit`; later boots write `seed.credit` |
| `/var/lib/xo-log/messages` | xo-log | log |

## First-boot one-time artifacts (confirmed by inspection; pre-date the marker)

| Path | Writer | Note |
|---|---|---|
| `/etc/dropbear/dropbear_{rsa,ecdsa,ed25519}_host_key` | dropbear first-boot keygen | **SSH host keys** — generated once |
| `/var/lib/dbus/machine-id` | dbus via **S30dbus-daemon** | machine identity — created once (no `/etc/machine-id`) |
| `/var/lib/seedrng/seed.no-credit` | S01seedrng (`--skip-credit`) | first-boot RNG seed |

*Capture caveat, for honesty:* the first-boot broad sweep (`find -newer /etc/passwd`) also listed the
`7.4.0-olpcmodern-k74` module tree — those are **build artifacts** (mtime Dec 24 09:21, one minute
newer than the reference), not boot writes, and are excluded. The marker-based second-boot capture is
the reliable per-boot list; the one-time artifacts above were confirmed by direct `ls`/`cat`.

## D99's four "persist by default" items, mapped to real paths

| D99 item | Current location | On root? | Immutability plan |
|---|---|---|---|
| Wi-Fi networks | `/etc/NetworkManager/system-connections/` (exists, **empty** on this VM; `nmcli`/`nmtui` present) | yes | bind-mount from `/home/.system/nm-connections` |
| SSH host keys | `/etc/dropbear/dropbear_*_host_key` | yes | bind-mount `/etc/dropbear` from `/home/.system/dropbear` |
| Clock file | `/var/lib/chrony/drift` | yes | bind-mount `/var/lib/chrony` from `/home/.system/chrony` (keeps fast clock sync) |
| Owner-changed root password | `/etc/shadow` (written by `passwd`) | yes | bind-mount `/etc/shadow`+`/etc/passwd` from `/home/.system`, or keep `/etc` rw for just these two |
| *(machine identity)* | `/var/lib/dbus/machine-id` | yes | bind-mount from `/home/.system/dbus` (or regenerate — but DBus identity then changes) |
| *(RNG seed)* | `/var/lib/seedrng/` | yes | tmpfs — `seedrng --skip-credit` already exists "if you plan to replicate this filesystem image" |

## Per-writer recommendation (stop / tmpfs / bind-mount)

| Writer / path | Call | Why |
|---|---|---|
| dropbear host keys (`/etc/dropbear`) | **bind-mount** `/home/.system/dropbear` | must persist; otherwise re-keygen every boot |
| dbus machine-id (`/var/lib/dbus`) | **bind-mount** `/home/.system/dbus` | identity should persist |
| chrony drift (`/var/lib/chrony`) | **bind-mount** `/home/.system/chrony` | the clock file; persist for fast sync |
| NM saved connections (`…/system-connections`) | **bind-mount** `/home/.system/nm-connections` | Wi-Fi networks persist |
| NM runtime state (`/var/lib/NetworkManager`) | **tmpfs** | leases/state are per-boot; saved conns live in system-connections |
| seedrng (`/var/lib/seedrng`) | **tmpfs** | RNG seed need not persist; `--skip-credit` is designed for image replication |
| S49sshkeys (`/root/.ssh/authorized_keys`) | **tmpfs — A-344 §2d** | decided: S49sshkeys fills it from the card at every boot; nothing to persist on root |
| XKB compiled (`/usr/share/X11/xkb/compiled`) | **tmpfs** | recompiled each boot anyway; nothing to persist |
| xo-log (`/var/lib/xo-log`), `/var/log/*` | **tmpfs** (or log to `/home`) | logs |
| S03xo-kernel (`xo-kernel tidy/guard`) | leave | writes `/boot` (separate partition), not root |
| Sugar session / Journal (`/home/olpc`) | leave | already on `/home`; session pidfile is on tmpfs (`/var/run`) |

## Proposed read-only layout (a few bind mounts, no overlay — per D99's preference)

Boot with root **read-only**; before services start, bind these persistent folders from
`/home/.system` into place, and make the rest tmpfs:

```
# persistent (bind-mount from /home/.system)
/home/.system/dropbear        -> /etc/dropbear                       # SSH host keys
/home/.system/dbus            -> /var/lib/dbus                       # machine-id
/home/.system/chrony          -> /var/lib/chrony                     # clock drift
/home/.system/nm-connections  -> /etc/NetworkManager/system-connections  # Wi-Fi
/home/.system/etc-auth        -> /etc/shadow, /etc/passwd            # owner-changed password  [or keep /etc rw for these two]

# ephemeral (tmpfs, wiped at boot, no root writes)
tmpfs -> /var/lib/NetworkManager        # runtime state
tmpfs -> /var/lib/seedrng               # RNG seed
tmpfs -> /usr/share/X11/xkb/compiled
tmpfs -> /var/log  /var/lib/xo-log

# gate
S49sshkeys — tmpfs per A-344 §2d (S49sshkeys fills it from the card at every boot)
# and FIRST of all: remove or gate /etc/inittab line 18 (::sysinit:/bin/mount -o remount,rw /)
# — proven 2026-12-28 to be what flips root back to r/w after the kernel mounted it ro
```

That is **five bind mounts** plus a handful of tmpfs entries — no overlay, as D99 asks.

## Architect decisions (A-344, 2026-12-28) — these rule; they amend the proposal above

- a. **`/etc/shadow`: symlink into `/home/.system/auth/` — NOT a bind mount.** BusyBox `passwd`
  writes `shadow+` beside the file and renames it over the old one; a rename onto a bind-mounted
  file fails (EBUSY), but busybox follows a symlink first (`libbb/update_passwd.c`). Only shadow —
  not `/etc/passwd` (so the proposal's line for the pair is superseded). Prove it when
  implemented: change the password, reboot, log in. Open question to answer there: what happens to
  root's login when `/home` fails to mount?
- b. **seedrng: keep — state in `/home/.system`** (supersedes the tmpfs line above). A seed lost
  at every boot does nothing; carrying it over is its whole purpose. This also explains the ro-boot
  `seed.credit` failure: it wanted to update its credit file on the ro root.
- c. **`/var/lib/NetworkManager`: keep** (supersedes the tmpfs line above). `timestamps` decide
  which known Wi-Fi is tried first; `secret_key` keeps addresses stable.
- d. **`/root/.ssh`: tmpfs.** S49sshkeys fills it from the card at every boot anyway — closes the
  table's "decide with architect" row.
- e. **xo-log: keep, with a size limit** (the .152 network loss was just diagnosed from exactly
  this log); **`/var/log` itself: tmpfs** (half of the proposal's line 124 stands, the other half
  is reversed).
- **Method confirmed (§3):** "Busy" on a live remount is normal; the real test is booting a copy
  with `ro` on the kernel line and the inittab remount line taken out — which is what the *Boot-ro
  empirical test* below did, before this note arrived. **Still to check on a ro boot:**
  S01growhome's marker, `/etc/resolv.conf` (after a network change), `/etc/localtime` (after a
  time-zone change in the settings), and the sound state at shutdown.

## Boot-ro empirical test (2026-12-28 — the crux, done)

Method: throwaway sparse copy of the v0.1 rootfs in `~/scratch/d99vm-ro/` on smarty, booted with a
standalone QEMU line (`~/d99ro-launch.sh`, repaired QEMU, TCG, port 2292) using
`-append "console=ttyS0,115200 root=/dev/vda ro rootwait loglevel=4"` — the harness has no
cmdline knob (hardcoded `rw`). Full evidence: `workshop/reports/d99-ro-evidence-20261228/`
(`RESULTS.md`, `console-ro-boot.log`, shots).

**Finding 1 — the `ro` cmdline alone does not stick.** The kernel honours it
(`VFS: Mounted root (ext4 filesystem) readonly on device 254:0`, dmesg t≈0.80 s) — but
**`/etc/inittab` line 18, `::sysinit:/bin/mount -o remount,rw /`, remounts root r/w at t≈0.92 s**
(`EXT4-fs (vda): re-mounted … r/w.`), and `touch /` then succeeds. The image's own init is the
single blocker to an immutable root; any ro design must remove or gate that line first.
(`/etc/fstab`'s `/dev/root … rw,noauto` entry is inert — `noauto` — and nothing else in
`/etc/init.d/`, `board/` or profiles remounts.)

**Finding 2 — with that one line commented out (in the throwaway copy only; image untouched), the
whole system runs on a truly ro root.** `mount` shows `/dev/vda on / type ext4 (ro,relatime)` for
the entire session; `touch`/`mkdir` on `/` → `Read-only file system` (rc=1). What failed, verbatim
(from `console-ro-boot.log`):

| Phase | Failure (log line) | Writer | Impact |
|---|---|---|---|
| boot | `seedrng: can't remove file 'seed.credit': Read-only file system` (first console line; repeats at shutdown) | S01seedrng | none visible — boot continues |
| boot | `chmod: /root/.ssh: Read-only file system` + `S49sshkeys: line 15: can't create /root/.ssh/authorized_keys: Read-only file system` | S49sshkeys | **script still prints `sshkeys: 2 key(s) installed`** — misleading success; SSH worked only because authorized_keys from an earlier rw boot was already on disk. On a fresh immutable image, `/boot/sshkeys.pub` key injection would silently fail |
| boot | `dhcp4 (eth0): error saving lease to /var/lib/NetworkManager/internal-…-eth0.lease: Failed to create file` | S45NetworkManager | none — network reached `CONNECTED_GLOBAL`; lease just not persisted |
| boot | `avahi-daemon: Failed to open /etc/resolv.conf: Invalid argument` | avahi | transient — resolv.conf is a symlink into /run (tmpfs, writable); avahi completed (`Server startup complete. Host name is xo.local`) |
| boot | `/var/lib/xo-log/messages` not updated; `/var/log` unwritable | xo-log, syslogd | silent — logs via console/klogd relay only, nothing persisted |
| shutdown | same seedrng line (rcK stop case) | S01seedrng | none — rcK completed, `Stopping Xorg/network/dbus/udevd/klogd/syslogd: OK`, guest halted cleanly |

What **worked** on the ro root: full boot to a graphical session (`Starting Xorg: OK`,
`xweetx-session: X answered on :0`, jarabe.main + dbus session bus up); the **first-boot wizard
completed** (its settings live on `/home`); **Write ran end-to-end** — launched through Frame
search (`xwaitwin` FOUND `org.laptop.AbiWordActivity`), document rendered, text typed, closed, and
**the Journal datastore saved the object to `/home`**
(`~/.sugar/default/datastore/21/21b31a69-…/data`, 2438 B + metadata/preview); AbiWord's profile went
to `~/.config/abiword` (`/home`).

**Finding 3 — zero writes to the root disk across the whole session.** `sha256sum rootfs.img`
identical before shutdown and after the full ro session (boot + wizard + Write + journal save +
shutdown): `42704047002568b6…b551a9`. `/boot` (vdb) and `/home` (vdc) are separate images and were
written, as designed.

**Conclusion:** the current image is *one inittab line away* from a working immutable root: every
root writer either already has a writable home (`/home`, tmpfs) or fails harmlessly. The design
above (bind mounts + tmpfs) plus removing/gating the inittab remount line is the whole change set;
no overlay needed. The S49sshkeys misleading-success line and the seedrng noise are the two
cosmetic fixes worth bundling.

## Remaining (follow-up runs)

1. ~~**Empirical read-only remount — the crux.**~~ **DONE 2026-12-28** — see *Boot-ro empirical
   test*. Live-remount variant stays impossible (`mount -o remount,ro /` → EBUSY, ~50 PIDs hold
   root); boot-ro is the viable path and is now proven.
2. **Wi-Fi join.** The VM has **no wireless hardware** (virtio-net is wired eth0), so a real join is
   not possible in QEMU. Characterised instead: saved connections land in
   `/etc/NetworkManager/system-connections/` (currently empty). A real join test needs the `.152` card
   or a Wi-Fi-emulated guest. *(.152 is back since 12-28 ~08:40 PST — A-343; K44 runs on it.)*
3. ~~**Write activity.**~~ **DONE 2026-12-28** — Write launched, typed into, closed on the ro root;
   Journal datastore saved the object to `/home`; zero root writes (sha256 proof above).
4. ~~**Shutdown.**~~ **DONE 2026-12-28** — rcK captured on the ro root (only the seedrng line fails);
   rootfs.img sha256 identical across the whole session, so no `debugfs` post-check is needed.

## Evidence / reproduction

- **Boot-ro test (2026-12-28):** `workshop/reports/d99-ro-evidence-20261228/` — `RESULTS.md`
  (evidence index), `console-ro-boot.log` (full ro session: boot → wizard → Write → shutdown),
  `console-rw-remount-boot-PARTIAL.log` (the rw-remount boot, partial — dmesg lines are in
  RESULTS.md §1), `shots/*.png` (wizard, Frame, Write open/typed, post-close). Smarty side:
  `~/scratch/d99vm-ro/` (disks, console.log, shots), `~/d99ro-launch.sh` (the ro launcher).
- VM work dir (smarty): `~/scratch/d99vm/` — `rootfs.img`, `console.log`, `known_hosts`, `qemu.pid`.
- Capture scripts (smarty): `~/scratch/d99vm/ga-explore.sh`, `ga-firstboot.sh`, `ga-verify.sh`,
  `ga-persist.sh`, `ga-roprobe.sh`, `secondboot.sh`. Core command:
  `find / -xdev -newer /D99-MARKER` over SSH (`-p 2291 root@127.0.0.1`, UserKnownHostsFile in the work dir).
- Built image untouched: `~/Build/Apps/buildroot/output/sdimage-v02chat-c3031f8f/` (source of the copies).
- Guest facts: BusyBox init (`/proc/1/comm` = `init`, `/etc/init.d/S*`); root `/dev/root` ext4 rw;
  guest clock correct UTC; second boot confirmed fresh (uptime 21 s) with `/D99-MARKER` intact.
