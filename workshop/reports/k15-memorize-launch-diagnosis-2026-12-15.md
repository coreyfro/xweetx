# K15 — Memorize launch diagnosis: a jarabe relaunch-path crash on a stale/None window, NOT an activity bug

**Run:** cron-2300 · 2026-12-15 ~23:00 PST
**Card:** .152, O1 card `adeb4552…`, bootid `8ec54dd0…` (unchanged all run — the N14 card has NOT been written; O11 pending). Rule 8 identity PASS (i586 · `/usr/sbin/xo-kernel` present · 192.168.3.152).
**Method:** read-only analysis of existing on-card logs + the v02chat sugar3 source on smarty. No lock taken, no card state changed.

## The question (K15, per A-78)
> "Memorize, find why no clean launch (launch log + jarabe log; is it our harness or the activity?)"

## Short answer
**It is not the activity.** Memorize launches and runs correctly on this card. The "no clean launch" is a **jarabe (Sugar shell) crash in the Journal resume/relaunch path** — `misc.py:287` calls `.activate()` on a window that is `None` — triggered by **stale/half-initialised activity records** left behind by inconsistent teardowns (a harness/workflow condition). Memorize is the victim, not the cause.

## Evidence

### 1 · Memorize runs to completion on this card (launch logs)
On-card `/home/olpc/.sugar/default/logs/` (copied read-only to `workshop/reports/k15-memorize-evidence-2026-12-15/`, sha256 verified equal on both ends):

| file | sha256 (first 8) | content |
|---|---|---|
| `org.laptop.Memorize-1.log` | `5caf2f25` | benign AT-SPI warning, then **"Normal successful completion, pid 1903 activity_id 12d6ad75…"** (21:13:35) |
| `org.laptop.Memorize-2.log` | `acedbba9` | **"Normal successful completion, pid 2033"** |
| `org.laptop.Memorize-3.log` | `99750e56` | "Terminated by signal 15, pid 10758" — the K11-sweep orphan cron-1900 had to TERM |

"Normal successful completion" = the activity exited cleanly (code 0). Memorize is not crashing on this card.

### 2 · The actual failure is a `None`-window crash in jarabe's relaunch path (jarabe log)
`shell.log` records the crash, repeatedly, from **three different Journal entry points** (list-view icon click, Journal-toolbox Resume button, Journal key-press) — i.e. the **shared** resume path, not anything Memorize-specific:

```
Traceback (most recent call last):
  File ".../jarabe/journal/listview.py", line 772, in _key_press_event_cb
  File ".../jarabe/journal/listview.py", line 877, in __icon_clicked_cb
  File ".../jarabe/journal/misc.py", line 256, in resume
  File ".../jarabe/journal/misc.py", line 217, in launch_activity
  File ".../jarabe/journal/misc.py", line 287, in launch
AttributeError: 'NoneType' object has no attribute 'activate'
```

Pinned to the exact source the card runs (v02chat tree, `sugar3-0.122/src/jarabe/journal/misc.py`, on smarty):

```python
# lines 284-288
activity = shell_model.get_activity_by_id(activity_id)
if activity is not None:
    logging.debug('re-launch %r', activity.get_window())
    activity.get_window().activate(Gtk.get_current_event_time())   # <-- line 287
    return
```

`get_activity_by_id()` returned a record (so we take the "re-launch / bring-to-front" branch), but **`activity.get_window()` is `None`**, so `.activate()` raises. The shell assumes "an activity record with this id exists ⇒ its window exists," which is false during teardown races and half-initialised launches.

### 3 · Correlated shell errors confirm a stale/unregistered activity service
The same `shell.log` window shows, interleaved:
- `ERROR root: Launcher was not registered for <activity_id>` (×several)
- `ERROR root: set_active() failed: org.freedesktop.DBus.Error.ServiceUnknown: The name :1.x was not provided by any .service files`
- `ERROR dbus.proxies: Introspect error on :1.68:/org/laptop/Activity/...: NoReply`

