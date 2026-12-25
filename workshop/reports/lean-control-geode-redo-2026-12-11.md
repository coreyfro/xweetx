# Lean control + geode redo — the capture loop was the problem (2026-12-11)

Instruction 37 follow-up to architect note **80e8031** (~01:40 UTC). The note
asked: fix `tools/xwdump.py`, run a **lean** fbdev control (no capture loop, no
HTTP server, only xolaunch), then branch. This session did exactly that, and the
branch resolved the open "geode never draws activities" question.

## 1. tools/xwdump.py fix (committed 777b38f)

Three real bugs, all found by testing on the XO:

1. **XWindowAttributes layout** (the note's point): the struct was too short and
   mis-ordered, so `XGetWindowAttributes` wrote past the buffer. Reordered to
   Xlib's i386 layout — `sizeof == 92` confirmed on the card — window ids passed
   as `c_ulong`.
2. **Inverted success check in `dump()`**: `XGetWindowAttributes` returns
   **non-zero on SUCCESS** (measured rc=1 on the root window). The guard
   `if ... != 0: return` bailed on every window, so the tool printed nothing and
   exited 0. Fixed to `== 0`.
3. **`XGetWindowProperty` Status is unreliable on this Xorg**: measured rc=0
   *even on success* (a window that HAS `_SUGAR_BUNDLE_ID` returned rc=0 with
   type=0x1f/nitems=26). `prop()` now keys off `actual_type_return` (0 => no such
   property) instead of the Status.

Verified: dumps the full home-view tree (33 windows) with `map_state`/pid/bundle,
parents before children, absolute geometry. This is what made the +30s window
probe below possible.

## 2. Lean fbdev control (devmem kernel, fbdev X)

Method per the note: no capture loop, no HTTP server, only xolaunch (no
`frame_dir`). Click Calculate icon (605,270) -> xolaunch watches for the
activity's own window. Single `xwd -root` at FOUND+30 and FOUND+90 (to the USB
drive), `/proc/<pid>/status` at +30, window-tree probe at +30.

| metric | value |
|---|---|
| 5a (click -> FOUND) | **29.5 s** |
| +30s / +90s viewport_mean | 133 / 133 (bar_p50 40) — Calculate's dark UI, not home (251/40) |
| /proc at +30 | State S (sleeping), 5 threads, 15 fds — alive |
| post-run | HOME (251/40) after stop + F3 |

**Visual confirmation** (`lean-fbdev-calculate-t30-2026-12-11.png`): fully
rendered Calculate — number pad 0-9, operators, display field, "All equations"
panel. Not a placeholder.

The loop-era numbers (fbdev1/fbdev2, ~50 s) are demoted to **load-era datapoints,
not 5a evidence** — the 2 s GetImage+gzip+USB-write loop roughly doubled 5a and
kept the activity from drawing. Clean 5a is ~25-30 s (matches the attempt-23
baseline of 25.1 s).

## 3. Geode lean redo (the branch the note directed)

The prior chat's finding — under geode the activity window is created (FOUND x6)
but the UI never draws, placeholder persists — was measured **under the capture
loop**. The note's branch: "If 5a is back near 25 s and the UI draws, the loop was
the problem. Redo the geode half the same lean way."

Switched to geode (removed `10-fbdev.conf`, `S40xorg restart`; GEODE driver, DCON
detected, 1200x900, /dev/mem present on the devmem kernel). Started the **modern**
attempt-23 chroot Sugar (`XO_SUGAR_TREE=modern xo-sugar-chroot start` — note the
default tree is `classic`; the bare `start` launches the wrong tree). Home view
drew (251/40). Then the same lean Calculate run:

| metric | value |
|---|---|
| 5a (click -> FOUND) | **29.3 s** (wid 0x01600002, pid 25795) |
| window probe at +30 | `0x01600002 abs=(0,0) 1200x900 map=viewable pid=25795 bun=org.laptop.Calculate name=Calculate Activity` — **viewable, full-screen, stacked ABOVE the launcher** (jarabe main at stack idx 0, Calculate at idx 3) |
| /proc at +30 | State S, 5 threads, 15 fds — alive |
| +30s / +90s viewport_mean | 133 / 133 (bar_p50 40) |
| post-run | HOME (251/40) |

**Visual confirmation** (`lean-geode-calculate-t30-2026-12-11.png`): fully
rendered Calculate — number pad, operators, display, "All equations" panel (with a
persisted `6*7 = 42`), Calculate toolbar. Not a placeholder.

**Geode draws activities under lean.** The 5b proxy the note asked for (probe's
map_state flipping to viewable) is satisfied: the Calculate window is viewable and
above the launcher at +30 s.

## 4. Conclusion + implication

- **The capture loop was the problem** — for fbdev (5a ~50 s -> ~29.5 s lean) and
  for geode (created-but-never-drew -> draws lean). The 433 MHz Geode's render
  path is starved by the 2 s capture loop. Correction (architect, Instruction 38,
2026-12-11): fbdev did not draw under the loop either (calcF1 frame at FOUND+20 s),
so the loop hurt BOTH drivers — do not read the fbdev 5a as proof it was less
affected. And 29.3 vs 29.5 s is one run each: it says "same", not "geode is faster".
- **No NoAccel check is needed** (the note: "only if geode still doesn't draw" —
  it does).
- Per the standing plan, **Instruction 33 (6.18 vs 7.3) should run under geode**
  now that geode draws activities.

## 5. Session-state note (for the record; branch not triggered)

The card runs a **double Sugar stack**: the card-OS keeper `/usr/bin/xweetx-session`
(pid 244, user olpc) auto-restarts a root `sugar-session` + `metacity` whenever X
comes up, alongside the chroot modern Sugar (jarabe + its own metacity). The root
stack's windows stay **unmapped** (it does not draw); the chroot Sugar is what
renders. This is pre-existing (Dec 8 experiment) and was **not** the cause of the
launch failure (the capture loop was), so the note's 618/session-state branch did
not trigger. Worth cleaning up before any "single session" timing claim.

Also noted: busybox `pkill -f` silently no-ops (no `-f`); the card httpd must be
killed by explicit pid. `xo-sugar-chroot` defaults to the **classic** tree — always
pass `XO_SUGAR_TREE=modern`.

## 6. Card state after this session

Restored to the pre-session default: **fbdev X** (`10-fbdev.conf` back in place,
`S40xorg restart`, fbdev_drv loaded) + **modern chroot Sugar** at the home view
(251/40, 10 procs). The geode switch is a documented conf-swap + restart if needed.

## Evidence

In-repo (this commit):
- `workshop/reports/lean-fbdev-calculate-t30-2026-12-11.png` (fbdev lean, rendered Calculate)
- `workshop/reports/lean-geode-calculate-t30-2026-12-11.png` (geode lean, rendered Calculate)
- `workshop/reports/geode-home-modern-2026-12-11.png` (geode home view, modern Sugar)

Also on the Pi at `~/Build/Apps/artifacts/` (same files) and on the card drive
`/mnt/xosugar-drive/ab37/`: `lean_t30.xwd`, `lean_t90.xwd` (geode), `lean_pre/post.xwd`,
`geode-home2.xwd`. Window-tree probe reproducible on the card with
`python /root/xwdump.py Calculate` (fixed tool, also in `tools/xwdump.py`).