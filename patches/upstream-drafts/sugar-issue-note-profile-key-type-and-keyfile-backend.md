# Sugar issue draft — profile key type OpenSSH still has + keyfile settings backend (DRAFT for the owner to review and send — never the agent)

**Two repos, one fix.** Added 2026-12-17 per **D34 / A-109**. Patches:

- `sugar-0003-make-the-profile-with-a-key-type-openssh-still-has.patch` → GitHub
  **sugarlabs/sugar** (the shell monorepo; touches `src/jarabe/intro/window.py` and
  `bin/sugar.in`).
- `sugar-toolkit-gtk3-0003-profile-read-ed25519-and-rsa-public-keys.patch` → GitHub
  **sugarlabs/sugar-toolkit-gtk3** (the toolkit repo; touches `src/sugar3/profile.py`;
  byte copy of our live build patch).

**Send them together, toolkit side first or simultaneously.** The toolkit patch alone is
safe on its own (it only widens what `profile.py` accepts; profiles made by an older
shell still hold `ssh-dss` keys and keep working). The shell patch alone is NOT safe: on
a system with the old toolkit it would generate an ed25519 key the toolkit cannot read,
and the profile would never become valid — the intro would loop forever, a worse state
than today.

## The issue text (paste-ready) — sugarlabs/sugar

**Title:** First-run intro cannot create a profile on OpenSSH 10+ (DSA removed); settings lost without dconf

**Body:**

Two first-run failures, found on an OLPC XO-1 but they hit any current system:

1. `jarabe/intro/window.py` makes the user's identity key with
   `ssh-keygen -q -t dsa`. OpenSSH 10 removed DSA, so on a current system the key is
   never made, the profile never becomes valid, and the intro comes back on every start.
   Fix: try `ed25519`, then `rsa`, then `dsa` (old systems). The key is only the user's
   identity; the companion patch below makes `sugar3.profile` read all three types.
   **This patch needs that companion (sugarlabs/sugar-toolkit-gtk3) — please merge them
   together**; applied alone on an older toolkit it breaks profile validation.

2. Without dconf, GLib keeps GSettings in memory, so the nick and colour chosen in the
   intro were gone at the next start. When the dconf GIO module is absent, the `sugar`
   script now selects GLib's keyfile backend (no daemon;
   `~/.config/glib-2.0/settings/keyfile`).

**Steps to reproduce (1):** run Sugar 0.122 on a system with OpenSSH 10.x; complete the
first-run intro. Expected: the profile becomes valid and later starts go straight to the
home view. Actual: `ssh-keygen -t dsa` fails, no key exists, the intro returns every
start.

**Steps to reproduce (2):** run Sugar 0.122 on a system without the dconf GIO module;
choose a nick and colour in the intro; restart Sugar. Expected: they persist. Actual:
back to the defaults, intro again.

**Tested:** carried in our XO-1 builds since 2026-12-09 (image has no dconf); the intro
completes once on hardware and every later boot goes straight to the home view with the
chosen nick and colour intact (our V01 notes, fact block).

*Disclosure: the issue text and patch were drafted with AI assistance (the XWEETX/BEETX
project's build agent) and tested on real hardware; the submitter stands behind them.*

## The issue text (paste-ready) — sugarlabs/sugar-toolkit-gtk3

**Title:** profile: read ed25519 and RSA public keys, not only DSA

**Body:**

OpenSSH 10 removed DSA, so a profile made on a current system holds an ed25519 or RSA
key (the shell-side patch "Make the profile with a key type OpenSSH still has", proposed
against sugarlabs/sugar, generates exactly those). `sugar3/profile.py` currently accepts
only lines starting with `ssh-dss `, so such a profile never validates and the intro
loops. The key is only the user's identity: accept `ssh-dss`, `ssh-ed25519` and
`ssh-rsa`, and keep returning the part after the type, as before.

This patch is safe standalone: older shells still generate DSA keys, and `ssh-dss`
remains in the accepted list.

*Disclosure: same as above; trim or keep as you judge.*

## Provenance

- Shell patch: derived from the live build patch
  `patches/global/sugar3/0003-Make-the-profile-with-a-key-type-OpenSSH-still-has.patch`
  (commit `XWEETX project`, 2026-12-09). Diff byte-identical to the live patch (verified,
  0 changed lines); only the commit-message body was reworded (the "(toolkit patch)"
  aside now names the companion repo explicitly). Apply-tested clean against a pristine
  `v0.122` tarball (sha256 `f3128a5b…e0fc24`).
- Toolkit patch: byte copy of `package/sugar-toolkit-gtk3/0003-profile-read-ed25519-and-RSA-public-keys.patch`
  (cmp + sha identical both ends); apply-tested clean against a pristine
  sugar-toolkit-gtk3 `v0.122` tarball (sha256 `a41cf5f7…11ae1`, the repo's
  `sugar-toolkit-gtk3.hash` pin); `ssh-ed25519` present in the patched `profile.py`.

## Notes for the owner (before sending)

- **Identity:** both patch headers carry `From: XWEETX project` — replace with your real
  name/address (standing rule, README D15/A-83).
- **No Signed-off-by** in either draft; the DCO is yours to certify.
- **Cross-link the two issues** when you file them (each names the other repo), so a
  maintainer of one side sees the dependency.
- **If a maintainer asks why not drop DSA support entirely:** the fallback list keeps old
  systems (pre-OpenSSH-10 with FIPS-mode quirks) working; the cost is three lines.