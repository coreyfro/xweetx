# D13 — SecretAgent CancelGetSecrets: the zombie Key Dialog fix (sugar3 patch 0006)

**Run:** 2026-12-15 ~04:00-04:30 PST (cron-0400) · **Task:** workshop/TASKS.md D13 (P1, DESK, per A-64) · **Status: `ask`** — the diff awaits architect approval; N8 builds it once approved.

## The defect (recap, from K4 + A-64)

Sugar 0.122's `SecretAgent` (src/jarabe/model/network.py) implements only
`GetSecrets` on `org.freedesktop.NetworkManager.SecretAgent`. NetworkManager
waits 120 s for the reply, then drops the request and sends `CancelGetSecrets`
to the agent. 0.122 has no such method, so NM's cancel reaches nothing: the
"Wireless Key Required" dialog stays on screen as a **zombie**, and a key typed
into it afterwards goes into a dead D-Bus call. K4 attempt 1 captured this on
the wire (GetSecrets → exactly +120 s → device 60→30; dialog still up 22 s
later; late PSK → nothing happens — workshop/reports/k4-sugar-wifi-join-c7c-2026-12-15.md).

## Mechanism verified against the NM 1.52.1 source (the version in the image)

From `dl/network-manager/NetworkManager-1.52.1.tar.xz` (extracted to smarty
/tmp for the check; version matches the image config `BR2_PACKAGE_NETWORK_MANAGER=y`):

* `src/core/settings/nm-secret-agent.c:25` — `#define METHOD_CANCEL_GET_SECRETS "CancelGetSecrets"`.
* Same file, the GetSecrets call carries the cap: `g_dbus_connection_call(..., 120000, call_id->cancellable, _dbus_call_cb, call_id)` — NM's 120 000 ms agent-call window, matching K4's wire observation exactly.
* The give-up path calls the agent: `g_dbus_connection_call(..., NM_DBUS_INTERFACE_SECRET_AGENT, METHOD_CANCEL_GET_SECRETS, g_variant_new("(os)", call_id->path, call_id->setting_name), ...)` — signature `(connection_path 'o', setting_name 's')`, i.e. exactly `in_signature='os'` in that order (confirmed twice: the core call site and the client-side `NM_DEFINE_GDBUS_METHOD_INFO("CancelGetSecrets", ...)` in `src/libnm-client-impl/nm-secret-agent-old.c:129`).
* After the cancel NM invokes its local callback with no secrets (`_call_id_invoke_callback(call_id, NULL, NULL, TRUE, ...)`) — the `wifi_secrets_cb` "no secrets" path the D3 report identified.

So A-64's prescribed method name and signature are what NM 1.52.1 actually sends.

## The fix — `patches/global/sugar3/0006-Close-the-key-dialog-when-NM-cancels-the-secrets-request.patch`

Location: `patches/global/sugar3/` alongside 0001–0005 (the package's established
patch dir; BR2_GLOBAL_PATCH_DIR picks it up like its siblings). Three pieces, per A-64:

1. **`SecretsResponse`** (network.py) gains `connect_cancel(cb)` / `cancel()`:
   `cancel()` runs the cancel callbacks and **never** touches reply/error — NM
   already dropped the call. `set_secrets()`/`set_error()` become one-shot: after
   any end state (secrets, error, or cancel) a late answer is a no-op. A
   `connect_finished(cb)` hook lets the agent drop its bookkeeping on every end
   state.
2. **`SecretAgent`** keeps `self._pending[(connection_path, setting_name)]` for
   every unanswered request (registered in `GetSecrets`, cleared via the finished
   hook on secrets/error/cancel) and adds
   `@dbus.service.method(NM_SECRET_AGENT_IFACE, in_signature='os') CancelGetSecrets(...)`
   which pops the entry and calls `response.cancel()`, with a debug log either
   way (card-diagnostic friendly). `_pending_key()` normalizes a bytes
   `connection_path` defensively (GetSecrets runs with `byte_arrays=True`; a
   str/bytes mismatch would make the cancel silently miss — the exact silent
   failure mode this fix must not have).
