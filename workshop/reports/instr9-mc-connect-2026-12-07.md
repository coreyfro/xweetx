# Instruction 9 step 1–2 — MC connect diagnosis: why Salut/telepathy never connects

- **Date:** 2026-12-07 · **Author:** systems (hermes) · **Machine:** XO-1 192.168.3.152
- **Tree:** BEETX Buildroot 2026.02.3 chroot @ `/mnt/xosugar` (classic), Linux 6.18
- **Instruction:** HERMES-NEXT Instruction 10 → Instruction 9 steps 1–2 (`workshop/history/mailbox-systems.md`)
- **Evidence log:** `workshop/reports/mc-debug-2026-12-07.log` (665 lines — MC5 debug via the AccountManager.service wrapper)

## Verdict — the working hypothesis is overturned

Instruction 9's hypothesis was that MC5 never asks Salut for a connection because the
account is not Enabled/Valid. **That is not what happens.** MC5 *does* autoconnect the
salut account; it gets all the way to `Calling Connect()`, and the connection is then
torn down. The real blocker is one layer below Telepathy:

> **telepathy-salut cannot initialise its Avahi client because the `olpc` user cannot
> register a connection on the _system_ D-Bus.** `avahi_client_new()` returns
> `AVAHI_ERR_DBUS_ERROR` ("An unexpected D-Bus error occurred"), the Salut connection is
> invalidated as `NetworkError`, and MC5 retries forever on an exponential backoff.

The account itself is healthy and **the retained profile was not deleted or modified.**

## Evidence

### 1. The account is Enabled + Valid (not stale / not invalid)

`accounts.cfg` (retained profile, `/home/olpc/.mission-control/accounts/accounts.cfg`):

```
[salut/local_xmpp/account0]
manager=salut
protocol=local-xmpp
ConnectAutomatically=true
Enabled=true
param-jid=c7fd34d2…@jabber.sugarlabs.org
param-nickname=XO-tester
(param-first-name / param-last-name empty; NO password field — as Instruction 9 expected)
```

Live D-Bus (AccountManager on the session bus, queried as `olpc`):

- `ValidAccounts` = `[ /org/freedesktop/Telepathy/Account/salut/local_xmpp/account0 ]`
- `InvalidAccounts` = `[]` (empty)
- account0 `Properties.GetAll`: **Enabled=true · Valid=true · ConnectAutomatically=true**,
  RequestedPresence=(2,"available"), Parameters{jid, nickname, published-name} — **no password**.
- **But:** `ConnectionError = org.freedesktop.Telepathy.Error.NetworkError`,
  `ConnectionErrorDetails.debug-message = "Network error"`, `Connection = /` (no live
  connection object), `HasBeenOnline = false`, `CurrentPresence = offline`.
  (`ConnectionStatus` reads 2, which is inconsistent with those failure fields — stale or
  a query-time transient; the authoritative failure signal is `ConnectionError=NetworkError`.)

`/usr/share/telepathy/managers/salut.manager` exists (4651 bytes); the CM is activated on
every retry (session-bus log shows repeated `ConnectionManager.salut` activations by MC5).

### 2. MC5 *does* ask for the connection — the identifying log lines

| Line | Log (`workshop/reports/mc-debug-2026-12-07.log`) | One-line interpretation |
|---|---|---|
| 24 | `add_account: account salut/local_xmpp/account0 validity: 0` | account loads at startup |
| 32 | `mcd_account_would_like_to_connect: …/account0 not Valid` | briefly "not Valid" before the Salut CM is ready |
| **48** | **`_mcd_account_maybe_autoconnect: connecting account salut/local_xmpp/account0`** | **MC5 autoconnects — it *does* ask** |
| **88** | **`mcd_connection_done_task_before_connect: …/salut/local_xmpp/c7fd34d2: Calling Connect()`** | **MC5 calls Connect() on the Salut connection** |
| 90 | `mcd_connection_invalidated_cb: Proxy destroyed (Network error)!` | connection torn down immediately, NetworkError |
| **110** | **`connect_cb: tp_conn_connect failed: Unable to initialize the avahi client: Failed to create avahi client: An unexpected D-Bus error occurred`** | **the failure: Salut's Avahi client cannot be created (D-Bus error)** |
| 106/222/293/364/435/506/… | `Preparing for reconnection in 3 / 9 / 27 / 81 / 243 / 729 / 1800 / 1800 seconds` | exponential backoff, retries forever (8 avahi failures in this log) |
| 129 | `mcd_account_would_like_to_connect: gabble/jabber/… not Enabled` | a *different* (gabble) account is disabled — irrelevant to Salut |

### 3. Root cause — `olpc` cannot register on the system D-Bus

