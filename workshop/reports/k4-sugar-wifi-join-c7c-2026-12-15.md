# K4 / C7(c) — the Sugar Wi-Fi join with A-43's evidence (2026-12-15)

Run: cron-0100 (Instruction 44, HANDS lane). Budget: 2 h "one honest try" — used ~65 min
(09:25–10:02 UTC; two attempts: the first fumbled by agent-side slowness, the second the
clean in-window run). Card: .152 = c89aaf11 (v02chat), bootid
`92a58e55-da91-47fc-97ca-70f32aae33bf`, verified before and after (rule 8; no reboot in
between). Lock: `apps: cron 0100 K4 C7c` (taken/renewed 09:38 UTC, released 10:02 UTC).

## Verdict

**Result (i): the Sugar-UI join works.** With the passphrase entered inside NetworkManager's
120 s `GetSecrets` window, the full path completes: palette → Connect → Key Dialog → agent
reply on the wire → NEED_AUTH → CONFIG → IP_CHECK → **ACTIVATED in 16 s**, DHCP lease,
gateway ping, station association at the AP, profile saved **with** a `psk` line.

C7(c) closes as *works-with-warts*, and the run produces the wire evidence the D3 report
asked for (`workshop/reports/key-dialog-stall-d3-2026-12-13.md`, "Next actions": repeat the UI path
with A-26's capture). Two concrete defects are documented below; one is **new** (the zombie
Key Dialog on NM-side abort). **e2 is refuted** for timely, well-formed replies: NM does not
discard jarabe's psk reply.

## Setup

* **robot-ap** (Pi, wlan0 AP, ch6, WPA2-PSK, throwaway 16-char passphrase stored only in the
  NM keyfile; `ipv4.method=shared` → dnsmasq 10.42.0.1, DHCP 10.42.0.10–254). Up since
  23:40 PST 2026-12-14 (before this run); verified activated with 0 stations at run start.
* **Watchers (A-43/A-26):** `k4-nmwatch.py` (ActiveConnections + per-device State, changes
  only, no secrets) started before every click sequence; `dbus-monitor` SecretAgent capture →
  `/tmp/sa.log` (root 600, umask 077). Attempt 2 added a second match rule
  `sender=:1.4` — the Sugar agent's unique bus name — because the well-known name
  `org.sugarlabs.sugar` has **no owner on this boot** and D-Bus method returns carry no
  `interface` field, so a single interface-match rule misses the agent's reply.
* **UI driving:** `xo-xtest.py` (XTEST via ctypes). Mesh-icon clicks need the A-26
  prescription: a **single process** holding press/release ~150 ms (`k4-holdclick.py`); a
  two-process 80 ms click did not register (first click attempt was a no-op). The AP icon was
  located by fb capture (A-61 32 bpp decode) + saturated-red pixel scan: centroid **(922,663)**,
  stable across the whole run (no mesh-resync drift). Palette geometry (relative to the disc):
  Connect row ≈ disc + (88,88); the centered modal dialog's OK button at fixed screen
  (701,327). Focus forced with `xfocus.py 0x006006a8` before typing (X input focus ≠ GTK
  focus has bitten this card before).
* **Filter state:** the Neighborhood search filter already held `xweetx-test` (set by the
  sibling cron-2330 session before it ended); re-typed once (focus → CTRL-a → type) to force
  re-evaluation, which brightened the matching AP disc — before that, every non-self icon was
  dimmed (no visible match).

## Attempt 1 (09:42:31–09:46:31 UTC) — the 120 s cap, and a zombie dialog

| UTC | event | source |
|---|---|---|
| 09:42:31.86 | palette Connect clicked on disc (922,662) | holdclick t= |
| 09:42:32.15 / .18 | NM → agent: `SaveSecrets` then `GetSecrets` (30 ms apart) | sa.log |
| 09:42:32 | device 30 → **60 NEED_AUTH**; AC/4 created | nmwatch |
| ~09:42:46 | **"Wireless Key Required"** dialog on screen: message naming 'xweetx-test', empty entry with caret, *Show Password* **checked**, security "WPA & WPA2 Personal", Cancel/OK | fb capture |
| **09:44:33** | device **60 → 30**, AC/4 removed — GetSecrets was 09:42:32.179; +120 s = 09:44:32.179 ≈ observed. Exactly NM's 120 000 ms agent-call cap (`nm-secret-agent.c:419-436`, abort via `wifi_secrets_cb` "no secrets" — D3 report, A-31 correction) | nmwatch + sa.log |
| 09:44:55 | **dialog still on screen — 22 s after the abort: zombie.** Sugar does not close the Key Dialog when NM times out the request | fb capture |
| 09:46:2x–31 | my PSK typed (16 chars, stdin pipe) + OK clicked — into a dead request: profile mtime unchanged, no secret saved, no state change | shell + keyfile ls |

Profile `xweetx-test.nmconnection` existed from 09:42 (271 B, **psk lines = 0**): Sugar/NM
saves the SSID profile at connect time, before any secret arrives.

Honest note: the over-run was **my** slowness (vision-analysis cycles ≈ 4 min > the 120 s
window). A human at the keyboard would normally beat it — but the window is narrow, and the
zombie dialog turns any miss into a silent dead end: no error, no close, and a key that can
be typed into nothing.

## Attempt 2 (09:55:21–09:55:38 UTC) — success inside the window

