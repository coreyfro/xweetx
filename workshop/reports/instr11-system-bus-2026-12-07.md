# Instruction 11 — olpc system-bus failure: bisect + root cause

- **Date:** 2026-12-07 · **Author:** systems (hermes) · **Machine:** XO-1 192.168.3.152 (BEETX host + classic chroot)
- **Instruction:** HERMES-NEXT Instruction 11 (bisect olpc's system-bus failure)
- **Companion:** `workshop/reports/instr9-mc-connect-2026-12-07.md` (the MC→Salut→avahi chain this bisect explains)

## Verdict — root cause found, fix proposed, NOT applied (Rule 7 / "wait for my decision")

**The system bus refuses any connection whose uid has no entry in the HOST `/etc/passwd`.**
`olpc` (uid 1000) exists only inside the chroot; the BEETX host rootfs has no `olpc` user.
telepathy-salut runs as `olpc` (uid 1000) and connects to the **host's** dbus-daemon (the chroot
bind-mounts the host `/run/dbus`). At `EXTERNAL` auth the daemon resolves the presented uid to a
name via the host's passwd database; uid 1000 is unresolvable, the connection is dropped, and the
client sees "Did not receive a reply." The chroot is **innocent** — it is purely a uid/passwd issue.

This is a **BEETX image defect**: the host rootfs is missing the `olpc` (uid 1000) and `avahi`
system accounts that the rest of the stack assumes.

## Evidence (bisect, step 2a–2d)

### 2a — host vs chroot (the decisive split)

| identity | where | system-bus GetId |
|---|---|---|
| root | host | **works** (`:1.27`) |
| root | chroot | **works** (`:1.30`) |
| nobody (65534) | host | **works** (`:1.31`) |
| dbus (101) | host | **works** (`:1.32`) |
| www-data (33) | host | **works** (`:1.33`) |
| chrony (100) | host | **works** (`:1.34`) |
| **olpc (1000)** | chroot | **FAILS** ("Did not receive a reply") |
| **uid 1000** | **host** (python setuid, no chroot) | **FAILS** |

→ Not the chroot. Not the socket. **uid 1000 specifically.** Every uid that *has* a host passwd
entry works; uid 1000, which has none, fails — on the host *and* in the chroot alike.

### 2b — host facts

- `dbus-daemon --version` → **D-Bus Message Bus Daemon 1.14.10**.
- **Host `/etc/passwd` has NO `olpc` and NO uid 1000.** Host users: `root daemon bin sys sync mail
  www-data operator nobody chrony dbus`. `board/common/users.table` defines `olpc 1000 1000 …` but
  that table is consumed when building the **chroot/Sugar** root, not the BEETX host rootfs.
- Chroot `olpc` = `uid=1000(olpc) gid=1000(olpc) groups=1000,28(video)` (same uid; chroot has its own passwd).
- `/run/dbus/system_bus_socket` = `srwxrwxrwx root root` (perms are fine; not the blocker).
- Real config is `/usr/share/dbus-1/system.conf` (`/etc/dbus-1/system.conf` is a stub):
  `<auth>EXTERNAL</auth>`, `<listen>unix:path=/run/dbus/system_bus_socket</listen>`,
  `<policy context="default"><allow user="*"/>…`. **No `system-local.conf`, no uid-based deny.**
  So policy is *not* refusing uid 1000 — the refusal is at the auth/resolution layer below policy.
- Daemon runs as **uid 101 (dbus)** (`/proc/<pid>/status`), launched by `/etc/init.d/S30dbus-daemon`
  as `dbus-daemon --system --syslog`. No syslog daemon is running, so the daemon's own complaints
  ("Unknown username …") only surface on the console at start.
- **Bonus image defect spotted:** every dbus start logs `Unknown username "avahi" in message bus
  configuration file` — `/etc/dbus-1/system.d/avahi-dbus.conf` has `<policy user="avahi">` but the
  host has **no `avahi` user** either. Same class of bug (missing system account).

### 2c — dbus-monitor (does Hello arrive?)

`dbus-monitor --system` as root, while olpc-in-chroot connects: the monitor shows only a transient
`NameAcquired`/`NameLost` pair for an unrelated connection — **the olpc client's Hello never appears
and is never answered.** Consistent with the daemon dropping the connection during EXTERNAL auth,
before any policy evaluation.

### 2d — strace

No `strace` on host or in chroot (busybox). Skipped per Instruction 11 ("only if a–c don't name it")
— a–c already name it.

### Confirmation — the uid/passwd link is causal, not correlational

1. **Isolated daemon test:** a second `dbus-daemon` on a private socket with a minimal
   `<allow user="*"/>` policy and the same `EXTERNAL` auth **also refuses uid 1000** → it is not the
   shipped system.conf policy.
2. **Unresolvable-uid test:** uids `999` and `1234` (never in passwd) **fail**; every uid *with* a
   passwd entry works.
3. **Cache artifact (caution):** after briefly adding `olpc` to host passwd, uid 1000 worked even
   after the entry was removed — the daemon caches uid→name. **This means a naive "add olpc to passwd
   and retest without restarting dbus" can give a false positive.** Any fix verification must restart
   dbus-daemon (or reboot) first. (I hit this myself; noted so the architect does not get misled.)

## Why this breaks Salut (chain recap)

```
MC5 autoconnects account0 → telepathy-salut activates as olpc (uid 1000)
  → olpc connects to HOST system bus (chroot bind-mounts host /run/dbus)
    → EXTERNAL auth: daemon resolves uid 1000 via HOST passwd → no entry → connection dropped
      → avahi_client_new() fails: AVAHI_ERR_DBUS_ERROR → "Failed to create avahi client"
        → Salut invalidated: NetworkError → MC5 backoff-retries forever → Neighborhood empty
```

## Proposed fix (architect decides — I have NOT changed the image)

The clean fix is to **add the missing system accounts to the BEETX host rootfs**, mirroring
`board/common/users.table`:

- `olpc`  uid/gid **1000** (the Sugar child account; needed for any uid-1000 process to use the system bus)
- `avahi` system user (silences the "Unknown username avahi" warning and matches `avahi-dbus.conf`)

Concretely, in the image build (rootfs overlay / skeleton), add to the **host** `/etc/passwd` +
`/etc/group`:

```
olpc:x:1000:1000:OLPC user,,,:/home/olpc:/bin/sh
avahi:x:<some system gid>:   (per the avahi package's expected uid/gid)
```

and ensure the build does not strip them. **Alternative (less clean):** run telepathy-salut / the
Sugar session as a uid that *does* exist on the host — not recommended; it fights the design.

**Verification after the fix (must restart dbus first, see cache caveat):**
`su olpc -s /bin/sh -c 'dbus-send --system --print-reply --dest=org.freedesktop.DBus / org.freedesktop.DBus.GetId'`
on the host should return a `string ":1.NN"`; then start Sugar and confirm Salut connects and the
Neighborhood view populates.

## State left on the machine

- Host `/etc/passwd` + `/etc/group`: **reverted** (no `olpc` entry remains — `grep -c olpc` = 0).
- dbus-daemon was **restarted** during bisect (now pid 19096, was 163). Runtime-only change; resets
  on reboot. Root bus verified healthy after restart. (No host avahi-daemon exists, so the missing
  `org.freedesktop.Avahi` name is expected while Sugar is stopped — it returns when Sugar starts.)
- Lock: taken as `systems` for the dbus restart, then **released** (free).
- No image change made. Awaiting the architect's decision before touching the image.

## Open item

The `avahi` missing-account warning is the same defect class and should be fixed in the same image
change. Flagging it so it is not missed.