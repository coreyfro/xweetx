# D75 — Wi-Fi key dialog chain capture: the chain does NOT stop; 0007 works as shipped

**Run:** cron-2330 (Sunday 2026-12-20 23:30 PST → Monday 2026-12-21 ~00:40 PST)
**Card:** XO-1 .152 (`192.168.3.152`), `6.18.68-olpcmodern`, rule-8 gate PASSED (i586, `/usr/sbin/xo-kernel` present, correct IP)
**Stack:** sugar3 0.122 + patches 0001–0010 (0007 confirmed present via `.pyc` strings: `SecretsTimeoutError`, `timeout_add_seconds`, `SECRETS_TIMEOUT`; 0011/D74 verified ABSENT from this image 2026-12-21 per A-182 §3 — 0 hits for all four 0011-only tokens in `jarabe/journal/misc.pyc`, control tokens hit), NetworkManager 1.52.1, `SUGAR_LOGGER_LEVEL=debug` (already in pid 252's env — no restart needed)
**Target:** `NETGEAR63_EXT` — WPA2, never joined (only the four Sugar Ad-hoc/Modem profiles existed). Chosen by the A/B search-filter pixel diff (mesh icons are not AT-SPI-visible, K14b H2): with "NETGEAR63" in the search field, two discs stay bright (substring match); the stable one at (613,692) opened the palette titled NETGEAR63_EXT.
**Rule honored:** nothing was typed into the dialog, ever (D75 row: "Never type a Wi-Fi password: this test needs none").

## Verdict

**All three D75 questions answer YES, and the chain runs to completion.** There is no
stop point to fix: 0007's client-side timeout fires at ~110 s, the dialog closes, and
NetworkManager abandons the activation cleanly. The O14 line-2 zombie failure (old
image: dialog still on screen 22 s after the active connection was removed, K4
baseline) **does not reproduce** on v0.1 + 0007.

| # | D75 question | Answer | Evidence |
|---|---|---|---|
| 1 | Did GetSecrets arrive at our agent? | **YES** — `SaveSecrets` then `GetSecrets` (NM `:1.0` → agent `:1.4`), connection id NETGEAR63_EXT, `key-mgmt=wpa-psk`, empty flags | `card-side/d75r2-sa.log` (dbus-monitor, object-path filter) |
| 2 | Did `_secrets_timeout_cb` fire at 110 s (its logging.debug line)? | **YES** — exact line `GetSecrets: no answer in 110 s, closing the key dialog` at epoch 1797841661.206, i.e. **+111.1 s after activation** (110 s timer + GLib scheduling) | `card-side/d75r2-shell.log.tail` |
| 3 | Did expire() run and the dialog get the cancel callback? | **YES (observable contract)** — dialog visible and empty at t+95 s; gone by t+151 s; device back to `disconnected` with no active connection by t+121 s; zero tracebacks; no zombie dialog | `d75r2-dialog-visible-t98.png`, `d75r2-dialog-gone-t151.png`, `card-side/d75r2-nmwatch.log` |

## Timeline (card epochs; T0 = Connect click)

| Epoch | T0+ | Event | Source |
|---|---|---|---|
| 1797841549.606 | 0.0 | XTEST holdclick on Connect row (701,780) of the NETGEAR63_EXT palette | harness stdout |
| 1797841549.616 | +0.01 | `Creating new connection for SSID dbus.ByteArray(b'NETGEAR63_EXT')` | shell.log |
| 1797841549.898 | +0.29 | NM → agent: `SaveSecrets` (Settings/7; wpa-psk; no psk in settings) | sa.log |
| 1797841549.944 | +0.34 | NM → agent: `GetSecrets` (flags empty) — **question 1 ✓** | sa.log |
| 1797841550.088 | +0.48 | `Added and activated connection: ActiveConnection/4`; device → `connecting (need authentication)` | shell.log + nmwatch |
| ~1797841644 | +95 | fb: modal **"Wireless Key Required"** — "A wireless encryption key is required for the wireless network 'NETGEAR63_EXT'", empty entry field, Show Password checked, WPA & WPA2 Personal, Cancel/OK. Nothing typed. | `d75r2-dialog-visible-t98.png` |
| 1797841661.206 | +111.6 | **`GetSecrets: no answer in 110 s, closing the key dialog`** — 0007's `_secrets_timeout_cb` fired — **question 2 ✓** | shell.log |
| ≤1797841670 | ≤+121 | device `disconnected`, no active wifi connection; activation abandoned | nmwatch + nm.txt snapshots |
| ~1797841700 | ~+151 | fb: no dialog anywhere on screen — **question 3 ✓** | `d75r2-dialog-gone-t151.png` |
| ~1797841803 | +254 | final state: clean mesh canvas, shell.log quiet, no tracebacks | `d75r2-final-t254.png` |

Arithmetic check: fire − GetSecrets = 1797841661.206 − 1797841549.944 = **111.26 s** ≈
`SECRETS_TIMEOUT` (110) + one GLib loop iteration. The timer is armed when GetSecrets
is processed, exactly as the patch specifies.

## Caveats (what this capture cannot see)

- **The UserCanceled reply is not on the wire capture.** D-Bus `method_return` messages
  carry no `path` field, so the object-path-filtered dbus-monitor records calls and
  signals but not returns. `sa.log` therefore ends at the GetSecrets call. The reply's
  delivery is inferred from NM's behavior (activation abandoned within ~10 s of the
  fire) plus the dialog teardown — not read directly.
