# K11 smoke test — O1 card `adeb4552…` · Key Dialog ceremony (D13 hardware proof) + row results

Run: cron-2130 (2026-12-15 ~21:30–23:10 PST), continuing cron-2030's TB-paste row.
Card: `adeb4552…` (N4 final candidate), boot_id `8ec54dd0-d593-4ca6-95ab-fc332c600170` — **unchanged the whole run** (same boot as K10/K11; no preemption, rule 8 identity re-checked before the first writing command).
Stack: Sugar 0.122 + repo patches, pyc-only installs; NM 1.52.1 on card.
Evidence dir: `workshop/reports/k11-d13-captures-2026-12-15/` (6 fb PNGs + `ceremony-timeline.log`).

## Row results

| Row | Verdict | Evidence |
|---|---|---|
| Nine activities launch/save | PASS (carried) | K10 9/9 on this same card **and same boot** (boot_id identical); no regressions observed during ceremony work |
| TB paste | PASS | cron-2030, commit `f98c4c5`: clipboard-served `card-01.tb` pasted into TurtleBlocks, entry `81ae9dd5` updated in place 8196→8389 B |
| nmcli/nmtui present | PASS | `/usr/bin/nmcli` + `/usr/bin/nmtui` on card (verified this run) |
| **Key Dialog closes after 120 s** (D13 hardware proof) | **FAIL — root cause below** | attempts 1–2: zombie dialogs, `fb-att1-dialog.png` / `fb-att1-after.png` / `fb-pre2.png`; sa.log shows GetSecrets with **no CancelGetSecrets ever sent** |
| Join succeeds with psk supplied in-window | PASS | attempt 3: 30→60→50→70→100 ACTIVATED, DHCP `10.42.0.209`, station `00:17:c4:0d:43:29` at robot-ap; `fb-a3-final.png` = clean Neighborhood, no dialog |
| Terminal | **FAIL (per A-78 ruling)** | fix named: `0002-terminal-use-ConfigParser-read_file-instead-of-readfp.patch`; re-test = **K14 on the N14 card** (`c9d9e021…`), not K11 |
| Tap device mode + Tapping property | RECORDED (A-71: no feel judgment) | `hgpk_mode` = **GlideSensor**; `libinput Tapping Enabled (249): 1`, `Tapping Drag Enabled: 1`, `Device Enabled: 1` |

## Key Dialog ceremony — what happened (times PST; full log in evidence dir)

Setup per A-64/A-26: robot-ap UP on Pi (`xweetx-test`, ch6, WPA2); throwaway psk in the Pi keyfile only (piped keyfile→ssh→stdin, **never argv/transcript/repo**; "psk received: 16 chars" count-only); watchers: `dbus-monitor` SecretAgent (sa.log, umask 077) + nmwatch2 state poll; A-14 revert fuse armed; stand-down marker present.

- **~21:52** — top-right button click (1120,30) opened the Journal display-mode menu (not frame nav); Escape; source dig (`zoomtoolbar.py` → neighborhood view) instead of guessing.
- **21:56:05** — filter typed `xweetx` + `key minus` + `test` (`-` has no keysym: `XStringToKeysym("-")=0`, `minus`=45). Red-pixel scan: **0 red** — disc never brightened.
- **~21:57** — NM ground truth: `nmcli dev wifi rescan` + list → `xweetx-test` 100% ch6 WPA2 visible; Sugar's mesh was stale (**stale-filter pitfall recurred** — disc invisible until the filter is re-typed). Re-typed filter → disc appeared.
- **21:59–22:11** — first disc interactions (hold-click (762,150) @21:59:07 etc.) did not start a connect; worked through UI state until the trigger fired.
- **Attempt 1 (22:11:54) — D13 proof: FAIL.** nmwatch: 100→110→60 "connecting (need authentication)". Dialog "Wireless Key Required" up, empty field (`fb-att1-dialog.png` +25 s). Touch nothing: still up at +140 s (`fb-att1-after.png`) and **+7 min later** (`fb-pre2.png`, 22:21). NM's 120 s GetSecrets timeout fired 22:13:55 (60→30) — **dialog never closed**. sa.log: GetSecrets received; CancelGetSecrets never. Closed manually with XTEST Escape (`xfocus.py` segfaults on the card's python3.14).
- **22:18–22:20 — root cause found in NM 1.52.1 source** (smarty `/tmp/nmsrc`): see below.
- **22:23–22:26** — card SSH transient resets on ~10 KB commands (5.3 KB fine — size-correlated; gzip+b64 3.7 KB push works); sa.log shows agent-name churn (NameLost/NameAcquired :1.32, 22:23:43).
- **Attempt 2 (22:27:24) — typing-mechanics failure.** Driver `k11-join2.py`: disc (801,761), connect (888,845), dialog blob (456,144,756,360), field (609,239), OK (702,344); "typed 16 chars", OK clicked +9.2 s. Result: stuck "connecting (need authentication)" 70+ s, no station at the AP, no IP. Diagnosis: sa.log shows SaveSecrets + GetSecrets **with no method return**; saved profile **psk count = 0** → the typed characters never reached the field. Its own 120 s window expired ~22:29:25 → second zombie.
- **Attempt 3 (~22:33–22:38) — PASS.** Fresh dialog (`fb-a3-dialog-empty.png`: empty field), psk typed via the same stdin pipe — this time it landed; OK clicked well inside the window. Join completed: 30→60→50→70→100 ACTIVATED, DHCP `10.42.0.209`, station `00:17:c4:0d:43:29` visible at robot-ap. `fb-a3-15s.png` / `fb-a3-final.png` (vision-confirmed 22:38): clean Neighborhood view, **no dialog**, filter pill reads `xweetx-test`. On success the dialog closes through the normal flow — D13's failure mode is specific to the **timeout** path.

