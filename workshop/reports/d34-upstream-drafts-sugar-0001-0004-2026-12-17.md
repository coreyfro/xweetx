# D34 — Upstream drafts for sugar 0001-0004 (2026-12-17)

Task: D34 (A-108, order confirmed by A-109): "Upstream drafts for sugar 0001-0004
(lazy-load extensions, brightness without pkexec, profile key type, res_init): for each,
upstream-worthy or XWEETX-only and why; drafts + issue notes for the worthy ones under
`patches/upstream-drafts/`, no Signed-off-by; the owner sends." 1 h budget.
Run: cron-2100 (2026-12-17). Pristine trees fetched and hash-verified this run:
sugar v0.122 `f3128a5b…e0fc24` (= `package/sugar3/sugar3.hash`), sugar-toolkit-gtk3
v0.122 `a41cf5f7…11ae1` (= `package/sugar-toolkit-gtk3/sugar-toolkit-gtk3.hash`).

## §1 Verdicts — all four are upstream-worthy; none is XWEETX-only

| Live patch | Verdict | Why (one line) |
|---|---|---|
| 0001 lazy-load View Source / View Help / keyboard | **Upstream-worthy** | An unguarded `gi.require_version` on any optional GI lib kills the whole shell at import; lazy-loading on use is a generic robustness fix, not an XO-1 special. Our motivation (no WebKit2 on the XO-1 — it needs SSE2) is one instance of the class: any minimal install can lack any of the three. |
| 0002 brightness without pkexec | **Upstream-worthy** | Hard polkit dependency where a group-writable sysfs file would do: without pkexec the shell dies before the home view. The fix keeps the polkit route intact (fallback + warn-don't-raise), so it is a strict improvement for minimal/embedded systems. |
| 0003 profile key type + keyfile backend | **Upstream-worthy** | Two plain bugs on current systems: `ssh-keygen -t dsa` is dead on OpenSSH 10+ (intro loops forever), and GSettings evaporate without dconf (nick/colour lost each start). Both affect every distro shipping OpenSSH 10.x, not just us. |
| 0004 res_init instead of __res_init | **Upstream-worthy** | `__res_init` is a glibc-internal symbol; musl does not export it, the bare `except` swallows the `AttributeError`, and the SL#1940 resolver-cache flush silently never runs on musl systems. One-word fix to the POSIX name both libc families export. |

What is XO-1-specific in each is the *motivation* (found on our hardware), never the
*fix*. The commit messages therefore only needed rewording, not the code.

## §2 The 0003 dependency — two repos, one fix (the one subtlety in this task)

`sugar3.profile` (which reads the identity key) lives in the **sugar-toolkit-gtk3** repo
(`src/sugar3/profile.py`), not in the sugar shell monorepo; our build carries the
matching change as `package/sugar-toolkit-gtk3/0003-profile-read-ed25519-and-RSA-public-keys.patch`
(accepts `ssh-dss` / `ssh-ed25519` / `ssh-rsa`; pristine before that: `ssh-dss` only).

- Toolkit patch alone: **safe** — widens acceptance; old shells still make DSA keys.
- Shell patch alone: **breaks profiles** on an older toolkit — ed25519 keys generated but
  unreadable → profile never valid → intro loop (worse than today).
- Delivery rule (written into the issue note + README): send both, **toolkit side first
  or simultaneously**, cross-link the two issues.

## §3 Drafts produced (`patches/upstream-drafts/`)

Not byte copies this time (unlike the D31 set): the live commit messages carried internal
references (`per A-29`, build-tree paths, "the v0.1 image", one `(XWEETX:` inline marker),
which must not go upstream. Each draft = live patch with the message reworded and, where
needed, one inline comment generalised; **all diff hunks otherwise byte-identical**.

| Draft file | Drift vs live patch |
|---|---|
| `sugar-0001-load-view-source-view-help-and-keyboard-module-when-used.patch` | 2 lines (the `(XWEETX: …)` comment, reworded) |
| `sugar-0002-set-the-brightness-without-pkexec-when-the-user-may.patch` | 2 lines ("the image makes…" comment) + message polkit paragraph generalised |
| `sugar-0003-make-the-profile-with-a-key-type-openssh-still-has.patch` | 0 lines (message only: "(toolkit patch)" now names the companion repo) |
| `sugar-toolkit-gtk3-0003-profile-read-ed25519-and-rsa-public-keys.patch` | byte copy (cmp identical) |
| `sugar-0004-call-res_init-instead-of-the-glibc-internal-__res_init.patch` | 2 lines ("the v0.1 image's libc" comment) + message drops the A-29/build-tree reference |

Clean-scan: no draft contains `XWEETX` outside the placeholder `From:` header, nor any
A-note id, cron tag, candidate sha, or build-tree path (asserted programmatically).

Issue notes (paste-ready, D31 format, disclosure line per the upstream norm):
`sugar-issue-note-lazy-load-optional-gi-modules.md`,
`sugar-issue-note-brightness-without-polkit.md`,
`sugar-issue-note-profile-key-type-and-keyfile-backend.md` (covers both repos + the
send-together rule), `sugar-issue-note-musl-res-init.md`.
README section added: "Upstream drafts for sugar 0001-0004 (2026-12-17, D34, A-109)".

## §4 Verification (all PASS)

1. **Apply tests** — each draft applied with `patch -p1` to a fresh copy of the
   pristine tree it targets; rc=0, and the post-apply markers present (0001:
   `_webkit2_available` + lazy imports; 0002: `find_program_in_path('pkexec')` +
   `/sys/class/backlight/*` glob; 0003: the key-type fallback loop + `GSETTINGS_BACKEND=keyfile`;
   0004: `getattr(libc, 'res_init')`; toolkit: `ssh-ed25519 ` in `profile.py`).
2. **Drift check** — draft diff vs live patch diff, line by line: exactly the comment
   lines above differ (§3 table); nothing else moved.
3. **Live-patch sanity** — all four live patches also dry-run clean against pristine
   v0.122 (rc=0), so the drafts inherit a proven apply.
4. **Build-lineage evidence** — the current smarty build log
   (`build-logs/d28-v02zyfix-2026-12-17.log`) shows `Applying 0001-… / 0002-… / 0003-… /
   0004-…` — the series rides every build including the v0.1 candidate line, so the
   "tested in our builds" claims in the issue notes rest on shipped artefacts.
5. Hardware evidence cited where it exists: 0002 → K17 (`workshop/reports/k17-brightness-card-2026-12-17.md`:
   F9 walks 15→0 clamped, one F10 restores, through the direct sysfs path); 0003 →
   V01-NOTES facts block (intro runs once on hardware, later boots straight to home);
   0004 → the musl binary scan + live CDLL test recorded in the live patch's own message.

## §5 Duplicate check

Web search 2026-12-17 (agent's search backend partially degraded — keyless tier): no
existing sugarlabs issue found for any of the four (queried `__res_init`/musl and
`ssh-keygen -t dsa`/OpenSSH 10 specifically). Historical context for 0004's issue note:
the flush code itself comes from SL#1940 (2010-era sugar-devel thread "Reset the resolver
cache after bringing up the network"); our patch fixes only its musl portability. If a
maintainer points at an existing issue, fold the note into it.

## §6 What the owner does next

1. Review the five drafts + four issue notes (nothing is sent by the agent — standing rule).
2. Replace the placeholder `From: XWEETX project` identities; certify the DCO if desired.
3. Send in either order, except the 0003 pair: toolkit side first or simultaneously
   (§2). Cross-link the two 0003 issues.

## §7 Board bookkeeping

TASKS.md D34 row → done (this report + `patches/upstream-drafts/`). A-109's DESK order
(D34 → D35 → D36 → D37) now points at **D35** (boot-to-Home time breakdown, VM, WP-19)
as the next desk item; N27's deletion (owner) still gates N28 + N22.