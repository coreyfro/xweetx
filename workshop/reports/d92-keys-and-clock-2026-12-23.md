# D92 — Keys and clock: what v0.1 can claim (A-215; OLPC-QOL #19, #21, #33)

**Run:** cron-1930, 2026-12-22 ~19:50–20:05 PST. Desk only, per the row. **Sources (all evidence, no card access, nothing changed):** the shipped image's own tree `output/xo1-v02chat/target/` on smarty (jarabe 0.122 sources from `build/sugar3-0.122/`, the globalkey extensions as shipped, xkb files, init scripts, `/etc/chrony.conf`, `/usr/sbin/xo-kernel`), our patch set (`patches/global/sugar3/`), the D91 report, and `xo-kernel.conf`. Output filename per the row: this file feeds D79's claim table.

## Verdict summary — claim / no-claim lines for D79

| # | Item | Claim line for v0.1 |
|---|---|---|
| 1 | Brightness (sun) keys | **Claim: work.** Raw F9/F10 (no DMI → OLPC OS's hwdb never applied); bound by our patch 0009 + the shipped brightness extension. Hardware-proven already (owner bench 12-22, HANDTEST 7). |
| 2 | Volume keys | **Claim: work (code + library level proven, D91).** Raw F11/F12 bound in the shell table; any press at non-zero volume also unmutes. Physical keypress → keysym is the one link left; HANDTEST 7b (owner, 12-23) is the hardware proof. |
| 3 | Screenshot | **Claim: Alt+1 and Print both take a screenshot to the Journal** (shipped globalkey/screenshot.py); HANDTEST 8a/8b exercises it. |
| 4 | Switch activity | **Claim: Alt+Tab = next, Alt+Shift+Tab = previous** (shell table + TabbingHandler, grabbed globally). |
| 5 | Close activity | **Claim: Alt+Escape closes the window.** **Ctrl+Q does NOTHING** — no binding anywhere in the shell (see §2). D79 must not imply Ctrl+Q works. |
| 6 | Other special keys (QOL #19) | **No-claim: most XO-1-only keys do nothing in v0.1** — search key, gear key (fn+space), frame key (top-right), overlay key, fn+search, the square/tick/X game modifiers, and the five chassis frame buttons. Reasons and evidence in §1/§4. Hardware look stays v0.2, exactly as QOL #19 planned. |
| 7 | O game key | **Claim: holding the O game key at power-on boots the other first-class kernel** (manual rescue; firmware-level, works whichever kernel is active — FIRST_CLASS "618 74"). Code + design verified (xo-kernel.sh header, A-127/N31); independent of the X keymap question below. |
| 8 | Language key | **No-claim: the XO-1 has no dedicated language key in our keymap** (the olpc xkb model defines none). Layout switching exists via Sugar's keyboard settings (gsettings `layouts`, jarabe/model/keyboard.py:41-51); keyboard layout **from factory data** remains missing → v0.2 (QOL #24). |
| 9 | Clock over network (QOL #33) | **Claim: yes, by construction — desk-verified.** chrony 4.8 (GPL-2.0) runs from boot (S49chronyd), `makestep 1 -1` steps the clock whenever it is >1 s off — at any time, not just at start — `rtcsync` keeps the hardware clock right (kernel 11-minute mode), and the NetworkManager dispatcher re-triggers chrony (`chronyc online` + `refresh`) whenever a connection comes up or DHCP changes. Needs: Wi-Fi associated + pool.ntp.org reachable (or a local server added — the config comments document the classroom-hotspot case). Live timing on hardware not measured; the config's own comment records why the step-anytime design matters: XOs come up with a January 2013 clock. |

## 1. The key table (QOL #19: every special key, its code, its binding, or "does nothing")

How keys reach Sugar on the XO-1 in our image: EC → atkbd → Linux keycode → X keymap → keysym → jarabe `KeyGrabber` (grabs every `_actions_table` key at startup) → action, plus the `globalkey/` extensions loaded by `KeyHandler.__init__` (bound keys must not collide with the table — enforced with a ValueError).

**Keys with a working path:**

| Physical key | What it sends | Keysym(s) | Binding (source) |
|---|---|---|---|
| Sun keys (brightness ↓/↑) | raw F9 / F10 (no DMI → no hwdb mapping; patch 0009 message + brightness.py comment) | F9, F10 (+ XF86MonBrightness* on standard keyboards) | `globalkey/brightness.py` (our patch 0009) → brightness model, clamped |
| Volume keys (↓/↑) | raw F11 / F12 (patch 0009 message; D91) | F11, F12 (+ XF86Audio*, alt min/max) | `_actions_table` → volume ∓10, clamp 0–100, unmute on press (D91) |
| Print / SysRq | standard scan code | Print | `globalkey/screenshot.py` → `take_screenshot()` |
| Any F1–F6 | standard | F1…F6 | table: zoom_mesh / zoom_group / zoom_home / zoom_activity / open_search / frame (F1–F6 also fire under modal dialogs — `_non_modal_action_keys`) |
| Alt+Tab / Alt+Shift+Tab | standard | — | table → next_window / previous_window (TabbingHandler, MOD1) |
| Alt+Escape | standard | — | table → close_window |
| Alt+Shift+F / M / O / Q / D / S / H / V | standard | — | table: frame / control panel / search / logout / dump_ui_tree; extensions: speech (`<alt><shift>s`), view help (`<alt><shift>h`), view source (`<alt><shift>v`) |
| XF86MenuKB / XF86WebCam / XF86Search | (XO-1 hardware generates none of these until D96's udev rule lands — the kernel drops its own keys; A-339, corrected 2026-12-28. Standard keyboards only for now.) | — | table: frame / open_search / open_search |
| **O game key, held at power-on** | EC/firmware level, before any OS | — | Open Firmware boots the alternate slot = the other FIRST_CLASS kernel (xo-kernel.sh header lines 20–24; trial flag = CMOS 0x82 'A'; OFw writes 'N' back after) |

**Keys that DO NOTHING in v0.1 (the explicit list QOL #19 asked for):**

| Physical key | Why it does nothing |
|---|---|
| Search key (I220) | The olpc xkb model would map it to XF86Search (which the table binds to open_search) — **but nothing in the image selects the olpc X keymap model** (no XkbModel in /etc or xorg.conf.d; Sugar's keyboard module sets layouts only, not the model; xkb `symbols/olpc` is present but inert). **Corrected 2026-12-28 (A-339): the key never reaches X at all** — the kernel's atkbd drops its code (translated 0xf9 → ATKBD_KEY_UNKNOWN, "Unknown key pressed"; our 12-06 serial log shows it). The keysym question only arises once the key is named (D96's udev rule). F5 on any keyboard does open_search instead. |
| Gear key (fn+space, I236), frame key top-right (I147), overlay key (I224), fn+search (I221) | **Corrected 2026-12-28 (A-339): the kernel drops these keys before X** (gear 0xd6, overlay 0xee/0xe4, fn+search 0xf8 → unknown; frame 0xdd reaches X as KEY_COMPOSE → X 135, not I147). The model question is secondary — and even if the olpc model were applied, XF86Start / XF86TaskPane / XF86Messenger / XF86Meeting have **zero bindings** in jarabe sources or the extensions (grep over the whole shipped tree: no hits). |
| Game-key modifiers square/tick/X (KP_Home/End/Next → Mod1/Mod3/Mod5 per compat/olpc) | Model not applied → no virtual modifiers at X level. (The O game key's rescue role is firmware-level and unaffected — see table above.) |
| Five chassis frame buttons | No handling path found anywhere in the image: no driver in the vanilla 6.18/7.4 kernels, no xkb entries, no shell or extension bindings. (N46's "frame button" evidence was the ActivityToolbar UI widget, not hardware.) Expected: nothing. v0.2 hardware look per QOL #19. |
| Ctrl+Q | Not bound — see §2. |
| "Language key" | Does not exist on this keyboard in our keymap — see verdict #8. |

## 2. Ctrl+Q and Alt+Tab (QOL #21, desk check)

- **Alt+Tab**: bound twice over — `_actions_table['<alt>Tab'] = 'next_window'` (grabbed globally via `SugarExt.KeyGrabber.grab_keys`) and TabbingHandler on MOD1; `<alt><shift>Tab` = previous_window. **Works by construction**; hardware feel is a hand-test matter.
- **Ctrl+Q**: searched the full shipped sugar3 source (`*.py`, all of jarabe) plus every globalkey extension: **no binding anywhere**. The shell's close-activity shortcut is **Alt+Escape** (`close_window`). Individual activities may bind their own keys — out of this row's scope (the row scopes to keyhandler + globalkey extensions). D79 phrasing: "Close activity: Alt+Escape (Ctrl+Q is not bound in v0.1)."

## 3. Clock over the network (QOL #33)

- Built in: `BR2_PACKAGE_CHRONY=y` in `configs/xo1_defconfig`, `configs/xo4_defconfig`, and `board/common/packages.fragment`; manifest row: chrony 4.8, GPL-2.0. No ntpd/systemd-timesyncd in the image (nothing competing).
- Starts at boot: `/etc/init.d/S49chronyd` (start-stop-daemon; `/etc/default/chronyd` absent → no extra args → `/etc/chrony.conf` governs).
- `/etc/chrony.conf` (shipped): `pool pool.ntp.org iburst`; `makestep 1 -1` — step the clock whenever it is more than a second off, at any time, unlimited corrections (the comment records why: XOs come up with a January 2013 firmware RTC, so the first correction can be years); `rtcsync` — kernel 11-minute mode keeps the hardware clock right so the next boot starts close; `driftfile /var/lib/chrony/drift`. Comment also documents the classroom case: add a local server (e.g. `server 10.42.0.1 iburst`) when the hotspot has no internet.
- Network-event hook: `/etc/NetworkManager/dispatcher.d/50-chrony` — on `up|dhcp4-change|dhcp6-change|connectivity-change` runs `chronyc online` + `chronyc refresh` (re-resolves the pool; avoids chrony waiting out its retry back-off when the network comes up late). Wi-Fi stack present: S45NetworkManager + wpa_supplicant.
- **What it needs**: an associated Wi-Fi network with DNS + NTP reachability (or a configured local server). **What we can claim**: "the clock is set over the network" — by construction, desk-verified end to end in the image. **What we cannot claim yet**: a measured correction on hardware (no chronyd log from a real boot session); if the owner wants it, one `chronyc tracking`/`sources` read on .152 during a future boot window closes it.

## 4. Fixes / questions

None. No one-line bug found (the row's only fix allowance), so nothing to ask: the unbound keys are absence-of-feature, and QOL #19 already defers the hardware look to v0.2. The two facts worth carrying into D79's phrasing: **Ctrl+Q does nothing** (Alt+Escape closes) and **the XO-1-only keys (search/gear/frame-top-right/overlay/game modifiers/chassis frame buttons) do nothing in v0.1** — while the O game key's power-on rescue and the F9–F12 brightness/volume paths do work.