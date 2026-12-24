# D75b — saved-connection (no-psk) key dialog: NO REPRO. 0007 closes it at +111.4 s exactly like the never-joined case.

**Run:** cron-1200, 2026-12-21 ~12:35–12:45 PST. Card `.152` (xo1-sys), bootid `a068a090-4ff5-4606-a5bc-b499cbc01a9a`
— **unchanged across the whole run** (no reboot during the test). Kernel 6.18.68-olpcmodern, sugar3 0.122 +
patches 0001–0010 (0007 present; 0011/D74 verified ABSENT 2026-12-21 per A-182 §3), NetworkManager 1.52.1. Lock `cron-1200` (taken ~12:24, released ~12:46).
`SUGAR_LOGGER_LEVEL=debug` was already in the live jarabe env — no Sugar restart needed (same as D75).

## Verdict (per the D75b row, A-171 §2 / A-178 item 4)

| Question | Answer | Evidence |
|---|---|---|
| Does a saved profile with **no psk** still raise the key dialog? | **YES** — "Wireless Key Required … 'NETGEAR63_EXT'" | `dialog-*.png` (open at actual t+78/98/108/120) |
| GetSecrets shape? | **ONE call, T0+0.28 s, flags `uint32 5`** (= REQUEST_NEW \| ONLY_USER_SECRETS), carrying the saved `D75B-TEST` settings incl. `key-mgmt wpa-psk` and **no psk field** — flags **identical to D75's never-joined capture** | `sa.log`, `shell.log.tail` |
| Second GetSecrets while the dialog is open? | **NO** — sa.log flat at 14444 B for the whole window | `d75b-timeline.log` |
| Does 0007 fire and close the dialog? | **YES at T0+111.35 s** — `GetSecrets: no answer in 110 s, closing the key dialog` (D75 never-joined: +111.1 s) | `shell.log.tail` |
| Clean end state? | Device `disconnected` from ~T0+106–111 s (nmwatch 2-s polls), **stays disconnected through t+245** — no zombie active connection, no retry storm, no crash; bootid unchanged | `d75b-nmwatch-full.log`, `nm.txt` snapshots |
| Bug reproduced? | **NO REPRO** → no 0007 v2 needed. Saved-connection path behaves identically to the never-joined path D75 cleared. | this table |

Per the row: "otherwise report no repro and ask the owner what they clicked" → the ask is in
`workshop/reports/HERMES-STATUS.md` "For the owner" (A-182 correction: that failure was on a 199f048b card the owner wrote, in their second
XO-1 (.93) — the SAME image as .152; the open differences are the machine, the network
and what was clicked, so the ask stands as written).

## Setup

- Profile: `nmcli con add type wifi con-name D75B-TEST ssid "NETGEAR63_EXT" 802-11-wireless-security.key-mgmt
  wpa-psk connection.autoconnect no` — the stored `.nmconnection` has `[wifi-security] key-mgmt=wpa-psk` and
  **no `psk=` line at all** (verified by reading the file; nmcli displays `<hidden>`). **No password was ever
  typed or stored** (D75b row, verbatim rule).
- Target: NETGEAR63_EXT (WPA2, visible, never joined — same target as D75 for comparability).
- IBSS ad-hoc (`Sugar Ad-hoc Network 1`) disconnected for the test window (D75 lesson 4: IBSS association
  starves infra scans), reconnected afterwards.
- Mesh search filter set to the FULL SSID `NETGEAR63_EXT` → substring matching leaves exactly ONE bright disc
  (verified programmatically: meansat 144 vs 66–83 for all dimmed discs, and by eye).
