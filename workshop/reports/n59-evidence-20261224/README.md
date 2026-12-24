# n59-evidence-20261224 — N59(a)+(b): where the invitation stops (read-only probes)

Run of 2026-12-24 ~09:00–09:15 PST (cron job c38d63fa6241), per architect note
**A-247** ("N59 finds where it stops. Do (a) and (b) before resetting the pair:
the pending channel is still there to look at."). All probes READ-ONLY against
the live N46/N48 VM pair on smarty; the pair was NOT reset. Guest B = :2247
(JID `decca7bf`), accessed `ssh smarty 'ssh -p 2247 root@127.0.0.1'`, session
env via `/root/d67-tools/session_env.py`, probes run as `olpc` with python-dbus.
Guest clocks are UTC below.

## N59(a) — DispatchOperations: a dispatch operation DOES exist (A-247 §2 confirmed)

`DispatchOperations` read from interface
`org.freedesktop.Telepathy.ChannelDispatcher.Interface.OperationList` on
`/org/freedesktop/Telepathy/ChannelDispatcher` (B's session bus, 17:04 UTC):

- **One operation: `/org/freedesktop/Telepathy/DispatchOperation/do10`**
- do10 `Channels` = [`…/salut/local_xmpp/decca7bf/MucChannel/5`] — the pending
  Calculate room channel from cron-0700's clean test (aid `27fd0571…`)
- do10 `Connection` = B's salut connection, `Account` = `…/account0`
- do10 **`PossibleHandlers` = `['org.freedesktop.Telepathy.Client.Sugar']`**
- do10 methods offered: `HandleWithTime`, `Claim`, `HandleWith`
- do10 still open at 17:09 UTC (~95 min after the invite click), re-checked:
  same single channel, no state change observable via properties.

So the withdrawn claim ("no dispatch operation ever existed") was an artifact
of the probe method exactly as A-247 §2 said: the cron-0700 probe listed the
dispatcher's CHILD NODES (empty — MC 5.12.3 registers operations at their own
paths and lists them in the `DispatchOperations` property, so an empty node
list shows nothing either way). Both N48 evidence READMEs corrected the same
day (see `../README.md` + `../cron0700-20261224/README.md`, marked
"corrected per A-247 §2"). What stands from cron-0700, per A-247: nothing
appeared on B's screen, and no Calculate started on B.

## N59(b) — Client.Sugar: registered as an approver, filter matches the channel

- Service `org.freedesktop.Telepathy.Client.Sugar` IS on B's bus; owner
  **pid 231 = `python3 -m jarabe.main`** (the Sugar shell hosts it).
- The client object is at **`/org/freedesktop/Telepathy/Client/Sugar`** — not
  `/org/freedesktop/Telepathy/Client` (that path exports nothing, only a
  `Sugar` child node). Raw introspection in `n59-out-B4.txt`.
- Exported interfaces: `org.freedesktop.Telepathy.Client` (Interfaces prop),
  `Client.Handler` (HandleChannels), `Client.Interface.Requests` (AddRequest),
  **`Client.Approver` (AddDispatchOperation)** → Sugar IS registered as an
  approver, confirming A-247 §3's source reading
  (`jarabe/model/telepathyclient.py`).
- `Interfaces` property = [Client.Interface.Requests, Client.Handler, Client,
  DBus.Properties, **Client.Approver**] (`n59-out-B3.txt`).
- **`ApproverChannelFilter`** — read under interface
  `org.freedesktop.Telepathy.Client.Approver` (`n59-out-B6.txt`): three
  filters —
  1. `ChannelType=Text` + `TargetHandleType=2` (ROOM) ← **matches MucChannel/5
     exactly** (its props: ChannelType=Text, TargetHandleType=2)
  2. `ChannelType=Text` + `TargetHandleType=1` (CONTACT)
  3. `ChannelType=FileTransfer` + `TargetHandleType=1` (CONTACT)
- `HandlerChannelFilter` = one empty filter dict.
- `InitiatorChannels` / `RequestedChannelFilters` are NOT implemented by this
  jarabe version (no getters registered).

### Harness note (honest record)

The first ApproverChannelFilter/InitiatorChannels/RequestedChannelFilters
queries (probe 3) used interface `org.freedesktop.Telepathy.Client` and got a
server-side `TypeError: Don't know which D-Bus type to use to encode type
"NoneType"` (`n59-out-B5.txt`, full traceback). Cause: jarabe's `Get()`
falls through to an implicit `return None` for unknown (interface, property)
pairs — its `logging.debug('InvalidArgument')` path returns None, which
dbus-python cannot encode. So the TypeError was MY wrong-interface query, not
a Sugar malfunction per se — but it does expose a small sugar3 robustness
flaw (Get() should raise D-Bus InvalidArgument instead of returning None).
Recorded, not acted on (rule 12; cosmetic). With the correct interface the
property reads fine (probe 6). Also: probe 2's first push died on a transport
quote-mangling SyntaxError and probe 4 v1 on a regex bug — both fixed and
re-run; the versions committed under `scripts/` are the ones that produced
the outputs above.

## Precondition verified — the pair was NOT reset

MucChannel/5 still on B at 17:08 UTC (`n59-out-B2.txt`):
`LocalPendingMembers=[(1,2,4,'')]` (B's own handle pending), `Members=[]`,
`Requested=0`, `InitiatorID=bf80553e@xo-2` (A), `TargetID=27fd0571…`,
ChannelType=Text. Process census: mission-control-5 pid 345, telepathy-salut
pid 349, jarabe.main pid 231, dbus session daemon pid 235.

## Where the chain stops — current best reading

PROVEN chain (all read-only, this run + cron-0700):
1. Invite clicked on A → `AddMembers` reaches the room (cron-0700).
2. B's connection materializes MucChannel/5, B's handle local-pending
   (cron-0700; still true now).
3. **MC creates dispatch operation do10 for that channel (N59(a), new).**
4. **MC lists `Client.Sugar` as a PossibleHandler (N59(a), new).**
5. **Sugar is registered as an approver whose filter matches the channel
   exactly (N59(b), new).**
NOT observed: any presentation on B, any AddDispatchOperation effect, any log
line. do10 sits open ~95 min with no UI. So the break is at step 5→6:
**dispatch-operation delivery to the approver (or its handling)**. Two
candidates, indistinguishable without logs:
- (i) MC created the operation but never called `AddDispatchOperation` on the
  approver (MC-side policy/state stall);
- (ii) MC called it and jarabe's handler failed silently — note jarabe's
  `AddDispatchOperation` calls `success_cb()` BEFORE its try block and only
  `logging.exception`s a failed `got_dispatch_operation.send`; a crashed
  signal subscriber would leave exactly this kind of quiet trace (shell.log
  was quiet in cron-0700 — though whether jarabe's debug logging was even
  enabled then is unverified).

**N59(c) is the distinguishing test** (per the task row): restart B's session
with `MC_DEBUG=all`, `MC_LOGFILE=/tmp/mc.log`, Sugar debug logging, send one
fresh invitation from A (an activity B never joined), then read whether MC saw
the channel, matched Sugar, and called AddDispatchOperation. Per A-247's order
that comes after W2(b) and N58 — and it resets the pair, so the pending-state
evidence above is the last read of it. No fix staged (rule 12; N59 says stage
a patch only once the stopping step is known and it is ours/Sugar's).

## Files

| file | sha256(16) | what |
|---|---|---|
| n59-out-B.txt | f606845d2c7532e9 | probe 1: DispatchOperations (do10 found), Client.Sugar name present, channel walk |
| n59-out-B2.txt | 7e7b3270221d255b | probe 2: Client.Sugar object walk (wrong path — found /Client/Sugar), do10 props, MC5 root, MucChannel/5 still pending, process census |
| n59-out-B3.txt | d71624f4d8515118 | probe 3: Client object at /Client/Sugar — interfaces incl. Client.Approver; Interfaces prop; wrong-interface filter reads → TypeError |
| n59-out-B4.txt | 541e2c42a9693ee0 | probe 4 v2: MC5 root walk, account0 (no interfaces), raw Client.Sugar introspection XML |
| n59-out-B5.txt | 9ab0b10c6ccf4f2e | probe 5: full server-side traceback of the None-encode TypeError |
| n59-out-B6.txt | 378c5181d230a0d3 | probe 6: ApproverChannelFilter under the CORRECT interface — 3 filters, first matches MucChannel/5 |
| scripts/ | — | the six probe scripts as run (pushed to the guests via SSH pipes) |

Source read for interpretation (on smarty, read-only):
`~/Build/Apps/scratch/d25-docstrings/src/sugar-0.122/src/jarabe/model/telepathyclient.py`
(163 lines; `_prop_getters` layout, `Get()` fall-through, `AddDispatchOperation`
success_cb-before-try shape).