3. **`KeyDialog.__init__`** (desktop/keydialog.py) registers
   `response.connect_cancel(self.destroy)`: on cancel the dialog destroys itself
   without replying. Both WEP and WPA subclasses route through this `__init__`.

**The double-reply check A-64 asked for:** `_key_dialog_response_cb` can no
longer reply twice, by construction — the guard lives inside `SecretsResponse`
(`_finished`), not in the dialog wiring. Every ordering is covered:
cancel→late click (click impossible after destroy; even a stray response signal
hits the guard), reply→late cancel (the finished hook already popped `_pending`,
so the cancel finds nothing; and `cancel()` itself is guarded), duplicate
answers (one-shot). Verified at unit level below.

## Proof (A-64's end-states, all on the Pi)

Trees used (both from the pinned v0.122 tarball, sha256 `f3128a5b…` = the
`package/sugar3/sugar3.hash` pin):

* **fresh + 0001–0006 via `patch -p1`** (buildroot application order): all six
  apply clean; `py_compile` OK on both changed files.
* **`git am`**: 0006 applies clean standalone on pristine 0.122 (format-patch
  style, real blob hashes). FYI: 0001–0005 are *not* git-am clean (they were
  authored for buildroot's `patch(1)` applier); that is pre-existing and
  unchanged — buildroot never uses git am for them.
* **Unit-level test with fake reply/error callbacks** — new
  `tools/test-cancel-getsecrets.py` (headless: stubbed gi/GTK, real `dbus`,
  no bus needed): **33 passed, 0 failed** against the fresh+0001–0006 tree.
  Coverage: cancel closes & never replies/errors; second cancel no-op; reply
  after cancel no-op (secrets and error); cancel after reply no-op; double
  answers no-op; finished-hook runs exactly once per end state (×3 paths);
  real `GetSecrets` path registers `_pending` + emits `secrets_request`;
  `CancelGetSecrets` clears `_pending`, closes the response, never replies,
  duplicate harmless; bytes-path registration found by a str cancel
  (normalization); answered request → later cancel finds nothing (no raise);
  KeyDialog destroyed by cancel without answering; stray response signal after
  cancel does not reply; normal CANCEL reply still reaches NM and still
  destroys; WEP/WPA both route through the patched `__init__`.
  Re-run: `python3 tools/test-cancel-getsecrets.py <sugar-source-root>`.

**Card test (rides the N8 candidate build, per A-64):** start a join, wait
more than 120 s — the dialog must close by itself; a second join must work.
Not run this pass: the fix is not in any image yet (that is N8's job after
approval).

## D3 draft 0002 disposition (A-64's question)

**Moved to `patches/upstream-drafts/rejected/`** with the full reason in
`rejected/REJECTED.md`. Summary: its load-bearing premise ("NM never times
out") is disproved — by K4's wire capture and now by the NM source itself (the
120 000 ms call timeout). With 0006 implementing the cancel NM actually sends,
nothing in the draft still stands as a fix: its bounded-rescan + instant error
reply would only make an unmatched request fail ~120 s sooner (UX polish, not a
stall fix); the meshbox drop paths remain but their consequence (a request
pinned forever) no longer exists.

## For the architect (the `ask`)

1. **Approve 0006** (diff in `patches/global/sugar3/`, 178 lines incl. message)
   → N8 builds it (+ N4's tap-to-click line if K5 is approved by then, per the
   board).
2. Optional hardening, deliberately NOT in the patch (spec-minimalism): a
   `sender`/uid==0 check on `CancelGetSecrets` like `GetSecrets` has. Worst
   case without it: a local process can close a pending key dialog (DoS-ish,
   no secret exposure — cancel never replies). Your call.
3. The `_pending_key` bytes-normalization is defensive (dbus-python's `'o'`
   conversion under `byte_arrays=True` lives in its C extension and was not
   empirically pinned down on this box); it makes the lookup correct under
   either behavior and is covered by the unit test.

**No image change was made for this task** (per A-65's rule): the patch waits
on the board's `ask` → approval → N8 build.