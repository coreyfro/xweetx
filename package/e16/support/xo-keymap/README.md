# XO keymap for the E16 desktop session (WP-10 / N23)

What this is, what is grounded, what is not yet verified, and how activation
is meant to work. Written by Hermes (cron-1800), 2026-12-16, for the
architect's review.

## Mechanism (grounded in the 1.0.32 source)

E16 reads its key/button bindings from `bindings.cfg` in the user's config
directory (`~/.e16/bindings.cfg`; src/aclass.c:873 builds the path from
`EDirUserConf()`, aclass.c:1145 loads it at startup). The format is plain
text, documented at the top of upstream's own `config/bindings.cfg`:

    KeyDown <modifiers> <key> <action>

Modifiers: `-` none, `*` any, `A` Alt, `C` Ctrl, `S` Shift, `W` Windows
(modifier 4). The `bindings.cfg` shipped here is **upstream's default
bindings verbatim** (122 lines, unmodified) **plus one additive proposal at
the end**, clearly marked.

## What is grounded vs. what is not

Grounded:

- F1-F12 reach X on the XO-1: docs/HANDTEST-v0.1.md (architect,
  2026-12-16) documents F1/F3/F6 as working Sugar keys on the same machine.
- xterm is in the image (board/common/packages.fragment, BR2_PACKAGE_XTERM=y).
- Tap-to-click on the HGPK pad works (A-67 / K5; 20-hgpk-tap.conf in
  board/common/post-build.sh).
- Upstream's default bindings use Alt/Ctrl/Shift + F-keys and mouse buttons
  -- all reachable through the stock X map, none removed here.

NOT grounded (needs hardware; the card lane is owned by the TUI session,
A-93, so nothing here is verified on an XO yet):

- Which physical keys the XO-1's special key row actually produces in X
  (keycodes/keysyms). A web search found no authoritative documentation
  (2026-12-16). Until measured, no binding here depends on them.
- Whether the XO-1 keyboard has a Windows/Super key (the `W` modifier).
  Upstream defaults do not use `W`; neither does the proposal.
- Middle-button availability on the pad (upstream binds its menus to
  buttons 2/3 heavily). libinput click-method / two-finger behaviour on the
  HGPK pad is unmeasured in a non-Sugar session.

## The one proposal

    KeyDown   CA      T exec xterm     # PROPOSED

Terminal access is the main thing a fallback desktop session needs beyond
window management, and Ctrl+Alt+T is unbound upstream (upstream uses
Ctrl+Alt+Insert for keyboards with an Insert key; whether the XO-1 keyboard
has one is itself unverified).

## Activation (the architect's call -- nothing here is wired up)

The files ship inert under /usr/share/xweetx/e16-xo-keymap/ (installed by
package/e16/e16.mk only when BR2_PACKAGE_E16=y, i.e. in the scratch flavour
only -- no shipped image changes). Options:

1. Copy bindings.cfg into the session user's ~/.e16/ from xweetx-session's
   "desktop" branch before exec'ing e16 (first-run copy preserves later
   user edits).
2. A post-build step gated on /usr/bin/e16 existing (rejected here:
   post-build.sh is shared by every flavour).
3. Leave manual: the desktop session is a fallback/dev environment; an
   operator can copy the file over SSH.

## Verification plan (when the card lane frees up)

1. Boot an E16-enabled tree on an XO-1, start the desktop session, run
   `xev`, press every key including the special row -- record
   keycode/keysym pairs.
2. Test middle-click / two-finger tap on the pad; record what E16's button
   bindings receive.
3. Confirm Ctrl+Alt+T opens xterm; adjust bindings.cfg if the XO's layout
   demands it.
4. Then (and only then) mark the proposal VERIFIED and wire activation per
   the architect's choice.