The activity's D-Bus launcher/service is absent or half-registered at the moment the shell tries to reactivate it — the stale-record condition above.

### 4 · It is general, not Memorize-specific
K11 (cron-1900) already found **all** of Chat/Maze/Paint/Write needed TWO click+Return attempts ("the first is consistently a no-op") — the same resume-path flakiness. Memorize was simply the one whose four K11 attempts all landed on first-try crashes / mis-targeted clicks (the Journal reorders on launch, so row estimates went stale). Its earlier orphan (Memorize-3, SIGTERM) is exactly the kind of half-torn-down instance that leaves a stale record behind.

### 5 · Memorize has rendered cleanly before
`workshop/reports/activities-attempt23-2026-12-10.md`: "On attempt 23 Memorize **launches, draws its full 4×4 card-grid UI, and stays up**" (pid 6584, window found). The activity is capable of a clean render; nothing in the current image regressed it.

## Mechanism (one paragraph)
Resuming a Journal entry calls `resume() → launch_activity() → launch()`. `launch()` looks up the entry's stored `activity_id` in the shell model. If a record with that id exists — even a stale one whose window was destroyed or never mapped (left by an orphaned/TERM'd prior instance, or a launcher placeholder mid-registration) — jarabe takes the "re-launch" branch and calls `.activate()` on `get_window()`, which is `None` → `AttributeError`. The exception is logged to `shell.log`; the user-visible result is a no-op click or a "Memorize failed to start" alert (K11 saw both across attempts). A retry succeeds once the stale record is pruned or the fresh-launch branch is taken — matching K11's "needs 2 attempts."

## Classification
- **Not the activity.** Memorize is healthy (runs to completion; rendered cleanly on attempt 23).
- **A jarabe (sugar3 0.122) robustness bug** in the Journal resume/relaunch path: `misc.py:287` has no `None`-window guard.
- **Exposed/aggravated by harness workflow:** inconsistent teardowns (K11 finding (d)) leave orphaned/half-initialised instances whose stale records then break later resume attempts.

## Recommendation
- **For testing (no change needed):** the established workaround — launch, treat a first attempt as a possible no-op, retry, and verify via framebuffer capture + `ps` (not `xwaitwin`) — is sufficient and is what K10/K11 already do. Memorize needs no special handling beyond this.
- **Candidate fix row (architect's call — image/source change, rule 12):** guard `misc.py:287`, e.g. take the re-launch branch only when `activity.get_window()` is not `None`; otherwise fall through to the fresh-launch path (and/or prune the stale record). One-line-class, removes the first-try no-op for **every** activity. Not implemented here (sugar3 source = architect's domain).
- **Optional on-card confirmation:** a single live Memorize launch capturing the clean 4×4 grid render is available as a follow-up if airtight on-card evidence is wanted; the diagnosis above already answers the asked question from existing logs.

## K15 second half — Read sub-task: DEFERRED, flagged (not attempted)
"Put a real PDF in the Journal (`copy-to-journal`, mime `application/pdf`) and open it." No `copy-to-journal` mechanism/tool exists in the repo (`tools/`, `scripts/` searched — none) and no safe Journal-injection path is established on the card. Manual datastore surgery risks Journal corruption and is not wise unattended at night. **Flagged for the architect** (see status): point to an existing copy-to-journal mechanism, or authorise building a careful Journal-injection tool. Not attempted this run.

## Scope / hygiene
- Read-only throughout; **no lock taken, no card state changed**; bootid `8ec54dd0…` identical before/after.
- Evidence copied out read-only; sha256 equal on both ends; `shell.log` scanned — **no passphrase/secret material** (0 matches for psk/passphrase/wpa/xweetx-test).
- K14 untouched (still blocked on O11 — owner writes the N14 card — plus the open KeyDialog self-timeout question).