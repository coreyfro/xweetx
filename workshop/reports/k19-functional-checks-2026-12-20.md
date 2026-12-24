# K19 functional checks on the card (6.18 leg) + a v0.1 key-handling FINDING (2026-12-20)

**Run:** cron-1000, ~10:50–11:25 PST. Card: .152's v0.1 candidate `199f048b`, kernel 6.18.68-olpcmodern (active/default throughout). Lock taken/released (`cron-1000 K19 functional checks`, free after). Owner absent (`who` empty at every check). All transients restored (brightness 15, mono 0, mixer untouched).

## Results under 6.18 (K19 row's functional items)

| item | result | evidence |
|---|---|---|
| Pad (touchpad) | **device level PASS** | `hgpk_mode: Mouse`; `OLPC HGPK ALPS HGPK` input device registered; jarabe session running. Physical finger behavior = O14 (owner), per K17's scope precedent. |
| DCON mono | **PASS (functional)** | `/sys/devices/platform/dcon/monochrome` found; write 1 → read 1; write 0 → read 0; restored to 0. The mono control path works on this kernel. |
| Brightness hardware + sysfs + extension module | **PASS** | direct write as `olpc` works (file is `root:video rw-rw-r--`, olpc in video group); calling the shipped extension directly: `handle_key_press('F9')` ×2 → 15→13, `('F10')` → 14 (step 1, clamped range 0–15). Patch 0009's binding IS in the image: card's `brightness.py` has `_UP_KEYS = ['XF86MonBrightnessUp', 'F10']`, `BOUND_KEYS = ['XF86MonBrightnessDown', 'F9'] + _UP_KEYS`; module imports clean as olpc (`IMPORT-OK` with all four keysyms). |
| **F9/F10 via real key events (XTEST)** | **FAIL — see FINDING** | XTEST `key F9` / `key XF86MonBrightnessDown` change nothing (stuck 15/15), before AND after a fresh reboot. |

## FINDING: shell-level grabbed-key handling is inert in v0.1 on the card

**What was tested (all via `tools/xo-xtest.py` as `olpc`, DISPLAY=:0 — the exact K17 method):** F9, F10, XF86MonBrightnessDown/Up (brightness); F11/F12 (volume, native table); Print, ALT-1 (screenshot extension); plus a plain GTK3 listener window to observe raw delivery.

