# N4 FINAL candidate GREEN — v02chat + tap-to-click (A-67)

**Date:** 2026-12-15, finished 07:39:21 PST (launched 06:56:54 PST, 42.5 min — same as N8).
**Result:** GREEN — `build.sh exit 0` at 07:39:21 PST; inline postcheck 9/9 PASS, `n4 postcheck done rc=0`.

## The FINAL candidate (what O5 writes)

| | |
|---|---|
| Image | `output/sdimage-v02chat/beetx-v02chat-xo1.img` (smarty) |
| sha256 | `adeb4552bd20f5c94138bfdecba00848eb7a4e89e26f8bf8f4144ab0207370e4` |
| Preserved | `output/sdimage-v02chat-adeb4552/` (copy + `sha256sum -c` re-run inside the copy: OK) |
| Flavour | v02chat, FRESH=1 DEDICATED=1, tmux `n4-v02chat` (session killed after the run, rule 7) |
| Log | smarty `~/Build/Apps/build-logs/n4-v02chat-20261215.log` |
| Base | N8 candidate `b2013d03…` (GREEN 06:53, preserved `sdimage-v02chat-b2013d03/`) |
| Scope | N8 (0006 D13 CancelGetSecrets + hgpk kernel fix) **plus** A-67's tap-to-click, commit c7ef56b. NOT 0014 (K2 drop). |

## The A-67 image change (c7ef56b)

**(a) Kernel cmdline** — `psmouse.hgpk_mode=GlideSensor` appended to BOTH olpc.fth cmdlines
(normal and trial): psmouse is built in, so the cmdline is the single source of truth and rides
any boot; a kernel without the hgpk fix ignores the parameter harmlessly, so trial-kernel A/B
tests are unaffected. (A-67 said "the kernel command line"; covering both keeps one pointer
behaviour across boots — flagged as an FYI in the status, no decision needed.)

**(b) X InputClass snippet** — board/common/post-build.sh now writes
`/etc/X11/xorg.conf.d/20-hgpk-tap.conf` (gated on the geode driver's presence = XO-1 only,
same precedent as 10-fbdev.conf; the XO-4 image is unchanged):

```
Section "InputClass"
    Identifier "OLPC HGPK tap-to-click"
    MatchIsTouchpad "on"
    MatchProduct "OLPC HGPK"
    Option "Tapping" "1"
EndSection
```

### The device name, quoted per A-67: **"OLPC HGPK ALPS HGPK"**

A-67 asked for the exact X device name from the GlideSensor-mode `xinput list` capture, matched
on `MatchIsTouchpad "on"` plus a `MatchProduct` substring that really occurs in it. No separate
GlideSensor-mode capture file was saved from the K5 session, so the name is derived from the
driver source, which is deterministic and mode-invariant:

- psmouse-base.c sets the input device name as
  `devname = "<selected_proto->name> <vendor> <name>"` → `"OLPC HGPK"` (protocol description) +
  vendor + name.
- `hgpk_detect()` sets `vendor = "ALPS"` and `name = "HGPK"` in **every** mode (it runs before
  any mode selection), so the name is `OLPC HGPK ALPS HGPK` regardless of `hgpk_mode`.
- A runtime mode switch re-registers the device copying `old_input->name` (hgpk.c
  `hgpk_setup_input_device`), and a cold boot in GlideSensor mode takes the same devname.
- K5 saw exactly this name on the card (`psmouse serio1: hgpk: OLPC touchpad revision 0x50`,
  input device "OLPC HGPK ALPS HGPK", event4/xinput id 8), and after the runtime switch to
  GlideSensor the same xinput id kept the device (only the node changed, event4→event5).

`MatchProduct "OLPC HGPK"` is therefore a substring that really occurs in the name;
`MatchIsTouchpad "on"` scopes the section to the GlideSensor-classified pad only (libinput
classifies the mouse-mode device as a plain pointer, so a mouse-mode boot is untouched).
The card-side confirmation is the owner's O5 session: one finger tap on the pad, watch the
cursor click (and say whether the pointer feels as good as before — A-67: the risk is feel,
not correctness; if worse, (a)+(b) come back out).

## Postcheck evidence (log tail)

```
=== build.sh exit 0 (Tue Dec 15 03:39:21 PM UTC 2026) ===
--- n4 postcheck start Tue Dec 15 03:39:21 PM UTC 2026 ---
PASS: hgpk_init in built psmouse-base.c (N8 wiring)
PASS: .config.built carries linux-xo1-6
PASS: 0006 patch step in build log
PASS: CancelGetSecrets in target (D13)
PASS: image boot/olpc.fth: GlideSensor on both cmdlines (N4a)
PASS: 20-hgpk-tap.conf in rootfs: MatchIsTouchpad + MatchProduct OLPC HGPK + Tapping 1 (N4b)
PASS: nmcli present
PASS: nmtui present
beetx-v02chat-xo1.img: OK
PASS: sha256sum -c OK in-dir
adeb4552bd20f5c94138bfdecba00848eb7a4e89e26f8bf8f4144ab0207370e4  beetx-v02chat-xo1.img
--- n4 postcheck done rc=0 Tue Dec 15 03:39:22 PM UTC 2026 ---
```

The two N4-specific lines are new for this candidate: the image's own `input/boot/olpc.fth`
carries the parameter on both cmdlines, and the rootfs carries the tap snippet with the right
match lines. The N8 proofs (hgpk_init in the built kernel, linux-xo1-6 wiring, D13 in the
target) all survive the FRESH rebuild.

## Timeline

- 06:53:05 N8 attempt 2 GREEN (candidate b2013d03, preserved).
- 06:56:54 N4 launched (guards: GlideSensor ×2 + tap snippet + LIVE defconfig wiring + 0006 A-66 marker).
- 07:39:21 N4 GREEN; postcheck 9/9 PASS; image preserved as `sdimage-v02chat-adeb4552`.

## What happens next

- **O5** (owner, when convenient): write N4 `adeb4552…` to a card — ONE card with everything:
  0006 CancelGetSecrets + the hgpk kernel fix + GlideSensor tap-to-click. Then: try tapping and
  say whether the pointer feels as good as before. The 43701aae write line stands until this
  card is written.
- Card tests riding that session: the D13 >120 s dialog test (start a join, wait past 120 s,
  the Key Dialog must close itself; a second join must work) and the physical finger-tap check.
- smarty disk: 95% / 50 G free after the second preserve — fine for now; worth an owner glance
  if another FRESH candidate is queued (N7).