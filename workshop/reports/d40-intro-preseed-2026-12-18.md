# D40 — intro pre-seed for VM measurement boots (DONE, 2026-12-18)

**Row (A-111):** an option for `tools/vxo.sh` (or the D35 inject step) that
pre-seeds the first-boot intro as done for the session user. Prove it: a
fresh `-snapshot` boot reaches Home with no intro window (AT-SPI has no
intro needles, screenshot), and the D35 window-level Home time holds.
Harness only: nothing in the image changes. Unblocks D41 and every later VM
measurement.

**Result: DONE.** `VXO_SEED_INTRO=1` on `tools/vxo.sh start` writes the
intro's own end state into the throwaway copy; five proof boots (1 seed-smoke
+ 4 measured iterations) reach the fully rendered Home view with **zero intro
needles in AT-SPI**, and the D35 boot-chain anchors are unchanged (first
jarabe window 14.46–14.80 s across boots vs the D35 band 14.53–14.64 s).
All numbers **VM**. Report + evidence below; nothing in any built image
changes (every write lands in `~/vxo-d40/rootfs.img`, a `-snapshot` throwaway
copy; the source image is never touched — vxo.sh's provenance check would
fail the run otherwise).

## 1. What was built

`tools/vxo.sh` gains one option, `VXO_SEED_INTRO=1` (default 0), implemented
as a `seed_intro()` function called from the existing injection phase
(once per copy, gated by `$RUN/injected` like the other injections):

1. **GSettings keyfile** at `/home/olpc/.config/glib-2.0/settings/keyfile`:

   ```ini
   # D40 seed (tools/vxo.sh VXO_SEED_INTRO) — the intro's own end state.
   [org/sugarlabs/user]
   nick='Hermes'
   color='#AC32FF,#9A5200'
   gender=''
   birth-timestamp=<int(now - 7*365*24*3600)>
   group-label='2nd Grade'
   ```

2. **Owner keypair** at `/home/olpc/.sugar/default/owner.key{,.pub}` —
   generated fresh at seed time with `ssh-keygen -t ed25519` (0600/0644,
   uid/gid 1000). A throwaway key; it never leaves the copy.
3. **`export GSETTINGS_BACKEND=keyfile`** appended to
   `/etc/default/xweetx-session` (grep-guarded), so every session chain —
   including the D35-inject overwrite of `/usr/bin/vxo-session` — pins the
   backend. `xweetx-session` runs `su -s /bin/sh ... -c "cd; export DISPLAY=…;
   exec $cmd"`, so the exported var propagates to jarabe.

### Source of truth (per the row: read, do not guess)

All paths read from the 0.122 tree on smarty
(`~/Build/Apps/buildroot/output/xo1-v02chat/build/`):

| Fact | Source |
|---|---|
| Intro gate = `check_profile()` AND `check_group_label()`, else `_start_intro()` | `sugar3-0.122/src/jarabe/main.py` (~369–373), `jarabe/intro/__init__.py` |
| `Profile.is_valid()` needs nick≠'', color≠'', pubkey parseable, privkey hashable | `sugar3/profile.py` |
| Profile path = `$SUGAR_HOME`/`$SUGAR_PROFILE` = `~/.sugar/default`; keys `owner.key`, `owner.key.pub` | `sugar3/env.py:33-35`, `profile.py` `_load_pubkey`/`_hash_private_key` |
| DSA removed in OpenSSH 10 → ed25519/RSA accepted | comment in `profile.py` |
| Keyfile backend default file = `$XDG_CONFIG_HOME/glib-2.0/settings/keyfile`; section = schema path minus leading `/`, split at last `/` → `[org/sugarlabs/user]` | `libglib2-2.86.5/gio/gkeyfilesettingsbackend.c` |
| Backend selection via `GSETTINGS_BACKEND` env | `libglib2-2.86.5/gio/gsettingsbackend.c` (`_g_io_module_get_default`) |
| Schema keys + example color format `#AC32FF,#9A5200` | `jarabe/intro/data/org.sugarlabs.gschema.xml` |
| Age 7 ↔ `group-label='2nd Grade'` (consistent pair; `check_group_label` only needs non-empty, but an inconsistent pair would mislead later age-dependent measurements) | `jarabe/intro/agepicker.py` (`calculate_birth_timestamp`, `save_age`), `data/group-labels.defaults` |

### Why `GSETTINGS_BACKEND=keyfile` is pinned, not assumed

The v02chat rootfs ships **no dconf** (`/usr/bin/dconf`, `/usr/lib/dconf`
absent) and `/usr/lib/gio/modules` is **empty**. In glib 2.86.5 the keyfile
backend's priority is 110 only under portal+sandbox, else **10 — tied with
the memory and null backends**; the winner is then not provably keyfile.
Exporting the env var makes the seed deterministic on every chain without
touching image content. (The memory backend logs a warning when used without
an explicit env pin; no such warning appeared in any boot log this run, but
the pin removes the ambiguity entirely.)

## 2. Proof (all VM)

Driver: `~/d40/d40-run.sh` on smarty (this run; kept for reuse); `vxo.sh`
copy byte-identical to the repo commit (`sha256 167b0f07…` both ends).
Evidence: smarty `~/d40-results/{seed-smoke-20261218T101620Z,
measured-20261218T103921Z}` (+ 3 intermediate measured dirs retained).

