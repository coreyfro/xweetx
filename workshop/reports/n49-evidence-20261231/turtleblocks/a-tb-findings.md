# N49 — TurtleBlocks (2026-12-31, clean re-measure)

## Verdict: ACTIVITY DOES NOT START — crash before any window; sharing moot.

## Mechanism (evidence in a-tb-crash-traceback.txt)
1. `TurtleArtActivity.__init__` (TurtleArtActivity.py:91-95) wraps
   `super().__init__(handle)` in `try/except dbus.exceptions.DBusException`
   and SWALLOWS the error (logs it only).
2. During launch a D-Bus **NoReply** is raised inside `Activity.__init__`
   (log line: `ERROR turtleart-activity: org.freedesktop.DBus.Error.NoReply`).
3. The aborted super().__init__ never reaches toolkit activity.py:468
   (`self._stop_buttons = []`).
4. Because the exception is swallowed, __init__ continues; at line 122
   `_setup_extra_controls()` -> `StopButton(self)` -> `add_stop_button`
   (toolkit activity.py:485) -> `AttributeError: '_stop_buttons'` -> process
   dies before a window exists.

## Control
Calculate launched fine in the same VM session minutes later (frame
"Actividad Calcular" in AT-SPI), and Paint launched earlier — so the NoReply
is TurtleBlocks-specific (something in its handle/Activity.__init__ path),
not a missing VM service.

## max_participants
TurtleBlocks.activity/activity.info declares NO max_participants (toolkit
default applies) — but the button is never reachable because the activity
crashes first.

## This is A-226's "TurtleBlocks end-to-end fail", mechanism now pinned.
Fix options (architect's call, rule 12):
(a) activity side: re-raise instead of swallowing (fail loud), or move
    StopButton registration after full init;
(b) find why the D-Bus call in Activity.__init__ gets NoReply for this
    activity on this image (handle? extra service?);
(c) image/package: patch TurtleArtActivity.py (our package patch path).
No change made — reported only.