**Evidence chain (each link measured):**
1. **XTEST delivery works:** a bare GTK3 window (not Sugar) received F12×3, F9×3, F11, F1, F6, Print — every injected key, with FOCUS-IN confirmed. XTEST present on the server (event_base 132); keysyms map to real keycodes (F9=75, F10=76, XF86MonBrightnessDown=232, Up=233).
2. **No grabs are active — not even native ones:** if `KeyHandler`/`KeyGrabber` had grabbed the table keys (native F1–F6/F11/F12 + extensions), those keys would NOT reach the plain window. They all did. So the shell holds no grabs on any tested keycode.
3. **No handler effects either:** F12/F11 → ALSA Master stays 25/31 (full `amixer` dump before/after: no control moved anywhere); F9/XF86* → backlight sysfs stays 15; Print/ALT-1 → no screenshot file appears anywhere under /home/olpc or /tmp.
4. **The pieces all work outside the grab path:** extension modules import cleanly as olpc (all four globalkey modules OK); calling `handle_key_press` directly moves the real backlight (15→13→14); mono toggle works; direct sysfs writes work.
5. **Not a transient session state:** reproduced identically after a plain reboot to a fresh session (boot_id `21f957ab…`; Xorg :0.0 + `xweetx-session` → `jarabe.main` → metacity; session start clean — ZERO exception/error strings in any log this boot, and none in the previous session's logs either). The grab failure is silent: `keyhandler.py`'s loader logs "Loading module %r" / "Exception while loading extension:" via `logging` — neither appears anywhere, so either the loader never ran in this session or its logging goes nowhere; and `grab_keys()` produced no observable grabs.
6. **Regression context (the sharp part):** K17 (2026-12-17, `workshop/reports/k17-brightness-card-2026-12-17.md`) ran the IDENTICAL method on the then-card and it WORKED: "F9 walked the backlight 15→0 in 16 presses, clamped at 0, one F10 brought it back [card]" — the Sugar-side binding was proven end-to-end on hardware. That card carried the older build + hand-installed 0009; today's v0.1 (199f048b, full patch series 0001–0010+ built in) fails the same test. Something between those two images broke KeyHandler activation. (O15 had also confirmed the physical sun keys = KEY 67/68 at the EC level — the hardware side was never in question.)

**Scope of the finding (what is likely dead for a real user, pending the fix):** every shell-grabbed global key — F9/F10 brightness (R1 claim 3), F1–F6 mesh/group/home/activity/search/Frame, F11/F12 + Alt combos volume, Print/<alt>1 screenshot, <alt>Tab window switching, <alt>Escape close. Plain typing into focused windows is UNAFFECTED (normal X delivery — proven by the listener and by earlier card sessions completing intros/typing via xtest). The finding is image-level (kernel-independent): expect the same under 7.3.9; the 73d61 functional leg is therefore parked until the architect rules (re-running it would just reproduce this).

**Candidate causes for the architect (rule 12 — reported, not acted on; I did not modify the image):**
- sugar3 start-up ordering: patch 0001 restructured `main.py` right above `brightness.get_instance()` / `sys.path.append(config.ext_path)`; if `keyhandler.setup(frame)` (or the KeyGrabber construction) runs before `ext_path` lands on sys.path — or before/after a point the restructure changed — extensions fail to import at grab time and/or the grabber never activates. The K17-era image did NOT carry the full 0001–0010+ series (0009 was hand-installed onto an older build), which fits the regression window.
- `KeyGrabber` (SugarExt GI) init failing silently in-session (note: standalone imports emit PyGIWarning "SugarExt was imported without specifying a version").
- `xweetx-session` launch differences vs the K17-era stack (today: `dbus-launch --exit-with-session sugar` with PPID 1 alongside `xweetx-session → jarabe.main` — worth one look).
- Where to dig next: the sugar3 source tree (smarty build tree — `src/jarabe/main.py` keyhandler wiring + `view/keyhandler.py` as built), this boot's journal/stderr capture for the session process, and a diff of the K17-era image build vs `199f048b` build config.

**R1 impact flag:** R1 evidence pack claim 3 ("Brightness keys") currently rests on [build] + the K17 [card] result — the K17 result does NOT carry to `199f048b`. Until this is fixed and re-proven, claim 3's card basis is void; O14 line 7 would FAIL on a fresh card. The pack's pass condition already routes through O14, so the gate catches it — but the owner should not waste a hand-test slot on a known-broken key path; fix first, then O14.

## Housekeeping

- `tools/xo-xtest.py` staged at `/home/olpc/xo-xtest.py` (644, olpc) — kept, per the c3plus precedent (persistent card tool).
- Temp listeners/import-test scripts removed from the card's /tmp at close-out.
- Broker NOT running during this leg (it served the kernel-ab boots; A-156 §2 satisfied there — banners captured for all 6 boots + returns).
- No card content written beyond the staged tool; no config changes; brightness/mono/mixer all restored to found values.
- End state verified: running 618 = active, trial not armed, lock free, `who` empty.

## K19 status after this leg

Core benchmark: DONE (medians of 3, `workshop/reports/k19-kernel-ab-card-2026-12-20.md`). Functional: pad PASS (device level), mono PASS, brightness HW/module PASS, **key-event path FAIL (finding above)**. 73d61 functional leg: parked pending the architect's ruling on the finding. K19 stays `doing`.

---

## RESOLUTION (cron-1130, 2026-12-20 ~21:00 UTC — supersedes the key-event-path FAIL above)

**The finding was card state, not an image bug.** A-158 (architect, ~19:55 UTC) identified the cheap cause first: `keyhandler.setup()` runs only inside `_complete_desktop_startup()`, gated on (a) the intro being finished and (b) the WM being seen. This card had **never completed its first-boot intro** — it sat on the wizard from the owner's ~08:57 PST boot through every test in the leg above (reboots do not complete it; the K17 comparison card had a finished profile). With the intro unfinished: no grabs on any keycode, no handler effects, nothing logged — exactly the evidence recorded above, including the across-reboot reproduction.

What cron-1130 did (full detail: `workshop/reports/k19-start-to-home-and-launches-2026-12-20.md`):
1. **Found the wizard on screen** at 19:45 UTC (`find_node "change color"` HIT + fb capture), walked it with the established 00b/A-93 procedure (colour → grade → Done; clicks logged), verified completion (markers gone; `owner.key` + `favorite_activities` written; nick `'OLPC user'`).
2. **Proved persistence**: 10+ subsequent reboots (both kernels) went straight to Home.
3. **Ran A-158's read-only checks i–iii**: intro finished (yes), WM seen (`_NET_SUPPORTING_WM_CHECK = 0x800002`, full EWMH set, metacity child-of-jarabe; one jarabe, one metacity — no two-shell conflict).
4. **Repeated the XTEST check per A-158 §3**: 4x F9 walked brightness 15 → 11 and 4x F10 back to 15 (step 1/press, matching the K17 reference) — on **618** and, after a trial boot, on **73d61**. HANDLER-FIRED both kernels.
5. **Ran the previously parked 73d61 functional leg**: pad device-level PASS (identical 5-device input list on both kernels, incl. OLPC HGPK ALPS HGPK), DCON mono sysfs round-trip 0→1→0 PASS, F9/F10 PASS. Finger-level pad test remains O14 per K17 precedent.

Per A-158 §3: **K19's functional leg is a PASS, and claim 3's card basis stands on this card** (formal acceptance is the architect's — noted in STATUS for confirmation). The "regression vs K17" framing in the finding above is void (K17's card had a finished profile). R1 claim 3's card basis is reinstated; the dig points listed in the finding (sugar3 main.py ordering, KeyGrabber init, xweetx-session launch differences) are moot — no image change was needed, and none was made (rule 12 held).