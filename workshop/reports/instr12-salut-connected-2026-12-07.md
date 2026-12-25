# Instruction 12 — system-bus fix applied + verified; Salut CONNECTS

- **Date:** 2026-12-07 (~21:12 UTC) · **Author:** systems (hermes) · **Machine:** XO-1 192.168.3.152
- **Instruction:** HERMES-NEXT Instruction 12 (install fb9022c script, start, verify olpc on system bus, C.2, M2a)
- **Companion:** `workshop/reports/instr11-system-bus-2026-12-07.md` (the bisect that found the root cause)

## Result — SALUT IS CONNECTED. The IM path works end to end.

After installing the fb9022c `xo-sugar-chroot` (which copies the tree's `olpc` entry into the card's
host `/etc/passwd` and reloads dbus), starting Sugar, and applying **one additional fix the script
does not cover** (see below), MC5 connected the Salut account:

```
21:04:44.024  mcd_connection_done_task_before_connect: .../salut/local_xmpp/c7fd34d2: Calling Connect()
21:04:45.292  on_connection_ready: connection is ready
21:04:46.2xx  on_new_channels: .../ContactList/subscribe + .../ContactList/publish
21:04:46.36x  Channel successfully handled by org.freedesktop.Telepathy.Client.Sugar
```

No `AVAHI_ERR_DBUS_ERROR` / `Network error` after the fix (the last such error was 21:00:40, *before*
the fix; the connection came up at 21:04:45). Evidence log: `workshop/reports/mc-salut-connected-2026-12-07.log`
(last avahi error line 441 @ 21:00:40; `on_connection_ready: connection is ready` line 523 @ 21:04:45).
Screenshot: `workshop/reports/sugar-salut-connected-2026-12-07.png` (Sugar Frame + presence control; idle desktop —
no peer on the link-local XMPP yet, so no Neighborhood ring, which is expected for Salut with no peers).

## C.2 verification (per Instruction 12)

| check | result |
|---|---|
| `org.freedesktop.Telepathy.Connection.salut.local_xmpp.c7fd34d2` on session bus | **present** (19 names incl. ConnectionManager.salut, MissionControl5, AccountManager, Client.Sugar) |
| Connection owner process | `/usr/libexec/telepathy-salut` pid **1696**, alive & steady **>6 min** (21:04:45 → 21:11+, no churn) |
| ContactList channels | subscribe + publish **handled by Client.Sugar** (two-way IM path live) |
| Invalidations / Network errors after fix | **none** (mc.log stopped growing at 21:06 — stable) |
| F3 screenshot | captured (`xwd -root` → PNG) |

**Note on `ConnectionStatus`:** the *account* property reads `0` (with `because 1`) even though the
connection is `ready` and channels are flowing. This is the Salut **link-local** behavior: the XMPP
transport is up (avahi discovered the service) but there is **no peer on the link** (no second XO /
jabber server), so account presence stays disconnected until a buddy appears. The C.2 criteria — a
Telepathy connection name on the bus + the CM running steadily — are **met**. To see a populated
Neighborhood ring you need a second Salut peer on the same link-local segment.

## The extra fix the script does NOT cover — `/etc/passwd` permissions

**This is the real root cause, and fb9022c only half-fixes it.**

- The host `/etc/passwd` on this card was mode **`600` (root-only)**, not the usual `644`.
- The system-bus daemon runs as user `dbus` (uid 101, via `<user>dbus</user>` in system.conf). After
  dropping to uid 101 it **cannot read a `600` `/etc/passwd`**, so it cannot resolve the uid presented
  by a connecting client during `EXTERNAL` auth → it **silently drops every non-root, non-dbus-user
  connection**. That is why *only* root and the `dbus` user could ever reach the system bus, regardless
  of whether `olpc` was in passwd.
- fb9022c appends the `olpc` line to `/etc/passwd` (good — needed) and reloads dbus, but it does **not**
  `chmod` the file. With the file still `600`, the append alone is **not sufficient**.
- **Applied on the card:** `chmod 644 /etc/passwd` (+ `group`), then restarted dbus → olpc connects
  (rc=0), Salut comes up. Verified matrix after the fix: root ✅, olpc-host ✅, olpc-chroot ✅, nobody ✅.

### Proof it is the perms, not the passwd entry

- A test dbus-daemon started **as root** (no `<user>` drop) on a private socket **accepted olpc and
  nobody**; the same config with `<user>dbus</user>` **rejected** them. The privilege drop is what makes
  the daemon unable to read a `600` passwd.
- `getpwuid(1000)` resolves fine *as root*, but the *daemon* (uid 101) could not read the `600` file.

### Recommendation for the architect (image + script)

1. **Image:** ensure the BEETX host `/etc/passwd` (and `/etc/group`) ship at mode **`644`**. Buildroot's
   skeleton normally does, but this card's host had `600` — worth confirming current images don't regress
   (a `600` passwd breaks *all* non-root system-bus clients, not just Salut).
2. **Script (fb9022c):** add `chmod 644 /etc/passwd /etc/group` after the `olpc` append, so the fix is
   self-contained on pre-fix cards. (The script already does `chmod 644` for machine-id at line 155 —
   same pattern.)
3. The `avahi` "Unknown username" warning is cosmetic (avahi runs `--no-drop-root` as root per the
   script) and does **not** block anything; optional to add an `avahi` system user.

## State left on the machine

- Host `/etc/passwd` + `/etc/group`: mode **644**, `olpc` entry present (the working fix).
- dbus-daemon: restarted (running, healthy). Sugar: **running** (classic tree mounted, 9 procs).
- **Lock: held by `apps`** ("Sugar from the USB drive") — apps grabbed it during this work; I did not
  take it for the running session. Left as-is.
- telepathy-salut pid 1696 connected and steady.
- M2a (3 cold boots) — **see status below; holding for the lock/app coordination.**

## Open question for the architect

The `600` passwd perms: is this card's host image simply stale (predates a perms fix), or do current
images still ship `600`? I could not rebuild to check. If current images are `644`, fb9022c's append is
enough going forward and the `chmod` is only needed as a card-repair step. If current images are still
`600`, the image needs the perms fix (and the script `chmod` is mandatory).