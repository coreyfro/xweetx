# READONLY-ROOT — D99: what writes to the system partition, and the route to an immutable root

**Status (Hermes, 2026-12-28, Instruction 44):** First-boot and per-boot write enumeration is
**complete** on a throwaway QEMU VM of the v0.1 image, with writers identified from the init
scripts. The empirical read-only remount, a real Wi-Fi join, the Write activity and the shutdown
capture are **planned follow-ups** (see *Remaining*). This is a design/analysis deliverable for
architect review (rule 12); the board row stays **open** — nothing here changes the image yet.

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
| S49sshkeys (`/root/.ssh/authorized_keys`) | **decide with architect** | dev-access key path; on a production card this is how operator keys arrive. If kept, bind-mount `/root/.ssh` |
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
S49sshkeys — architect to decide (production operator-key path vs dev-only)
```

That is **five bind mounts** plus a handful of tmpfs entries — no overlay, as D99 asks.

## Remaining (follow-up runs)

1. **Empirical read-only remount — the crux.** **Probed on the live VM (2026-12-28):**
   `mount -o remount,ro /` → `mount point is busy`, **exit 32**; `fuser -m /` lists ~50 PIDs holding
   root open (init plus every running service); root stayed rw. So root cannot be made read-only while
   the system is up. The clean test is therefore to **boot with root `ro`** (kernel cmdline `ro` instead
   of `rw`, or remount ro early in init before services start) and capture which boot services fail,
   with their log lines. Plan: a test image / kernel-cmdline variant, boot ro, run the writer phases,
   record failures.
2. **Wi-Fi join.** The VM has **no wireless hardware** (virtio-net is wired eth0), so a real join is
   not possible in QEMU. Characterised instead: saved connections land in
   `/etc/NetworkManager/system-connections/` (currently empty). A real join test needs the `.152` card
   or a Wi-Fi-emulated guest.
3. **Write activity.** Sugar Write's journal/data live on `/home` (Journal partition) by design, so
   Write should write little to root. Needs empirical confirmation: launch Write through the session,
   close it, `find -newer`.
4. **Shutdown.** `rcK` runs every `S??*` script's `stop` case in reverse (there are no `rc0.d`/`rc6.d`);
   state-save-on-stop is the candidate shutdown writer. Empirical capture needs a power-off and then
   inspecting `rootfs.img` with `debugfs` (no root needed) for files newer than a pre-shutdown marker.

## Evidence / reproduction

- VM work dir (smarty): `~/scratch/d99vm/` — `rootfs.img`, `console.log`, `known_hosts`, `qemu.pid`.
- Capture scripts (smarty): `~/scratch/d99vm/ga-explore.sh`, `ga-firstboot.sh`, `ga-verify.sh`,
  `ga-persist.sh`, `ga-roprobe.sh`, `secondboot.sh`. Core command:
  `find / -xdev -newer /D99-MARKER` over SSH (`-p 2291 root@127.0.0.1`, UserKnownHostsFile in the work dir).
- Built image untouched: `~/Build/Apps/buildroot/output/sdimage-v02chat-c3031f8f/` (source of the copies).
- Guest facts: BusyBox init (`/proc/1/comm` = `init`, `/etc/init.d/S*`); root `/dev/root` ext4 rw;
  guest clock correct UTC; second boot confirmed fresh (uptime 21 s) with `/D99-MARKER` intact.