Pre-staged clean state: attempt-1 profile deleted, attempt-1 sa.log **shredded** (readout
complete), monitor restarted with the dual rules, nmwatch restarted (1200 s). Disc re-located
at the identical centroid; palette re-verified (header 'xweetx-test'; rows Connect + Forget).

| UTC | event | source |
|---|---|---|
| 09:55:21.79 | palette Connect clicked | holdclick t= |
| 09:55:22 / :23 | device → 60 NEED_AUTH; AC/5 created | nmwatch |
| +5 s | PSK typed: `sudo cat keyfile \| sed \| tr \| ssh \| xo-xtest.py type -` → "typed 16 chars from stdin" (never in argv, transcript, or display) | shell |
| 09:55:31.93 | OK clicked — **10.1 s after Connect, 1/12 of the cap** | holdclick t= |
| 09:55:32 | device → **50 CONFIG** | nmwatch |
| 09:55:35 | → **70 IP_CHECK** | nmwatch |
| 09:55:38 | → **100 ACTIVATED** (16 s Connect→ACTIVATED) | nmwatch |
| — | DHCP lease **10.42.0.209/24** on wlp0s15f5u1; gateway ping 3/3, 0% loss, avg 5.7 ms; AP side: station **00:17:c4:0d:43:29** associated (226 KB tx) | card `ip addr`, ping; Pi `iw station dump` |
| 09:55 | profile recreated (292 B): **psk lines = 1 (YES)** — A-26's question answered | keyfile ls + grep -c |
| — | dialog closed cleanly (winlist: main.pyc + Journal only) | winlist |
| — | sa.log: GetSecrets×1; **agent reply captured carrying the psk at length 16** (matches the keyfile PSK length; value never printed). Grep artifact noted: "method_return lines: 0" — D-Bus returns carry no `member=` field, so the member counter never sees them; the `sender=:1.4` rule is what captured the reply | k4-saread.py |

A-43's observation window is satisfied: the watcher ran from before the click until well past
60 s after activation; the connection stayed stable (no retry/disconnect cycles) through
teardown prep.

## What this settles for D3 (feeds `key-dialog-stall-d3-2026-12-13.md`)

1. **The 120 s cap is confirmed on the wire** (attempt 1: GetSecrets → exactly +120 s →
   abort). The D3 report's corrected timeout model (A-31 follow-up) is right.
2. **e2 refuted for timely, well-formed replies** (attempt 2): NM accepted jarabe's
   `{'802-11-wireless-security': {'psk': …}}` reply and completed activation. No discard
   behavior observed.
3. **The D-a/D-b orphan family did not occur in this run**: the dialog appeared (the AP scan
   matched) and the reply path works. The Dec-12 "sat at 60 forever" remains best explained
   by the orphan family + autoconnect retry cycles — the D3 report's verdict stands for that
   incident; today's capture neither confirms nor refutes it (it was not this run's failure
   mode).
4. **NEW defect — zombie Key Dialog on NM-side abort.** When the 120 s cap fires, Sugar
   leaves the dialog open; the user can type a key into a dead request and sees no error.
   Suggestion for the architect: fold a close/error path into the scope of draft patch
   `0002-KeyDialog-never-orphan-a-secrets-request.patch` (its explicit-error-reply direction
   already covers the orphan family; this adds UX closure on timeout/cancel). Their call —
   not applied anywhere by this run.
5. Observation: this card's NM exposes **no `org.freedesktop.NetworkManager.Settings` D-Bus
   service** (`ListConnections` → ServiceUnknown; no nmcli on the card) — connections are
   runtime-created and saved by NM core itself (profile keyfiles appear regardless). Context
   for anyone probing profiles over D-Bus on v0.1/v02chat.

## Hygiene (K4 rules — all verified)

* Throwaway PSK: piped keyfile→stdin only; never printed, never in argv, never committed.
  sa.log (which captured the reply carrying it) **shredded** (`shred -u`) after the
  metadata-only readout, per A-26.
* robot-ap: **down** (deactivated; wlan0 state 30; 0 stations) and **autoconnect no** — both
  verified after the run.
* Card: `xweetx-test` profile **deleted** (keyfile removed via NM Settings fallback `rm`;
  wifi device disconnected to state 30; AC gone) — no autoconnect remnant, pre-run state
  restored.
* Watchers stopped; revert fuse **disarmed** (marker renamed; fuse log: "fuse disarmed early
  2026-12-15 10:00:01 UTC"; process exited); xo-lock **released** (free; bootid unchanged).
* fb captures live in Pi scratch (auto-pruned; **no capture contains PSK pixels** — nothing
  was shot between typing and OK; "Show Password" was checked the whole time).

## Reproducibility

* Tools kept on the card `/tmp` (non-secret): `xo-xtest.py`, `k4-holdclick.py` (single-process
  hold-click), `k4-nmwatch.py`, `k4-saread.py` (metadata-only sa.log reader), `k4-winlist.py`,
  `xfocus.py`, `k4-teardown*.py`.
* Evidence tables above are self-contained; raw captures: `~/.hermes/cache/scratch/k4-*`
  (temporary).
* Key gotchas for the next run: filter must be re-evaluated after an AP becomes visible
  (re-type it); mesh-icon clicks need the 150 ms single-process hold; the 120 s clock starts
  at the Connect click (pre-stage everything before it); `org.sugarlabs.sugar` may have no
  well-known-name owner — use the agent's unique bus name in dbus-monitor sender rules.