## Root cause — why the dialog never closes on the 120 s timeout (NM 1.52.1)

All citations from NetworkManager-1.52.1 source:

1. `nm_secret_agent_get_secrets()` (nm-secret-agent.c:390) issues the D-Bus GetSecrets call with timeout **120000 ms** (:432).
2. When it times out, the agent-manager callback (nm-agent-manager.c, ~:913–940) runs `req->current_call_id = NULL;` **first**, and then in the error branch — `/* Tell the failed agent we're no longer interested. */` — calls `nm_secret_agent_cancel_call(req->current, req->current_call_id)` i.e. passing the just-cleared **NULL**.
3. `nm_secret_agent_cancel_call()` (nm-secret-agent.c ~:477–527): "@call_id: … May be %NULL for convenience, **in which case it does nothing**" → `if (!call_id) return;`. The `CancelGetSecrets` send path is therefore **dead code in the hung/timed-out-agent scenario**.
4. Net effect: NM never tells jarabe to give up → D13's `connect_cancel` handler (verified in image: `network.pyc` CancelGetSecrets ×3, `keydialog.pyc` connect_cancel ×1) **cannot fire** → zombie dialog. **The patch is correct per spec; the test's premise was falsified by NM's own bug** (the comment shows the intent to cancel; passing the cleared field looks unintentional — the saved call_id should have been passed).
5. `maybe_remove_agent_on_error()`: removes the agent only on `CLOSED` / `DISCONNECTED` / `NAME_HAS_NO_OWNER` — a **timeout does not blacklist** jarabe, which is why attempt 3 could still reach the SecretAgent after two zombies.

## Recommendations (architect decision point)

1. **Jarabe-side self-timeout on KeyDialog** (preferred): close the dialog at ~125 s and reply error/cancel — independent of NM behaviour; makes D13 effective on this stack. Small sugar3 patch.
2. Alternatively/additionally: close on the connection-failure signal (NM StateChangeNotification → failure/disconnect for the pending device) — covers other abandonment paths too.
3. Optionally report upstream to NM: the timeout path's `cancel_call(NULL)` no-op looks unintended.
4. Until one of these lands, K14's matrix should **expect** the zombie on the timeout path (not a D13 regression).

## Teardown & A-26 compliance (all verified, counts only — no secret content printed)

- **Card**: profile `xweetx-test` deleted; `psk=`/`xweetx` counts under `/etc/NetworkManager` + `/var/lib/NetworkManager` = **0**; `system-connections/` = 0 files; sa.log + nmwatch.log + all test fb frames `shred -u`'d; watchers killed by explicit PID (busybox has no `pkill`); `Sugar Ad-hoc Network 1` restored and **connected** (AC/7).
- **Pi**: robot-ap deactivated; `autoconnect=no` verified; wlan0 disconnected, `type managed` (client mode restored); stand-down marker in place.
- **Hygiene**: psk never in argv/transcript/repo (keyfile→stdin pipe; char counts only); dialog frames show empty fields; post-join frames show no dialog; boot_id unchanged throughout.

## Tooling lessons (for the record)

- `xfocus.py` segfaults on the card's python3.14 — use `xo-xtest.py key Escape` / raw XTEST.
- Pixel-verified entry (locate the white input box in an fb crop → click center → type → verify rendered marks) is reliable where vision coordinates were not.
- Stale-filter pitfall (again): Sugar's mesh keeps a stale view until the filter is re-typed; `nmcli dev wifi rescan` + list is ground truth for AP visibility.
- `dbus-monitor` with `interface=` filter misses method_return messages — K4's dual rule (incl. `sender=:1.x`) is needed to see agent returns.
- Card SSH (via smarty hop) resets on ~10 KB commands; gzip+base64 under ~5 KB works. Busybox on card: no `pkill`, no `ls --time-style`.
- `k4-holdclick.py` needs a leading dummy argv (off-by-one in its arg parsing).

## Carry-forwards

- Memorize/Read → **K15** (P1) per A-78 (Read needs a real document) — no action this run.
- Terminal re-test → **K14** on the N14 card `c9d9e021…` (preserved `output/sdimage-v02chat-c9d9e021/` — see N14 row; owner line O11).
- Architect decision requested: KeyDialog self-timeout patch (recommendation 1) before K14.