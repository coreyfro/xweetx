# D51 — the rest of WP-10: "Switch to Desktop" (Sugar side) + "Back to Sugar" (E16 side)

2026-12-18, cron-1830 run. TASKS row D51 (A-118 ⑤, order D50→D52→D51; D50 ✓
cron-1700, D52 ✓ cron-1800). SPEC section 9: *"In XWEETX: a control-panel
section 'Switch to Desktop'. … Either one writes the choice to
~/.config/xweetx/session and swaps the interface: a session restart
(seconds), never a hardware reboot."* The launcher half
(/usr/bin/xweetx-session + scripts/test-xweetx-session.sh) has been done
since 2026-12-06 (WP-10); this row is the two UI halves.

## 1. What landed

### Sugar side — `patches/ask/sugar3-0013-switch-to-desktop-control-panel-section.patch`

A new control-panel section, `extensions/cpsection/switchsession/`, in the
house section pattern (__init__.py CLASS/ICON/TITLE/KEYWORDS + view.py +
model.py + its own Makefile.am; parent SUBDIRS gains `switchsession`,
alphabetical):

- **model.py** reads/writes `~/.config/xweetx/session` — the file
  xweetx-session reads at every session start ("xweetx" | "desktop";
  missing/unknown → the launcher default, same semantics as the launcher's
  `choice()`). `XWEETX_SESSION_FILE` overrides the path for headless tests
  (the override convention D33's XO_SYSFS established). `set_session`
  validates against the launcher's two valid values.
- **view.py** shows the current choice and explains the switch; `apply()`
  writes "desktop". The section sets `needs_restart = True` with a custom
  `restart_msg`, so accepting runs the control panel's **existing restart
  flow** (gui.py `__accept_clicked_cb` → restart alert → "Restart now" →
  `get_session_manager().logout()` → XSMP logout → `Gtk.main_quit()` →
  sugar exits → `dbus-launch --exit-with-session` exits → the launcher
  starts the choice the file now names). That logout path is the same one
  the Network and Date & Time sections already use — nothing new in the
  session machinery. "Cancel changes" restores the previous choice via the
  ModelWrapper undo; "Later" leaves the file written (the switch then
  applies at the next session end — the launcher reads the file on every
  start).
- **ICON** = `image-x-generic` — the generic freedesktop name the
  Background section already uses, guaranteed to render in the image; swap
  for a dedicated icon if artwork ever adds one (§5).

Stays under `patches/ask/`: no build tooling reads it, so no flavour enables
it before R1 (D51 acceptance).

### E16 side — `package/e16/support/xweetx-session/` (+ e16.mk hook)

The mirror-image half, following the N23 XO-keymap precedent exactly (inert
data inside the e16 package, installed only where E16 is enabled — today the
scratch flavour v02chate16, no SD image cut from it):

- **`xweetx-back-to-sugar`** → `/usr/bin/xweetx-back-to-sugar` (0755):
  writes the choice (`xweetx`), then ends the desktop session. Ending E16:
  e16 1.0.32 ships **no command-line client** (only binary: `e16`;
  src/Makefile.am `bin_PROGRAMS = e16`) and installs **no signal handler**
  (src/main.c), so SIGTERM via a `/proc` comm scan IS its "exit immediately"
  — what its IPC `exit` command does. Reaching that IPC needs an X
  client-message sender (src/comms.c `ClientHandleComms` → `IpcExecReply`,
  how epplets talk to E16), which we do not ship; a Python/Gdk helper would
  be too heavy for a 256 MB XO. The `/proc` scan needs no procps/pkill
  (the image's busybox may or may not carry them) and matches exactly
  ("e16" ≪ the 15-char comm limit). `dbus-launch --exit-with-session` exits
  with it; xweetx-session counts the end as normal (ran > FAIL_SECONDS) and
  restarts on the new choice — the same contract the launcher test covers.
- **`xweetx.menu`** → `/usr/share/xweetx/e16-session/xweetx.menu`: flat-file
  menu fragment carrying **"Back to Sugar"**. Format verified against e16
  1.0.32 sources: `FillFlatFileMenu` (src/menus-misc.c) — first line
  `"Title" "STYLE"`, items `"text" NULL exec "<command>"`; the `exec` form
  matches the upstream generator `scripts/e_gen_menu` (`"{n}" NULL exec
  "{p}"`).
- **`e16.mk`**: `E16_INSTALL_XWEETX_SESSION` post-install hook (the N23
  POST_INSTALL_TARGET_HOOKS pattern — not `INSTALL_TARGET_CMDS +=`, whose
  tab trap killed N23 attempt 2). Real tabs verified with `cat -A`.
- **INERT until activation**: E16 resolves menus through `FindFile(name,
  Mode.theme.path, FILE_TYPE_MENU)` (src/menus-misc.c:385); for menus,
  `fprm[2]` in src/config.c searches (where "UuEt", subdir "menus"):
  `<user conf>/menus/`, `<user conf>/`, `$(ENLIGHTENMENT_ROOT)/menus/`,
  `<theme dir>/`. A found file still needs a menu to REFERENCE it. Both
  activation routes (system: move the INSTALL line to EROOT/menus + root-menu
  reference; user: olpc's ~/.e16/menus/) are written up in
  `support/xweetx-session/README.md` — activation is the architect's call,
  same convention as the keymap. No fragment change was needed: v02chate16
  already selects e16, and the data rides the package hook.

### Naming note

SPEC §9 calls the desktop-side entry **"Switch to XWEETX"**; WP-10 and the
D51 row call it **"Back to Sugar"**. The label follows D51/WP-10 (newer);
one-line rename in xweetx.menu if the architect prefers the SPEC string.

### Scope note — the choice file IS the boot default

SPEC §9 also lists a "Start in: XWEETX / Desktop" boot-default setting. The
launcher has a single choice file that serves both roles (read at every
start), so this section's write doubles as the boot-default change. Kept to
D51's scope (the switch); the "Start in" setting is a follow-up if the
architect wants it spelled out in the UI.

## 2. Verification

Patch (against pristine v0.122 = the repo's own pin, dl cache
`v0.122.tar.gz`, smarty `~/d51/verify*`):

- `git apply --check` clean; `git am` clean; `patch -p1` clean (fresh
  extraction each time); py_compile ×3 OK (smarty python 3.14.8 = guest-
  matched); `diff -r` tree-identical between the git-am and patch-p1 results
  (excluding __pycache__); SUBDIRS line carries `switchsession`. The
  **installed** copy (patches/ask/) re-verified the same way after install.

Headless section rig — `workshop/reports/d51-evidence/test-d51-switch-session.py`
(D33 precedent; agent, Xvfb + python3-gi 3.50, GTK3; stubbed sugar3 +
jarabe-model/config modules, REAL gui.py/toolbar.py/sectionview.py loaded
from pristine v0.122, patched cpsection tree): **12/12 PASS** (output
`workshop/reports/d51-evidence/test-output-2026-12-18.txt`):

- T1 section metadata (CLASS/ICON/TITLE/KEYWORDS).
- T2 **the real `ControlPanel._get_options` discovers the section** (title,
  icon, CLASS string — gui stores the CLASS string; the view module import
  happens in `show_section_view`, same as every section). The rig also
  exercised gui.py's per-section exception isolation for real: aboutme and
  backup fail to import under the minimal stubs (sugar3.profile /
  sugar3.graphics.xocolor), get logged and skipped, the rest load — the
  failure mode a broken section would hit cannot take the panel down.
- T3a–e model round-trip: missing file → default; write/read; unknown value
  → default; `set_session` rejects unknown values.
- T4 the REAL `ModelWrapper` snapshot/undo over the model module.
- T5/T5b the view builds under Xvfb, shows "Current session: XWEETX
  (Sugar)", `needs_restart` + `restart_msg` set (the logout path is offered).
- T6a/b `apply()` writes desktop; `undo()` restores the previous choice.

Launcher contract — `scripts/test-xweetx-session.sh`: **8/8 PASS under dash
(sh)** and **8/8 PASS under BusyBox 1.37 ash** (outputs
`workshop/reports/d51-evidence/launcher-{sh,ash}.txt`). The ash run needs an applet
shim on this Pi (busybox is a single multi-call binary, no standalone
`ash`): PATH shim `ash → /bin/busybox`, then
`PATH=…:$PWD/bin busybox ash scripts/test-xweetx-session.sh ash` — the
launcher itself runs under ash, which is what the XO image uses. (The
first ash attempt failed for exactly this environment reason — fake
sessions never launched — not a launcher issue.)

Helper functional test (agent): with a fake `e16` process (a `sleep` copy
named e16, comm-verified) — choice file written (`xweetx\n`), the process
terminated, no leftovers; with nothing running — clear stderr note, rc=0,
choice still applies at the next session start. `sh -n` + `busybox ash -n`
clean.

## 3. Board state after this row

DESK had D51 as the last open non-gated item (G1 "After v0.1"-gated; D50/D52
done this cycle). With D51 done, the DESK queue empties again → QUEUE LOW
persists (next-task.py: DESK 1 vs floor 4). BUILD top N27 owner-blocked
(deletion one-liner unchanged, report §9); HANDS top S1 hardware-blocked
(.118 re-probed 18:35 PST: still offline, 3/3 lost). Push wall LIFTED at
cron-1830 run start — the 7-commit backlog landed (fcc1694..1b6a206); the
A-118 ④ line moves forward again.

## 4. Follow-ups (not D51 blockers)

1. **Full round trip** (Sugar → E16 → Sugar, no reboot) is WP-10's
   acceptance and needs the card lane (frozen by A-96; O14 hand test pending)
   or a v02chate16 VM rebuild on smarty. The Sugar half's "section loads +
   writes the file" is covered headless above (the D33 precedent for the
   same class of change); the E16 half's menu activation is unexercised
   until wired.
2. **Menu activation** = the architect's call (support/xweetx-session/README.md
   route (a)/(b); ENLIGHTENMENT_ROOT's value in our build to pin then).
3. **D52 scope question still open** (restated in the cron-1800 status): does
   D50's 0003 join the upstream drafts as a third one, or fold into the D49
   issue text? Readiness verified, drafting one step away.
4. Icon swap if artwork gains a dedicated switch icon; "Start in" boot-
   default setting if the architect wants it spelled out (scope note §1).

## 5. Decisions taken (§5 rule 3 — mine to make, noted here)

- SIGTERM-via-/proc-scan for ending E16 (rationale §1; the graceful IPC
  path needs an X client-message sender we do not ship).
- Section directory named `switchsession`; label "Switch to Desktop"
  (SPEC §9 verbatim); E16 entry labelled "Back to Sugar" (D51/WP-10).
- `XWEETX_SESSION_FILE` override convention borrowed from D33's XO_SYSFS.
- E16 data placed with the e16 package (keymap precedent) rather than under
  patches/ask/ — ask/ holds patches only; the hook installs inert data only
  where E16 is enabled. One `git mv` if the architect prefers otherwise.
- Headless rig accepted as this row's "section loads + writes the file"
  evidence (D33 precedent); the in-VM round trip rides WP-10 acceptance.

## 6. Evidence paths

- smarty: `~/d51/src/{sugar-0.122,e16-1.0.32}` (extracts), `~/d51/pw/sugar`
  (patch worktree), `~/d51/verify{,2,3}/` (apply verifications),
  `~/d51/pw/d51.patch`, `/tmp/d51-section/`, `/tmp/d51-installed.patch`.
  All prunable after review (smarty /home at 98 % — N27 pending).
- agent: `workshop/reports/d51-evidence/` (rig + outputs),
  `~/.hermes/cache/scratch/d51/` (scratch tree + test runs; prunable).