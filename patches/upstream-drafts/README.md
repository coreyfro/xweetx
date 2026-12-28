# Upstream drafts — the owner sends, never the agent

Every draft here is for **the owner** to review and send. Rules (D15 / A-83, and the
standing repo rule):

- **Agents never send anything upstream** — nothing public leaves this project from a chat.
- **No Signed-off-by from us.** The owner adds their own only if they choose to; the DCO
  is theirs to certify (an agent cannot certify it for them).
- Placeholder identities in the patch headers (`XWEETX project <xweetx@local>`,
  `OLPC Modern <olpc-modern@invalid>`) must be replaced by the owner before sending.
- Each entry below names the **recipient repo** and the **why** in one paragraph, plus
  provenance (the live build patch it came from) and verification status.
- "In candidate `c1ddc867`" = built into an early v0.1 candidate image (N17). Candidate names are from when each
  draft was written; the shipped v0.1 is `c3031f8f`, and `patches/global/` shows what it carries. Upstream sends are
  after v0.1 (task D95).

## QEMU: a bug report, not a patch (2026-12-26, N74)

### qemu-bug-note-x87-store-across-pages.md

**Recipient:** the QEMU issue tracker. **Why:** QEMU 9.1 and later corrupt guest memory when an x87 store crosses a page; it crashed our
test machines and held up v0.1.1. **Status:** reproduced on 11.0.2 (4000 of 4000), gone with a one-line change. QEMU declines
AI-written code, so send the report only. Our own fix for our own machines is `tools/qemu-fix/`.

## The D15 set (2026-12-16, A-83) — our four new fixes + the NM bug note

### terminal-0002-configparser-read-file.patch

**Recipient:** sugarlabs/terminal-activity (`terminal.py`, `_configure_vt`).
**Why:** `ConfigParser.readfp()` was deprecated in Python 3.2 and removed in 3.12;
`terminal.py:615` still called it, so on a newer Python the activity crashed at start-up
as soon as a `terminalrc` existed in the profile (`AttributeError: 'ConfigParser' object
has no attribute 'readfp'`) — the root cause of Terminal's `[!]` on the bench card (K10).
`read_file()` is the drop-in replacement (same argument, same behaviour).
**Provenance:** byte copy of `package/sugar-activity-terminal/0002-terminal-use-ConfigParser-read_file-instead-of-readfp.patch`.
**Status:** in candidate `c1ddc867` (built in N14; postchecks: `read_file` ×2 in
terminal.py, zero `readfp` anywhere under the activities — V01-NOTES facts block);
card re-test rides K14(a) (blocked on O12).

### sugar-0007-close-key-dialog-self-timeout.patch

**Recipient:** sugarlabs/sugar (`src/jarabe/model/network.py`).
**Why:** NM 1.52 does not deliver `CancelGetSecrets` to an agent whose GetSecrets timed
out — verified in the NM 1.52.1 source: `_con_get_request_done()` clears
`req->current_call_id` (`nm-agent-manager.c:914`) before the failure branch calls
`nm_secret_agent_cancel_call(req->current, req->current_call_id)` (`:935`), and that call
is a documented no-op on a NULL id (`nm-secret-agent.c:481-485`). So after NM's 120 s
window (`g_dbus_connection_call(..., 120000, ...)`) the agent is never told, and its key
dialog stays on screen with any later keystrokes going into a dead call (K4's wire
capture: device 60→30 at +120 s, dialog still up 22 s later). This patch makes the agent
give up itself at 110 s, while the D-Bus call can still be answered: reply
`SecretAgent.UserCanceled` and close the dialog; an answer in time, or a real
`CancelGetSecrets`, removes the timer. The NM-side defect is drafted separately:
`networkmanager-bug-note-timeout-cancel-call.md`.
**Provenance:** byte copy of `patches/global/sugar3/0007-Close-the-key-dialog-when-nobody-answers-it-in-time.patch`
(`f51a13b` lineage per V01-NOTES).
**Status:** in candidate `c1ddc867`; the N17 regression set passes on the tree carrying
it (0007/0008 strings check, `test-cancel-getsecrets` 48/48); card re-test rides K14(b)
(blocked on O12).

### sugar-0008-resume-while-starting.patch