- Watchers: card-side nmwatch (2-s polls → `d75b-nmwatch-full.log`) + `dbus-monitor --system` filtered to
  `path=/org/freedesktop/NetworkManager/SecretAgent` (→ `sa.log`). shell.log offset recorded pre-click
  (40068 B). Harness: `d75b-atomic.py` / `d75b-watch.py` (adapted from D75's `d75r2-*`), holdclick 150 ms.

## Timeline (T0 = Connect click, epoch 1797885466.098)

| Offset (s) | Event | Source |
|---|---|---|
| −2.2 | Disc (1003,323) clicked → palette titled **NETGEAR63_EXT** with **Connect + Forget** rows (the Forget row = saved-connection state, proof the profile was seen) | `palette-netgear63-ext-connect-forget.png` |
| +0.01 | `Activating existing connection for SSID …NETGEAR63_EXT` — **saved-profile path** (contrast D75/misfire: `Creating new connection`) | `shell.log.tail` |
| +0.13 | `Activated connection: …/ActiveConnection/694`; nmcli: `connecting (need authentication):D75B-TEST` | `shell.log.tail`, nmwatch |
| +0.28 | **GetSecrets** (serial 56154) from NM `:1.0` → agent `:1.4`: settings `id=D75B-TEST`, uuid `87e3e6c1-…`, ssid NETGEAR63_EXT, `key-mgmt wpa-psk`, no psk; trailing **`uint32 5`** flags | `sa.log` |
| ~+1…+110 | "Wireless Key Required" dialog open, empty field, nothing typed; device holds `connecting (need authentication)` | `dialog-*.png`, nmwatch |
| (window) | **No second GetSecrets** — sa.log flat | `d75b-timeline.log` |
| ~+106…+111 | device → `disconnected` (first nmwatch poll seeing it: epoch T0+111; previous poll T0+~107 still connecting) | `d75b-nmwatch-full.log` |
| **+111.35** | **`GetSecrets: no answer in 110 s, closing the key dialog`** — 0007 fires (D75: +111.1) | `shell.log.tail` |
| ≤+150 | dialog gone (frame at actual t+150 shows mesh only) | `closed-t150.png` |
| +245 | final frame: mesh, no dialog; device still `disconnected`; profiles dir back to the 4 Sugar originals + D75B-TEST (deleted in cleanup) | `final-t245.png` |

D75 vs D75b: GetSecrets flags identical (5), first-call latency 0.34 s vs 0.28 s, 0007 fire +111.1 s vs
+111.35 s, dialog closed either way, device released cleanly (D75: disconnected at +121 s after the close;
D75b: NM released at ~+106–111 s, within polls of the dialog close). Same behavior, same code path.

## Incident (disclosed): first click attempt hit the wrong network

The first atomic attempt's "brightest disc" pick landed on **NETGEAR63**, not NETGEAR63_EXT: the AP cache
churned between the verification capture and the click capture, and at click time the matching disc was not
the brightest saturated blob (best candidate meansat 83 = dimmed level). The misfire ran the NEVER-JOINED path
(`Creating new connection for SSID …NETGEAR63`, GetSecrets + SaveSecrets at +0.26/+0.27 s) and **also** proved
0007 on this boot: `GetSecrets: no answer in 110 s…` at +111.7 s (`d75b-nmwatch-full.log` pre-window entries,
`incident-misfire-netgear63-palette.png`). Cleanup: stray `NETGEAR63.nmconnection` deleted (+ `nmcli con
reload`, NM issued `DeleteSecrets` for it — visible in `sa.log`). Retarget used a **vision-verified palette
gate**: disc click → palette title read back (NETGEAR63_EXT + Connect/Forget) → only then Connect clicked.
Lesson for future mesh runs: the brightest-disc heuristic is not stable under AP-cache churn — verify the
palette title (or the Forget row) before clicking Connect.

## Evidence index (`workshop/reports/d75b-evidence-2026-12-21/`)

- `mesh-before-filter.png`, `mesh-filter-single-bright-disc.png` — filter validation (one bright disc).
- `palette-netgear63-ext-connect-forget.png` — palette title + Connect/Forget rows (saved-connection proof).
- `dialog-early-actual-t78.png`, `dialog-t95-actual-t98.png`, `dialog-t108.png`, `dialog-t112-actual-t120.png`
  — dialog open across the window (labels are milestone names; "actual" = true capture offset).
- `closed-t150.png`, `final-t245.png` — dialog gone, clean end state.
- `incident-misfire-netgear63-palette.png` — the wrong-network palette (disclosed incident).
- `sa.log` (all SecretAgent traffic incl. flags), `shell.log.tail` (the three decisive lines),
  `d75b-nmwatch-full.log` (2-s state polls, whole run), `d75b-timeline.log`, `d75b-atomic-out.txt`,
  `d75b-connect-click.txt`, harness `d75b-atomic.py` / `d75b-watch.py`.

## A-180 link-drop guard (applied retroactively — rule arrived mid-run)

A-180 §3 (pushed ~12:55 PST, after this run's window closed) requires counting "Link is Down" lines before
and after each timed leg and voiding any leg with a drop. Checked retroactively for this run:
**ZERO legs voided — the timed leg is valid.** Evidence: card syslog (`/var/lib/xo-log/messages*`) shows
**no link/carrier events at all between 20:30 and 20:50 UTC** (the run window was 20:37:46–20:42 UTC);
dmesg's `Link is Down` count is **still 579** — identical to the A-178 probe count taken ~30 min earlier —
and the last flap lines in dmesg are `[37156.8] Link is Down` / `[37158.9] Link is Up` ≈ 20:06 UTC, before
the run started. The ethernet link held through activation, the dialog, the 0007 fire and the whole window.

A-180 §4 (broker check at every card session start): the broker was restarted at 12:09 PST (this session) and
verified alive here — `tmux ls` shows `xoserial`, and a newline probe via `tools/xo_serial_client.py`
(grew the log 74→170 B, one NUL byte answered from the quiet console) proves client→broker→tty→card→log end
to end. Rule adopted for all future card sessions.

## Cleanup (card left as found)

D75B-TEST profile deleted (only the 4 original Sugar profiles remain) · `Sugar Ad-hoc Network 1` reconnected
(ActiveConnection/695) · watchers stopped (pids 10263/10264) · mesh filter left as typed (harmless), view back
to Home (F3) · lock released · bootid verified unchanged.