# NetworkManager: a bug report, not a patch

Where: https://gitlab.freedesktop.org/NetworkManager/NetworkManager/-/issues

Before sending: check that the code below is still the same in the newest version (read in 1.52.1 on 2026-12-16).

---

**Title:** GetSecrets timeout: the secret agent is never told (CancelGetSecrets with a NULL call id)

**Version:** 1.52.1

When a secret agent doesn't answer `GetSecrets` within 120 seconds, NetworkManager goes on without it, but never tells it. The
agent's password window stays on the screen, and a password typed into it later goes nowhere.

In `src/core/settings/nm-agent-manager.c`, `_con_get_request_done()` clears the call id first:

```c
req->current_call_id = NULL;
```

and its error branch then uses it:

```c
/* Tell the failed agent we're no longer interested. */
nm_secret_agent_cancel_call(req->current, req->current_call_id);
```

`nm_secret_agent_cancel_call()` accepts NULL and does nothing, so no `CancelGetSecrets` is sent.

**To see it:** join a WPA network with an agent that opens a window (we used Sugar 0.122), and don't type anything. After 120
seconds the device state goes from 60 to 30, no `CancelGetSecrets` appears on the bus, and the window stays.

Found with the help of AI tools.