avahi-daemon is **healthy**: `org.freedesktop.Avahi` is present on the system bus, syslog
shows `Server startup complete. Host name is xo.local`, the D-Bus policy is
`<policy context="default"><allow send_destination="org.freedesktop.Avahi"/>` (anyone may
call it), and the socket is `srwxrwxrwx`. Yet, inside the chroot:

```
olpc: dbus-send --system …ListNames                 → "Failed to open connection to 'system'
                                                        message bus: Did not receive a reply"
olpc: dbus-send --bus=unix:path=/run/dbus/system_bus_socket …ListNames
                                                     → "Failed to register on connection …:
                                                        Did not receive a reply"
root: same socket, same command                     → works (returns the name list)
olpc: session bus (all account queries above)       → works
```

So the failure is **system-bus-specific and user-specific**: `olpc` cannot complete the
D-Bus connection handshake on the *system* bus (reproducible; not an address-resolution
issue — an explicit `--bus=` path fails identically), while `root` can, and `olpc` can use
the *session* bus fine. telepathy-salut is activated on olpc's session bus (so it runs as
`olpc`) and its Avahi client needs the *system* bus → registration fails →
`avahi_client_new` → `AVAHI_ERR_DBUS_ERROR`.

### 4. Source trace (how the error becomes that message)

- `telepathy-salut-0.8.1/src/connection.c:3803` `salut_connection_start_connecting` →
  `salut_discovery_client_start()` fails → wrapped at `:3816` as
  `"Unable to initialize the avahi client: %s"`.
- `src/avahi-discovery-client.c:244` `salut_avahi_discovery_client_start` →
  `ga_client_new(GA_CLIENT_FLAG_NO_FAIL)` + `ga_client_start()` (avahi-gobject).
- `avahi-0.8/avahi-gobject/ga-client.c:247-253` `ga_client_start_in_context` →
  `avahi_client_new()` fails → `"Failed to create avahi client: %s"`.
- `avahi-0.8/avahi-common/error.c:55` `AVAHI_ERR_DBUS_ERROR = -22` =
  `"An unexpected D-Bus error occurred"`.

## Root-cause chain

```
olpc cannot register on the SYSTEM D-Bus (handshake gets no reply; root can; session bus is fine)
  → telepathy-salut (runs as olpc) avahi_client_new() fails: AVAHI_ERR_DBUS_ERROR
    → "Failed to create avahi client" → Salut connection invalidated: NetworkError
      → MC5 retries on backoff (3s … 1800s cap) forever
        → Salut/Neighborhood never comes up (empty view)
```

## What this is *not*

- **Not** a stale / invalid / disabled account — account0 is Enabled+Valid+ConnectAutomatically and MC5 autoconnects it.
- **Not** a missing password or bad params — jid/nickname present, no password required, params valid.
- **Not** a missing Salut manager — `salut.manager` exists and the CM is activated on every retry.
- **Not** a dead avahi-daemon — it runs and is registered on the system bus.

## Changes made (all tree-only, reset on next `xo-sugar-chroot load`)

- `org.freedesktop.Telepathy.AccountManager.service` Exec wrapped → `/tmp/mc5-debug`
  (sets `MC_DEBUG=1 MC_LOGFILE=/tmp/mc.log G_MESSAGES_DEBUG=all`; backup at `.orig`).
  Note: Instruction 9 named `MissionControl5.service`, but that Exec runs `mc-wait-for-name`;
  the MC5 *daemon* is exec'd by `AccountManager.service`, so that is the file that carries the
  env (Instruction 10 confirms: "AccountManager activation file … the name MC5 is activated by").
- `/tmp/mc5-debug`, `/tmp/mc.log`, `/tmp/mc-stderr.log`, `/tmp/mcquery.sh` (diagnostic only).
- **The retained `/home/olpc` profile was not touched.**

## Open question for the architect — fix direction is yours (Rule 12: not acting unilaterally)

The mechanism is pinned to: *why can `olpc` not complete a D-Bus connection registration on
the **system** bus when `system.conf` has `<allow user="*"/>` + `<auth>EXTERNAL</auth>`, while
`root` can?* Ruled out: address resolution, socket perms (777), policy override (no
`system-local.conf`), avahi-daemon health. Candidates worth a look (your call):

1. EXTERNAL/SASL auth subtlety for UID 1000 on the system bus in this chroot — strace the
   connection and/or raise dbus-daemon log level to see where the handshake stalls.
2. Whether the host system-bus daemon (pid 163) mishandles in-chroot connections from non-root UIDs.
3. A BEETX image D-Bus config issue (policy fragment, auth mechanism, or machine-id/credential
   handling) that affects non-root system-bus clients.

If `olpc`'s system-bus registration is fixed, Salut/Avahi should initialise and the connection
should proceed — that is a hypothesis about the fix, **not** a tested one. Awaiting your decision
before changing anything.