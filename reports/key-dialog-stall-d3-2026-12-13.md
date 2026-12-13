# D3 — Sugar's Key Dialog stall: root-cause analysis + draft patch (2026-12-13)

Queue item: Instruction 43, DESK lane D3 ("from C1's sa.log readout and jarabe's
source, the most likely cause and a draft patch"). Feeds A-29 item 3 ("write the
Sugar dialog stall up as a v0.2 bug") and completes the stub in `docs/V01-NOTES.md`
("under investigation, fix queued"). Desk-only work; no card, no builds touched.
A-29 respected: no Sugar-UI Wi-Fi debugging on the card.

## The observed failure (field evidence, from STATUS.md + A-21/A-26)

* 2026-12-12 18:10–19:19 run, robot-ap: Neighborhood palette → Connect → the Key
  Dialog appeared, took the passphrase, closed. The device then sat at **60
  (NEED_AUTH)** forever; nothing further in the logs; no activation, no error.
* The secret-agent machinery itself works: NM logged `agent registered` for
  `org.sugarlabs.sugar`, and the dialog is created *only* from the agent's
  `secrets_request` (A-26) — so registration and the first request round-trip
  succeeded at least once.
* Home-AP keyfile join (no Sugar UI) worked — the radio, driver, firmware and NM
  are cleared (A-24 test 1, 291/300 pings; 2026-12-13 ~02:00 home-AP run, 30/30).
* **No `sa.log` wire capture of the Sugar flow exists**: the dbus-monitor capture
  planned by A-26 was never run against a Sugar-UI join (A-29 froze Sugar-UI Wi-Fi
  debugging until a v0.2 card). So this analysis is source-based, and the exact
  triggering path cannot be discriminated from logs alone. Flagged below.

## The flow, verified against sugar3 0.122 + NetworkManager 1.52.1 sources

Both trees read on smarty (`output/xo1-v01/build/sugar3-0.122/`,
`output/xo1-v01/build/network-manager-1.52.1/`; NM version confirmed present in
the v0.1 image build dir).

1. Palette Connect → `jarabe/model/network.py` `NMWrapper.connect_wireless()` →
   `AddAndActivateConnection` (runtime-created connection) + `ActivateConnection`.
2. NM device → 60 (NEED_AUTH); NM asks registered agents via
   `org.freedesktop.NetworkManager.SecretAgent.GetSecrets`.
3. Sugar side (`jarabe/desktop/meshbox.py`, class `NetworkManagerObserver`):
   `secrets_request` signal → `__secrets_request_cb` (line 270) scans
   `ActiveConnections` for one with `State == ACTIVATING (1)` whose
   `SpecificObject` matches a known access point → `create_keydialog(response)`.
   (The 0/1/2/3/4 ActiveConnection scale matches A-24's table and
   `network.NM_ACTIVE_CONNECTION_STATE_ACTIVATING = 1`.)
4. Passphrase OK → `jarabe/model/network.py` `SecretsResponse.set_secrets()` →
   reply `{'802-11-wireless-security': {'psk': <key>}}` → NM continues activation.
5. Cancel → `keydialog.CanceledKeyRequestError` (error name
   `org.freedesktop.NetworkManager.Settings.CanceledError`).

**The load-bearing NM fact (verified in 1.52.1):** there is **no timeout anywhere
in the secrets-request path** — `grep -c timeout` is 0 in
`src/core/settings/nm-settings-connection.c` and `src/core/settings/nm-agent-manager.c`
(the whole GetSecrets machinery: `get_secrets_done_cb` at nm-settings-connection.c:919
handles a reply, an error, or local secrets — but only if one arrives). NM waits for
the agent **forever**. An unanswered request = device pinned at NEED_AUTH with zero
log trace. That is exactly the observed signature.

## Defects found in jarabe (all verified in the 0.122 source)

* **D-a — silent orphan (primary).** If the scan in `__secrets_request_cb` matches
  nothing, the callback returns **without replying or raising**: no dialog, no
  error, NM waits forever. Matches occur when a connection is `ACTIVATING` with a
  `SpecificObject` that maps to no known AP, or `SpecificObject == '/'` (skipped by
  `if ap_o != '/'`), or the state isn't exactly 1 at that instant.
* **D-b — timing race (the likely trigger).** `AddAndActivateConnection` creates
  the active connection *asynchronously*; NM's `GetSecrets` can reach Sugar before
  the new ActiveConnection is visible or before its state/SpecificObject settle.
  The scan then matches nothing → D-a's silent orphan. This is transient and
  explains the intermittency seen across runs (cf. the keyfile join's own 2-of-4
  boot flakiness, a separate v0.2 item).
* **D-c — raise mid-scan.** `meshbox.py:291-294`: `raise Exception('Could not
  determine AP for specific object %s')` when one ACTIVATING connection doesn't map.
  The exception aborts the whole scan (later connections get no dialog even though
  they might match) and escapes into the D-Bus method dispatch — an ambiguous
  outcome (error reply to NM and/or dropped handling of earlier responses).
* **D-d — no fallback anywhere.** No code path answers the request with an error
  when matching fails. NM handles explicit error replies promptly
  (`get_secrets_done_cb` error path) — so an explicit error *resolves* the stall;
  silence is what makes it permanent.
* **[?] unverified (e1):** whether NM 1.52 special-cases the cancel error name
  `org.freedesktop.NetworkManager.Settings.CanceledError`. Modern NM cancels by
  calling the agent's `CancelGetSecrets` (seen in `nm-secret-agent.c`); jarabe's
  convention predates it. Affects only the user-cancel path, not the stall.
* **[?] unverified (e2):** whether NM could discard a *well-formed* psk reply
  (jarabe sets no `psk-flags`/`permissions`). Demoted: desktop agents supply the
  psk the same way and work; would need the wire capture (A-26 step 2) to settle.
* Hygiene note (not part of the stall): the WEP branch of `print_security()`
  prints the passphrase to stdout.

## Verdict

**Most likely cause: an orphaned (unanswered) `GetSecrets` response — the D-a/D-b
family.** It is the only defect class that produces "dialog worked once, then
permanent NEED_AUTH with zero logs", and it has three concrete code paths behind
it versus one unverifiable NM-side behavior (e2). The stall is a timing-sensitive
failure of jarabe's AP-matching heuristic, made permanent by NM's lack of a
timeout. Confidence: medium-high on the family; the exact triggering path (miss vs
raise vs a NM re-request after a discarded reply) is indistinguishable after the
fact without the dbus-monitor capture. Sequence ambiguity noted honestly: since a
dialog *did* appear, at least one request matched; for the device to sit at 60
forever afterwards, either a later request was orphaned (D-a/D-b — fixed by the
patch) or NM discarded the first reply (e2 — open, capture needed).

## Draft patch

`patches/upstream-drafts/0002-KeyDialog-never-orphan-a-secrets-request.patch`
(DRAFT — not applied to any tree, not pushed upstream, awaiting architect
approval; D8 will collect it). Against the 0.122 source tree, `meshbox.py` only:

* Every secrets request now ends in **either a dialog or an explicit error reply**:
  bounded rescan (6 attempts × 400 ms ≈ 2.4 s window) covers the D-b timing race;
  if still unmatched, `response.set_error(...)` so NM fails fast instead of
  hanging forever.
* Mid-scan `raise` removed (continue semantics); exceptions inside the scan are
  caught and logged instead of escaping into D-Bus dispatch (D-c).
* Verified: applies cleanly to the 0.122 tree (`patch --dry-run`), patched file
  passes `py_compile`. Not runtime-tested — needs a card; deferred to v0.2
  hardware testing per A-29.
* Known residual (pre-existing, out of scope): if NM sends two requests and both
  scans match, two dialogs stack — same as before the patch.

## Next actions

* Architect approval of the draft before any application/push (D8 queue).
* On a v0.2 card: apply the patch, repeat the afternoon's UI path with A-26's
  dbus-monitor capture to confirm the fix and to settle e1/e2.
* `docs/V01-NOTES.md` stub ("under investigation") can now read: root cause
  identified (orphaned secrets response; no NM timeout), fix drafted, verification
  queued for v0.2.