- **UserCanceled-at-111.7 s vs NM's own 120 s timeout cannot be separated** at the
  2 s nmwatch polling resolution (first `disconnected` sample at t+121). Both
  explanations fit; what matters for 0007's contract — *the dialog closes before NM's
  120 s horizon and the activation ends cleanly* — is demonstrated either way.
- No `journalctl` on the card (minimal image); "NetworkManager lines" come from the
  nmcli poller (nmwatch), the SecretAgent capture, and shell.log instead.

## Consequences for the board

- **D75: done.** No 0007 v2 needed — the fix is validated exactly as written.
- **N37 ("plus … D75's fix …"):** there is no new D75 staging — 0007 already rides in
  `patches/global/sugar3/` and is proven in the field by this run. The respin's
  hand-test line 2 should pass on the existing image content.
- **K27 (new, A-170):** not started this run — it needs the owner (panel look + lid
  cycle via STATUS) and a fresh alt-kernel build; queued as the next P0.

## Harness lessons (for the next card run)

1. **A combined hold-click script MUST fake the pointer motion too**
   (`XTestFakeMotionEvent` before press/release). Without it the press/release lands
   wherever the pointer happens to be — this cost three failed Connect clicks before
   it was caught (the disc click "worked" only because the stale pointer was already
   on the icon). `xo-xtest.py` separates move/click and was never affected.
   Fixed script: `card-side/harness/d75r2-holdclick.py`.
2. **Icon identity without AT-SPI:** type the SSID into the mesh search field
   (non-matches dim to alpha 0.33, matches stay bright), diff two captures, take the
   unchanged saturated blob. **Do not press Escape between the captures** (it clears
   the filter). Substring matching means `NETGEAR63` also matches `NETGEAR63_EXT` —
   either is a valid never-joined secured target.
3. **Palette geometry re-confirmed:** Connect row = disc + (88,88) (K4/K11 offsets);
   pixel row profile puts the Connect text at disc_y+82..+94; palette is the largest
   dark connected component outside the toolbar.
4. **IBSS association starves infrastructure scans:** while associated to
   "Sugar Ad-hoc Network 1" the NM AP cache decayed 15→1 in ~2 min (icons vanished);
   `nmcli con down "Sugar Ad-hoc Network 1"` stabilized it (15 and growing).
   Jarabe's ad-hoc idle autoconnect is **one-shot per boot** (`_AUTOCONNECT_TIMEOUT=60`
   consumed at boot; sole caller `meshbox.add_adhoc_networks`) — it will not yank the
   device mid-test.
5. **AP caches churn in dense RF** (objects added/removed every ~10–30 s, icons
   reflow). Locate-and-click must be atomic (single script, seconds, no vision
   round-trips in between): `card-side/harness/d75r2-{atomic,clickconnect,watch}.py`.

## Cleanup performed (card left as found)

- `NETGEAR63_EXT.nmconnection` test profile deleted (only the four original Sugar
  profiles remain).
- `Sugar Ad-hoc Network 1` reconnected (`wifi:connected`, ActiveConnection/5).
- Search filter cleared (Escape); nmwatch + samon watchers stopped.
- `xo-lock` released (`lock: free`).
- Evidence: this directory. Screenshots also in
  `~/Build/Apps/artifacts/cam/d75r2-*.png` on the agent.