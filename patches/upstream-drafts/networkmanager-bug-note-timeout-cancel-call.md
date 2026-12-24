# NM bug note (DRAFT for the owner to review and send — never the agent)

Recipient: NetworkManager upstream — `src/core/settings/nm-agent-manager.c`.
Verified against NetworkManager 1.52.1 (`dl/network-manager/NetworkManager-1.52.1.tar.xz`,
the version our image ships: `BR2_PACKAGE_NETWORK_MANAGER=y`), 2026-12-16, source read
directly. Line numbers are 1.52.1's.

## The defect: the GetSecrets timeout/error path never tells the failed agent

`nm_secret_agent_cancel_call()` accepts a NULL call id as a no-op
(`nm-secret-agent.c:476-485`: `if (!call_id) { /* for convenience, %NULL is accepted
fine. */ ... return; }`).

The GetSecrets reply callback `_con_get_request_done()` (`nm-agent-manager.c`) clears the
call id at its top — `req->current_call_id = NULL;` (line 914) — and the failure branch
then calls:

```c
/* Tell the failed agent we're no longer interested. */
nm_secret_agent_cancel_call(req->current, req->current_call_id);   // line 935
```

With the id already NULL, that call does nothing: **CancelGetSecrets never reaches the
agent that just failed or timed out.** The cancel machinery itself works when handed a
live call id (that is what sends `CancelGetSecrets`, method + `(os)` signature verified
in the same tree); the defect is that this branch hands it NULL.

## Consequence

NM's agent-call window is 120 s (`nm-secret-agent.c`:
`g_dbus_connection_call(..., 120000, call_id->cancellable, ...)`). When it expires — or
when an agent returns any error other than `USER_CANCELED` — NM moves to the next agent
and the failed agent is never notified. An agent's credential dialog (Sugar's "Wireless
Key Required") stays on screen indefinitely, and a key typed into it afterwards goes into
a dead D-Bus call. Observed on our bench (Sugar 0.122 + NM 1.52.1): K4's wire capture —
GetSecrets → exactly +120 s → device state 60→30, dialog still up 22 s later, late PSK →
nothing happens (`workshop/reports/k4-sugar-wifi-join-c7c-2026-12-15.md`, attempt 1). An agent
that implements `CancelGetSecrets` correctly (we do: sugar3 patch 0006) still gets nothing
on this path, because the cancel is never sent.

## Agent-side workaround (ours, for context — not part of the note)

Because the agent cannot rely on being told, Sugar's SecretAgent also gives up by itself
at 110 s, while the D-Bus call can still be answered: it replies `SecretAgent.UserCanceled`
and closes the dialog (sugar3 patch 0007; draft:
`patches/upstream-drafts/sugar-0007-close-key-dialog-self-timeout.patch`).

## Possible direction (theirs to decide)

Hand `nm_secret_agent_cancel_call()` a live call id in this branch — keep `req->current_call_id`
until after the cancel, or send the cancel before clearing the id — so that "Tell the failed
agent we're no longer interested" actually reaches the failed agent.

---
Provenance: mechanism first described in our sugar3 patch 0007's commit message
(`patches/global/sugar3/0007-Close-the-key-dialog-when-nobody-answers-it-in-time.patch`,
2026-12-16); line citations verified against the 1.52.1 tarball in the build dl cache
this run (the D13 report of 2026-12-15 had traced the cancel mechanism in
`nm-secret-agent.c` but not the NULL hand-off in `nm-agent-manager.c`'s reply callback).
No Signed-off-by; the owner adds their own only if they send it.