**Recipient:** sugarlabs/sugar (`src/jarabe/journal/misc.py`).
**Why:** the shell model adds an activity when its launch starts (`notify_launch`) and
gets its window only once the activity maps it. Resuming the same Journal entry in
between — a second click, Enter, or the Resume button while the first launch is still
loading, which is easy on a slow machine — found the activity but no window, and
`launch()` raised `AttributeError: 'NoneType' object has no attribute 'activate'`.
Return instead: the launcher for that activity is already on screen, and starting a
second instance would be wrong.
**Provenance:** byte copy of `patches/global/sugar3/0008-Don-t-crash-resuming-an-activity-that-is-still-starting.patch`
(`f51a13b` lineage per V01-NOTES).
**Status:** in candidate `c1ddc867`; card re-test rides K14(c) (blocked on O12).

### sugar-toolkit-gtk3-0006-simplehttpserver-import.patch

**Recipient:** sugarlabs/sugar-toolkit-gtk3 (`src/sugar3/network.py`).
**Why:** `from http.server import SimpleHTTPServer` is an ImportError on Python 3 (the
module was renamed in 3.1 and the old name is gone from `http.server`), and
`sugar3/network.py:30` still had it — so `import sugar3.network` died at start-up. That
was the Read launch failure on the v0.2 card (A-37's v0.2 sweep). Import the class
directly; the two use sites referenced the module object and now name the class. The
patch body also carries the audit of the rest of the file for py2 leftovers (no
SocketServer/urllib2 imports; `urllib.parse.splittype/splithost/...` and
`threading.currentThread()` are deprecated but still present in 3.14 — left alone to keep
the patch minimal, flagged there as upstream cleanup candidates). Verified on the v0.2
target's own python3.14 under qemu; fix approved by A-37.
**Provenance:** byte copy of `package/sugar-toolkit-gtk3/0006-network-import-SimpleHTTPRequestHandler-from-http-server.patch`.
**Status:** in candidate `c1ddc867` — this fix is why the N17/O12 card exists ("Read
fixed"); card re-test rides the K15 Read re-test (blocked on O12).

### networkmanager-bug-note-timeout-cancel-call.md

**Recipient:** NetworkManager upstream (`src/core/settings/nm-agent-manager.c`).
**Why:** a short bug note, not a patch — NM's GetSecrets timeout/error path clears the
call id before calling `nm_secret_agent_cancel_call()`, which is then handed NULL and
does nothing, so the failed (or timed-out) agent is never told; its credential dialog is
stranded. Line citations verified against the 1.52.1 tarball in the build dl cache this
run. The owner reviews and sends (or not); our agent-side workarounds are the sugar3
0006/0007 drafts above.

## Earlier drafts (kept; their own headers carry the full status blocks)

### 0003-Journal-title-edit-reversible-and-dblclick-activates.patch

**Recipient:** sugarlabs/sugar (`src/jarabe/journal/journalactivity.py`, `listview.py`).
**Why:** two halves of one Journal bug — (1) the title-edit key-handler suspend was
irreversible (`disconnect_by_func` nothing ever undid): repeated
`TypeError: nothing connected` and Return/arrows/Ctrl-F/Escape permanently dead after any
aborted rename; (2) a double-click on a listview row landed in title-edit mode instead of
activating the entry (forced rename over the title column). Verified against pristine
0.122; identical bug on sugar master as of 2026-12-13. Report:
`workshop/reports/d9-journal-activation-typeerror-2026-12-13.md`. Build copy:
`patches/global/sugar3/0005-Journal-title-edit-reversible-and-dblclick-activates.patch`
(approved for our build by A-37).

### 0004-Use-the-GTK3-clipboard-API-for-copy-and-paste.patch

**Recipient:** sugarlabs/turtleart-activity (our pin: tag v220, commit 3ac6cec).
**Why:** the display-less GTK2 `Gtk.Clipboard()` ctor under GTK3 raises a CRITICAL chain
and the operation silently no-ops — TurtleArtActivity's paste path and the save-blocks
copy path. **Note from the draft's own header:** upstream already fixed this in 97536ef
(2020-01-22); our pin simply predates it, so sending is likely moot — the owner's call
whether to send at all. Build copy: `package/sugar-activity-turtleart/0001` (approved by
A-58). Reports: `workshop/reports/f2-turtleart-clipboard-patch-2026-12-14.md`,
`workshop/reports/cron1030-turtleblocks-chat-2026-12-14.md` (F2).

### 0005-Input-psmouse-call-hgpk_init-from-the-HGPK-protocol-entry.patch

**Recipient:** the Linux kernel (`drivers/input/mouse/psmouse-base.c`, via the usual
input-subsystem route).
**Why:** the HGPK entry in `psmouse_protocols[]` carries `.detect` but no `.init`, so
`hgpk_init()` is never called: `hgpk_data` is never allocated, the powered/hgpk_mode/
recalibrate sysfs attributes are never created, and the OLPC touchpad keeps running on
the generic PS/2 handler. Broken since v4.5 (when extensions moved to the protocol
table's `.init`); every other extended protocol entry wires its `.init`. Found on an OLPC
XO-1 running 6.18.66; the 7.x carry (`patches/linux-xo1-7/0001`) restores the entry "as
in 6.18" and carries the same omission. The owner adds their own Signed-off-by before
sending (an agent cannot certify the DCO for them).

### 0006-SecretAgent-implement-CancelGetSecrets-so-the-key-dialog-closes-when-NM-gives-up.patch

**Recipient:** sugarlabs/sugar (`src/jarabe/model/network.py`).
**Why:** NM 1.52.1 waits 120 s for a GetSecrets reply, then sends `CancelGetSecrets` to
the agent; Sugar 0.122 implements only `GetSecrets`, so NM's cancel reaches nothing and
the "Wireless Key Required" dialog stays on screen as a zombie, keys typed afterwards
going into a dead D-Bus call. Implements `CancelGetSecrets` + one-shot `SecretsResponse`
+ pending-request bookkeeping. Mechanism verified against the NM 1.52.1 source
(`nm-secret-agent.c`: method name, `(os)` signature, 120000 ms cap); py_compile clean;
fake-callback test suite covers cancel-closes-never-replies, reply-after-cancel no-op,
the `_pending` lifecycle and the normal reply path. Report:
`workshop/reports/d13-cancel-getsecrets-2026-12-15.md` (D13, A-64/A-66). Build copy:
`patches/global/sugar3/0006-Close-the-key-dialog-when-NM-cancels-the-secrets-request.patch`
— the draft above is the earlier message version; the live patch is the shipped one.
Numbering note: drafted as "0006" on 2026-12-15 when the live patch was numbered 0006;
it remains live sugar3 patch 0006 (the D15 set's 0007/0008 came after). Card re-test
rides K14(b) (blocked on O12).

## PyGObject docstring fix (2026-12-16, A-99) — rides N25, owner sends

### python-gobject-0002-suppress-docstring-generation-during-class-setup.patch

**Recipient:** GNOME GitLab pygobject (`gi/types.py`).
**Why:** CPython 3.10+ `classmethod()`/`staticmethod()` constructors snapshot the
wrapped object's `__doc__`; for GI info objects that read runs
`generate_doc_string()` synchronously at class setup, so every import pays for
hundreds of docstrings nobody reads (411 generations on our XO-1 tree; 0.37 s of
the ~7 s card import). The patch suppresses generation while the descriptor
factories run; direct `__doc__` reads still generate on demand. Desk-measured
411→109 gens (−73%), −4.1% import; correctness verified (docstrings
byte-identical on read). Issue text: `python-gobject-issue-note-docstring-class-setup.md`.
**Provenance:** byte copy of the live build patch
`patches/ask/python-gobject-0002-suppress-docstring-generation-during-class-setup.patch`
(D25); rides **N25** (v02zy), not v0.1, per A-99. Report:
`workshop/reports/d25-docstring-callers-2026-12-16.md` (A-94/A-99). No Signed-off-by.

## Upstream drafts for sugar 0009 + 0010 (2026-12-17, D31, A-106 §5) — owner sends

### sugar-0009-xo1-brightness-keys-F9-F10.patch

**Recipient:** sugarlabs/sugar (`extensions/globalkey/brightness.py`; the monorepo our
`sugar3` package builds from tag v0.122).
**Why:** the XO-1's sun keys send plain F9/F10 (its volume keys send F11/F12, which the
shell already binds); the brightness extension binds only the XF86MonBrightness keys.
OLPC OS mapped the sun keys with a DMI-matched hwdb entry, and the XO-1's firmware
provides no DMI — so on stock Sugar 0.122 the brightness keys do nothing. Bind F9/F10
alongside the XF86 keys. Proven on real hardware (K17: F9 walks the backlight 15→0, one
F10 restores).
**Provenance:** byte copy of `patches/global/sugar3/0009-Bind-the-XO-1-brightness-keys-
F9-and-F10.patch` (architect-authored per A-105/D29; sha256 `af37623f…65398`, identical
both ends). Its commit message carries no internal references — sendable as-is once the
`From:` identity is replaced.
**Status:** ships in the v0.1 candidate line (rides every build since N26 `edcc9629`;
card-proven via K17). Issue text: `sugar-issue-note-xo1-brightness-keys.md`.

### sugar-0010-bundlelauncher-log-bundle-id-not-mime_type.patch

**Recipient:** sugarlabs/sugar (`src/jarabe/journal/bundlelauncher.py`).
**Why:** `get_bundle()`'s bundle_id error path references `mime_type`, a local bound only
on the object_id branch — it raises NameError instead of logging a warning naming the
bundle_id and returning None, reachable whenever something asks to launch a bundle id the
registry does not carry (e.g. a Journal object whose activity bundle is gone). One-line
fix: pass `bundle_id`. Also a hard Cython transpile blocker in our compiled-Sugar track
(with it: 122/122 modules transpile, 110/110 leaf builds — D19 census).
**Provenance:** byte copy of `patches/global/sugar3/0010-Log-the-bundle-id-not-an-unbound-
mime_type.patch` (accepted for our builds by A-106 §2; sha256 `a3bcd5b0…9ff9`, identical
both ends). The patch header keeps its internal acceptance notes — the issue note says
what to strip when sending.
**Status:** rides the next build via BR2_GLOBAL_PATCH_DIR (never a respin by itself); no
image carries it yet. Issue text: `sugar-issue-note-bundlelauncher-nameerror.md`.

## Upstream drafts for sugar 0001-0004 (2026-12-17, D34, A-109) — owner sends

All four live sugar3 patches judged **upstream-worthy** (verdicts + reasons in
`workshop/reports/d34-upstream-drafts-sugar-0001-0004-2026-12-17.md`). Unlike the D31 set these
are not byte copies: the commit messages carried internal references (A-notes, build-tree
paths, image names), so each draft keeps the live patch's diff with only the message
reworded and — in 0001/0002/0004 — one inline comment generalised. Every draft was
apply-tested with `patch -p1` against pristine tarballs whose sha256 match the repo pins
(`f3128a5b…` sugar v0.122; `a41cf5f7…` sugar-toolkit-gtk3 v0.122), and each draft's diff
was line-compared against the live patch (drift = exactly the reworded comment lines,
listed per patch in the report).

### sugar-0001-load-view-source-view-help-and-keyboard-module-when-used.patch

**Recipient:** sugarlabs/sugar (`src/jarabe/main.py`, `view/palettes.py`, `view/viewhelp.py`).
**Why:** three optional GI libraries (WebKit2 4.1, GtkSource 3.0, Xkl 1.0) are imported
at start-up through unguarded `gi.require_version` calls — any one missing and the shell
cannot start at all. Lazy-load each on use; hide View Help when WebKit2 4.1 is absent;
log-and-carry-on for Xkl. Generic robustness fix; our motivation (no WebKit2 on the
XO-1: it needs SSE2) is one instance of the class.
**Provenance:** live `patches/global/sugar3/0001-…` (2026-12-08); diff drift = 1 comment
(2 lines). Apply-tested clean.
**Status:** ships in every build since 2026-12-08 incl. the v0.1 candidate line.
Issue text: `sugar-issue-note-lazy-load-optional-gi-modules.md`.

### sugar-0002-set-the-brightness-without-pkexec-when-the-user-may.patch

**Recipient:** sugarlabs/sugar (`src/jarabe/model/brightness.py`).
**Why:** the brightness model hard-requires polkit — `pkexec sugar-backlight-setup` at
shell start raised `GLib.Error` and stopped the shell on systems without it. Find the
backlight directly, read/write sysfs in-process, pkexec only as fallback, warn instead of
raising. Systems with polkit behave as before.
**Provenance:** live `patches/global/sugar3/0002-…` (2026-12-09); diff drift = 1 comment
(2 lines); polkit paragraph of the message generalised. Apply-tested clean.
**Status:** hardware-proven — K17 on the bench XO-1 (no polkit in the image): F9 walks
the backlight 15→0 clamped, one F10 restores, through this direct path.
Issue text: `sugar-issue-note-brightness-without-polkit.md`.

### sugar-0003-make-the-profile-with-a-key-type-openssh-still-has.patch (+ toolkit companion)

**Recipients:** sugarlabs/sugar (`src/jarabe/intro/window.py`, `bin/sugar.in`) **and**
sugarlabs/sugar-toolkit-gtk3 (`src/sugar3/profile.py`).
**Why:** the intro made the identity key with `ssh-keygen -t dsa`; OpenSSH 10 removed
DSA, so on a current system the profile never became valid and the intro looped. Try
ed25519 → rsa → dsa. Plus: without dconf, GSettings lived only in memory and the intro's
nick/colour were lost each start — select GLib's keyfile backend when the dconf GIO
module is absent.
**Dependency (important):** the shell patch alone breaks profile validation on an older
toolkit (it generates keys the old `profile.py` cannot read). The toolkit companion
(byte copy of `package/sugar-toolkit-gtk3/0003-…`, which widens `profile.py` to accept
`ssh-dss`/`ssh-ed25519`/`ssh-rsa`) is safe standalone; **send both, toolkit side first or
simultaneously**, and cross-link the two issues.
**Provenance:** shell diff byte-identical to live `patches/global/sugar3/0003-…` (0
drift lines; message reworded only to name the companion repo); toolkit draft is a byte
copy. Both apply-tested clean against their pinned pristine tarballs.
**Status:** ships in every build since 2026-12-09; V01-NOTES facts block: intro runs once
on hardware, later boots go straight to the home view.
Issue text: `sugar-issue-note-profile-key-type-and-keyfile-backend.md` (both repos).

### sugar-0004-call-res_init-instead-of-the-glibc-internal-__res_init.patch

**Recipient:** sugarlabs/sugar (`src/jarabe/model/network.py`).
**Why:** the SL#1940 resolver-cache flush does `CDLL('libc.so.6')` +
`getattr(libc, '__res_init')`; `__res_init` is glibc-internal and musl does not export
it, so the `AttributeError` is swallowed by the bare `except` and every join silently
skips the flush on musl systems. Use the POSIX name `res_init`, which both libc families
export. Verified on musl hardware (binary scan + live CDLL test; the soname resolves,
only the symbol was wrong).
**Provenance:** live `patches/global/sugar3/0004-…` (2026-12-13); diff drift = 1 comment
(2 lines); message drops the internal build-tree reference, keeps the verification facts.
Apply-tested clean. Same-file heads-up: the D31 set's 0007 also touches `network.py`
(different region, no overlap).
**Status:** ships in every build since 2026-12-13 incl. the v0.1 candidate line.
Issue text: `sugar-issue-note-musl-res-init.md`.

## Upstream drafts for sugar-datastore 0001+0002+0003 (2026-12-18, D52 + D54) — owner sends

The datastore patch set — the D47 batching patch, the D49 atomic-writes +
quarantine patch, and the D50 write-back-only-gaps patch (D54, per the A-119
scope call) — rebased onto sugar-datastore master and rewritten for upstream. They
sit beside the existing issue note
`sugar-datastore-issue-note-unclean-stop-entry-loss.md` (D49's): send the note and the
patches together, or the note alone. Report:
`workshop/reports/d52-upstream-drafts-sugar-datastore-2026-12-18.md`.

**Master survey (the D52 ask):** sugar-datastore master's HEAD (`7bcc65e`,
"Release 0.122", 2026-10-22) IS the `v0.122` tag — **zero commits since our pin**
(`git log v0.122..master` empty). Last substantive change: `7aa97e7` "Use Xapian
commit method instead of flush" (2026-06-24, already in our baseline). Non-master
branches: `journal-reflection-index` (tip 2026-08-17), `ship-2` (2007). Lightly
maintained, as the issue note expected; both patches apply to master with no content
conflicts.

### sugar-datastore-0001-batch-the-index-rebuild-commits-every-50-entries.patch

**Recipient:** sugarlabs/sugar-datastore (`src/carquinyol/indexstore.py`, `datastore.py`).
**Why:** during a full index rebuild every entry forces one xapian commit + fsync
(2002 commits per 2000-entry rebuild; commit + fsync ≈ 49 % of the rebuild's wall
time), and every intermediate commit re-creates the `index_updated` flag — so a kill
mid-rebuild can leave the marker claiming "up to date" over a partial index. Batch the
commits (every 50th write + the final flush) and suppress the flag until the rebuild's
final flush; normal writes unchanged.
**Provenance:** live build patch `patches/ask/sugar3-datastore-0001-…` (D47, under ask
per A-115). Draft diff = live patch + 8 comment generalisations (drift audited: comment
lines only); message reworded upstream-style (internal refs removed). Applies clean on
master (and on v0.122, which is the same commit).
**Status:** VM-proven (D47: cold 2000-entry rebuild 20.11–20.17 s → 6.06–8.09 s, 3+3
interleaved; kill-mid-rebuild proof passes with it, control kill exposes the latent
flag bug). Under ask pending the architect's shipping ruling + the K18 card A/B.

### sugar-datastore-0002-atomic-metadata-writes-and-quarantine-corrupt-entries.patch

**Recipient:** sugarlabs/sugar-datastore (`src/carquinyol/metadatastore.py`, `datastore.py`).
**Why:** an unclean stop during the rebuild can zero metadata fields (rename committed,
data blocks lost via delayed allocation — no fsync anywhere on the write path); the
corrupt-entry handler then `rmtree`'d the whole entry — 122 of 2000 entries lost in a VM
kill test. Make the write durable before the rename lands (file fsync + directory
fsync) and quarantine corrupt entries instead of deleting them.
**Provenance:** live build patch `patches/ask/sugar3-datastore-0002-…` (D49, under ask
per A-117 ②). Draft diff = live patch + 7 comment generalisations (audited); message
reworded. Series: applies after 0001 (shares the "if not uids:" context — `patch -p1`
needs fuzz 1 there; the draft regenerates exact hunks, `git am` clean) and also applies
clean standalone on pristine v0.122/master (both verified this run).
**Status:** VM-proven (D49: kills at doccount 50/700/1500 — all 2000 entry dirs survive
every kill, 0 quarantined, 0 empty files; injection test quarantines instead of
deletes; cost: median +4.8 s / +24 % rebuild, which D50's 0003 removes). Under ask
pending ruling + K18. Issue note:
`sugar-datastore-issue-note-unclean-stop-entry-loss.md`.

### sugar-datastore-0003-rebuild-write-back-only-non-recomputable-gaps.patch

**Recipient:** sugarlabs/sugar-datastore (`src/carquinyol/datastore.py`).
**Why:** 0002's fsync'd writes cost a measured median +4.8 s (+24 %) on the natural
2000-entry rebuild (19.1–20.3 s batch-only vs 23.6–26.0 s series, VM harness, no arm
overlap), and the tax sits in the per-entry metadata write-back. But the two fields
the rebuild fill adds for seeded entries — filesize and creation_time — are
recomputable (os.stat; derived from the immutable timestamp), so the fill writes the
metadata file back only for a field the entry can never reproduce (a missing,
now()-based timestamp): zero metadata writes during a full rebuild of a well-seeded
store, the index still receives the full enriched props, no observable UI change.
**Provenance:** live build patch `patches/ask/sugar3-datastore-0003-…` (D50). Draft
diff = live patch + 2 comment generalisations (drift audited: comment lines only);
message reworded upstream-style (internal refs removed). Series: applies after
0001+0002 (exact hunks) and also clean standalone on pristine v0.122/master (both
verified; `git am` round-trip tree-identical).
**Status:** VM-proven (D50: interleaved A/B 3+3 — median 12.3 s vs 24.9 s for the
fsync'd series, −51 %, and vs 20.1 s batch-only, −39 %; kill proof at doccount 1550
PASS on the full stack: 2000/2000 entries, 0 empty files, 0 quarantined). Adopted
for K18's flavour per A-119 ①; under ask pending the shipping ruling + the K18 card
A/B. Third upstream draft per the A-119 ② scope call; report:
`workshop/reports/d54-upstream-draft-0003-plus-issue-note-cost-fix-2026-12-18.md`.

**Before sending (owner):** replace the placeholder identity; no Signed-off-by in the
drafts (the DCO is yours to certify). ~~One correction to the issue note first~~ —
DONE at D54 (2026-12-18): the issue note's cost figure now quotes the measured ones
(median +4.8 s / +24 %: 19.1–20.3 s batch-only vs 23.6–26.0 s series, D49 A/B; and
12.3 s vs 24.9 s with the 0003 companion, D50; VM-labelled) — see the D52 report
§5.1 for the original flag and the D54 report for the fix.

## ext4-online-resize-oops.md (2026-12-20, A-152 §3) — kernel bug note (DRAFT, owner sends)

**Recipient:** linux-ext4 (ext4 maintainers) — only after the owner re-verifies on vanilla kernels.
**Why:** retrying an online ext4 resize (`EXT4_IOC_RESIZE_FS`) that a power cut interrupted mid-ioctl oopses the kernel — measured 9/10 on 6.18.68-olpcmodern and 10/10 (+1/1 probe) on 7.3.9-olpcmodern-k73d61 (project variant builds, QEMU TCG; fresh grows never oopsed). Single userspace ioctl on a mounted fs triggers it => local-DoS class. Found in D71 (first-boot /home auto-grow); architect ruling A-152 ordered mitigation-first-then-measure; our images mitigate (one attempt per card, v7).
**Provenance:** XWEETX D71 work; harness `tools/d71-vm-harness.sh` scenario `f-oops-rate`; evidence `workshop/reports/d71-evidence-2026-12-20/` (`f618/`, `f73/probe-oops.console`, `f-summary.txt`, `suite-run9-*.log`).
**Status:** DRAFT — not sent, no Signed-off-by; both tested kernels are project variant builds, so the owner should reproduce on stock 6.18.y/7.3.y before sending. Owner decides.

## gpio-cs5535 helper fix (2026-12-21, A-174 / D78) — kernel patch for linux-gpio (DRAFT, owner sends)

### 0007-gpio-cs5535-let-the-exported-helpers-reach-the-probed-chip.patch

**Recipient:** linux-gpio@vger.kernel.org + the GPIO maintainers (Linus Walleij
<linusw@kernel.org>, Bartosz Golaszewski <brgl@kernel.org> — from
`scripts/get_maintainer.pl` on the 7.4 tree). The draft carries
`Cc: stable@vger.kernel.org # 7.1+` — the bug is present from v7.1 on.
**Why:** since a6e53d05ab84 ("gpio: cs5535: use dynamically allocated priv
struct", first released in v7.1) the probe fills a devm-allocated struct but
the exported helpers (`cs5535_gpio_set/clear/isset/setup_event`) still use the
old, never-initialised static — base 0 — so every helper call does inl()/outl()
on legacy I/O ports 0x00-0xff instead of the GPIO block, and
`gpiod_get_value()`/`gpiod_set_value()` are broken on every CS5535/CS5536 line
from v7.1 through current master (`olpc-xo1-sci` writes to stray ports at boot
too). Found on an OLPC XO-1 running 7.3.9: the display controller's DCONLOAD
(GPIO 11) stays low after its driver "releases" it — panel frozen on one frame
while X draws normally.
**Provenance:** the diff is a byte copy of the live build patch
`patches/linux-xo1-7/0003-gpio-cs5535-let-the-exported-helpers-reach-the-probed-chip.patch`
(staged per A-170 §2; rides the N38 rehearsal build and the N37 respin). The
commit message is rewritten for upstream and adds the `Fixes:` tag — verified
against kernel.org git: `a6e53d05ab849779d55ca985566a1da7f22435b9`, Rosen
Penev, 2026-03-16, merged via the GPIO tree, in v7.1 — plus the stable Cc.
**Verification (2026-12-21, D78):** `patch -p1 -F0 --dry-run` clean against
pristine v7.1 and v7.4 trees fetched from kernel.org tags (A-170 recorded the
same for v7.2/v7.3/master). Card evidence banked in
`workshop/reports/k27-gpio-fix-2026-12-21.md` (K27 steps 1-4: fixed 7.3.9 trial boot,
no guard WARN, bit 11 HIGH 6,568/6,568 samples over 25 min = the healthy-6.18
signature); the commit message quotes register values only, no internal paths.
K28 (the 7.4 card leg, with the owner) has NOT run — .152 is down pending the
owner's power-cycle; if K28 adds numbers the owner may append them to the
message before sending.
**Status:** DRAFT — not sent, no Signed-off-by; the placeholder identity must
be replaced by the owner (see "Sending procedure" below).

## D107: the two activity faults from the language test (2026-12-27, A-316)

### turtleart-0003-Return-early-from-move_palettes-while-the-status-sprite-does-not-exist-yet.patch

**Recipient:** sugarlabs/turtleart-activity (`TurtleArt/tawindow.py`, `move_palettes`).
**Why:** a right-to-left window scrolls once at startup, before `_setup_misc` has
created the status sprite, and `move_palettes` called `self.status_spr.move()`
on the None: `AttributeError: 'NoneType' object has no attribute 'move'`
(TurtleArtActivity.py `adjust_palette` → tawindow.py `move_palettes`). Seen in
ar_EG and he_IL during the v0.1.1 language test (A-316); the activity still
finished normally, but the traceback lands in its log. `palette_views` is still
empty at that point, so the early return loses nothing; later scrolls move the
palettes and the sprite as before.
**Provenance:** byte copy of `patches/v0.2/sugar-activity-turtleart/0003-Return-early-from-move_palettes-while-the-status-sprite-does-not-exist-yet.patch`
(staged for v0.2 per A-251/D96; v0.1's recipe never reads that folder).
**Verification (2026-12-27):** applies clean (`patch -p1`, no fuzz, no warnings)
on top of v220 with `package/sugar-activity-turtleart/0001` and `0002` applied
(the real build order). `tools/qol/test-move-palettes-startup-scroll.py`: 3/3
on the patched source; the unpatched v220 fails the startup-scroll check with
exactly the A-316 AttributeError.
**Status:** DRAFT — not sent, no Signed-off-by; the owner sends.

### calculate-0002-Fix-the-Arabic-and-Kannada-digit-tables.patch

**Recipient:** sugarlabs/calculate-activity (`numerals.py`).
**Why:** two table faults, both found by the v0.1.1 language test (A-316). The
ar_* locales used one mixed table — 2 and 3 the Arabic-Indic signs (U+0662,
U+0663) but 0, 1 and 4 to 9 the Persian signs (U+06F0, U+06F1, U+06F4..U+06F9)
— so a child in Egypt, who writes U+0660..U+0669, had most of what was typed go
unrecognised (ar_EG, ar_SA), and fa_IR was broken for 2 and 3. ar_* now uses
U+0660..U+0669 and fa_IR keeps U+06F0..U+06F9. And the Kannada table held
Telugu signs for 1, 4, 8 and 9 (U+0C67, U+0C6A, U+0C6E, U+0C6F); they are now
the Kannada signs U+0CE7, U+0CEA, U+0CEE and U+0CEF.
**Provenance:** byte copy of `patches/v0.2/sugar-activity-calculate/0002-Fix-the-Arabic-and-Kannada-digit-tables.patch`
(staged for v0.2 per A-251/D96).
**Verification (2026-12-27):** applies clean on top of v47 with
`package/sugar-activity-calculate/0001` applied (the real build order).
`tools/qol/test-numerals-digit-tables.py`: 13/13 on the patched source — every
sign 0-9 both ways for ar_EG, ar_SA, fa_IR, kn_IN, plus hi_IN, ta_IN, ml_IN and
the ASCII default — and the unpatched v47 fails 8 of the 13.
**Status:** DRAFT — not sent, no Signed-off-by; the owner sends.

## Sending procedure (for the owner)

Nothing in this directory is ever sent by the agent (D15 / A-83). When the
owner decides to send a draft:

1. **Identity:** replace the placeholder `From:` (e.g. `OLPC Modern
   <olpc-modern@invalid>`) with the owner's real name and email; check every
   header line for other placeholders.
2. **Signed-off-by:** add the owner's own `Signed-off-by:` at the end of the
   message body (after any `Fixes:`/`Cc:` tags). The DCO is theirs to
   certify; the drafts deliberately carry none.
3. **Recipients:** the entry above names them; for kernel patches confirm with
   `scripts/get_maintainer.pl` from a matching kernel tree (it also prints the
   mailing lists). Keep any `Cc: stable@vger.kernel.org` line in the patch —
   the stable bots act on it; the `# <version>+` comment names the earliest
   affected release.
4. **Send:** `git send-email` is the conventional route — carry the change in
   a scratch repo (`git format-patch`/`git am` it there so the message
   survives untouched apart from the edits in steps 1-2), then
   `git send-email --to <maintainers> --cc <lists> <patch>`. For bug-note
   markdown files, paste into the owner's mail client instead.
5. **Record:** after sending, note the message-id (or archive link) in the
   entry's Status line here and commit — the repo is the record of what went
   out and when.

## Rejected / dropped

See `rejected/REJECTED.md`: 0001 adhoc-autoconnect (rejected by A-30 — classroom mesh
behaviour is a feature), 0002 KeyDialog-never-orphan (premise disproved by K4's capture;
superseded by live sugar3 0006), 0014 traceback `_colorize` lazy import (dropped by K2's
card measurement — under the 0.5 s bar).