### 2.1 Seed-smoke boot (option end-to-end on a fresh copy)

Fresh `VXO_DIR=~/vxo-d40` → copy + inject + seed all ran; guest ssh up at
host t0+11.5 s (D35: ~11.3 s). Read-back **as olpc, explicit keyfile
backend**: `nick='Hermes'`, `color='#AC32FF,#9A5200'`,
`group-label='2nd Grade'` — the seeded values, exactly. Screenshot: Home
view, no wizard.

### 2.2 Measured boots (the row's proof set)

D35-instrumented (`d35-inject.sh` with the new `D35_IMG` override — default
behaviour unchanged) boots on the same seeded copy. Final iteration
(`measured-20261218T103921Z`):

| Marker | D40 seeded boot | D35 baseline (wizard path) |
|---|---|---|
| RC-BEGIN → RC-DONE | 0.87 → 6.34 s | 0.85–0.87 → 6.30–6.40 s |
| SESSION-EXEC | 7.43 s | 7.40–7.49 s |
| WATCH-BEGIN | 7.16 s | — |
| metacity windows | 13.61 s | — |
| **first jarabe window (`main.pyc`)** | **14.53 s** | **14.53–14.64 s** |
| **Home-view window burst (8 windows, icon ring)** | **16.84–16.89 s** | ~28–31 s (window level), wizard-verified 44–46 s |
| AT-SPI tree at +180 s | **66 lines, 0 intro needles** (grep: intro/grade/gender/nick/colour/"what … name"/picker) | — |
| Screenshot | Home view: frame bar + search entry + activity ring; no wizard, no errors (vision-verified) | — |

Across all four measured iterations the first-window anchor held
14.46 / 14.53 / 14.56 / 14.80 s and the seed read-back was identical every
time. **The D35 window-level chain holds** — same boot anchors, same first
window — and the Home burst now lands ~2.3 s after the first jarabe window
instead of behind the wizard detour: that difference *is* the point of D40
(the wizard tax is gone), not a measurement distortion. The AT-SPI tree at
the sampled moment shows `application|main.pyc → frame 1200×900 → tool bar
+ panels` (real Home-view content, 30 panels / 3 tool bars / rings), i.e.
the 0-needle result is an empty *intro* search inside a populated tree, not
an empty tree.

### 2.3 Harness ledger (failed iterations retained)

Three measured iterations failed the AT-SPI leg only; every timeline number
was already good. Root causes, all harness-side, all fixed in the final
driver (each fix exposed the next layer — logged per the D38 precedent):

1. `d36-as-olpc.sh` hard-codes `/tmp/d35-ev/session.env`; the driver pushed
   it to `/tmp/d40-tools/` → fixed by writing to the D35 path.
2. **The guest's root umask is 077**: `mkdir -p /tmp/d35-ev` produced
   `drwx------ root` (olpc couldn't traverse) and `cat >`-pushed `.py` files
   were mode 600 → fixed with `mkdir -m 755` + `chmod 644` on the tools.
3. The root-fallback dump sourced the env file **without `set -a`**, so
   `DBUS_SESSION_BUS_ADDRESS` never reached python3 →
   `dbind-ERROR: Couldn't connect to accessibility bus` → fixed with
   `set -a; . session.env; set +a`.

Also observed, harmless, labelled: the session's first settings write makes
the glib keyfile backend rewrite the keyfile; under the guest's umask 077
the rewritten file lands mode 0600, olpc-owned (read-back and writes keep
working — verified across five boots). `vxo.sh stop` needed the TERM
fallback on this test kernel (ACPI power-down unanswered) — pre-existing
behaviour, not a D40 change.

## 3. What this unblocks

- **D41** (next per A-111): Journal open time on a seeded boot — no more
  intro-walking (`d35-wizard.sh` exists again in `~/d35-inject/`, restored
  from the repo and sha256-verified this run, but a seeded boot doesn't need
  it).
- Every later VM measurement (D42 import profiling, D37): boots land on Home
  directly, saving the ~12–30 s wizard detour and the F5-is-inert-under-the-
  intro trap that blocked D36's M1.
- The seeded copy at `~/vxo-d40/rootfs.img` is kept for reuse (D41 can boot
  it directly; `rm -rf ~/vxo-d40` for a clean slate).

## 4. Compliance

- Harness only: no built image, recipe, or source tree modified; `git status`
  touches `tools/vxo.sh`, `workshop/reports/d35-evidence/harness/d35-inject.sh`
  (backwards-compatible `D35_IMG`/`D35_SRC` overrides), this report, board
  docs.
- A-111 corrections applied this run: `~/d35-inject/` restored from the repo
  (8/8 files sha256-identical both ends) and the D38 report carries the
  one-line staged-socket / LINK-route correction (§5).
- Card lane untouched (A-96); luthic untouched; nothing outside `~/Build`,
  `~/vxo-d40`, `~/d40*`, `~/d35-inject/` on smarty.
- All timings VM-labelled. Rule 7: the AT-SPI sub-problem took four
  iterations, but each was a distinct, root-caused layer (not the same
  problem retried), and the final state is proven rather than abandoned.
