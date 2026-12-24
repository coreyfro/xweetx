# D7 — XIOX renderer installer + container harness (2026-12-16)

**Task:** `workshop/TASKS.md` D7 / HERMES-NEXT D-f — "XIOX: renderer launcher and installer in a container
on the Pi (never smarty)", P2, 6 h. Instruction 43; the milestone.

**Result: DONE.** The launcher (`xiox-render` v0.1.0) was already working (tested 2026-11-08,
`renderer/README.md`). This run delivered the **installer** (`renderer/install/xiox-install`), its
**13-test suite**, the **container test harness** (`run-container-tests.sh` + `Dockerfile`), and
refactored the **front-end session E2E test so its render host is built BY the installer** — the tested
path is now the setup wizard's path. All suites green twice, back to back, on the Pi (arm64), never on
smarty.

All code lives in the **xiox repo** (`github.com/coreyfro/xiox`, pushed from the Pi); this report and
the board updates live here in xweetx per convention.

## What landed (xiox repo)

| File | What it is |
|---|---|
| `renderer/install/xiox-install` | The wizard's host side (SPEC §2). `check` (detect, unprivileged) + `install` (root): dependency detection with refusal paths, unprivileged account creation with the locked-password fix, forced-command key install, `render.conf` host policy, protocol verification as root AND as the account, `--allow-xoom`/`--user`/`--prefix`/`--dry-run`. Python 3 stdlib only, matching the repo's architecture-independent rule. |
| `renderer/install/tests/test_installer.py` | 13 tests: ready-check, deps-hidden refusal, account correctness (unlocked `*` field, no sudo), binary install, conf, forced-command key format + perms, runs-as-account, idempotent reinstall, second-key append, **private-key refusal**, garbage-key refusal, xoom flag says-so, `--user`/`--prefix` override. |
| `renderer/install/tests/Dockerfile` | Throwaway Debian trixie (multi-arch: builds on the Pi arm64 and any amd64 CI box): nxagent, chromium + **chromium-sandbox**, xauth, xvfb, twm, sshd, ImageMagick, fonts. |
| `renderer/install/tests/run-container-tests.sh` | Builds the image, runs all three suites inside it (one container = render host + front end + fake 16-bit XO screen). `DOCKER=podman` switches engines. |
| `frontends/common/tests/test_session_e2e.py` | Refactored: the manual host setup (useradd/usermod/copy/conf/authorized_keys) is replaced by one `xiox-install install --with-key …` call. The two attack tests and the full pixel/tuning/mono/cleanup session are unchanged — they now exercise installer-produced state. |
| `renderer/README.md` | `install/` moved from "planned" to "working"; installer section, harness section, and the two container-runtime lessons below recorded. |
| `.gitignore` + 8 untracked `.pyc` | Repo hygiene: `__pycache__` files that were tracked are no longer. |

## Verification (evidence)

Full harness, `./renderer/install/tests/run-container-tests.sh`, on the Pi (Raspberry Pi 5, arm64,
kernel 6.18.50+rpt), Debian trixie container, **nx-libs 3.5.99.27 / Chromium 156.0.8078.149**:

```
renderer/install/tests/test_installer.py      Ran 13 tests — OK   (1.8 s)
renderer/tests/test_e2e.py                    Ran  6 tests — OK   (8.5 s)
frontends/common/tests/test_session_e2e.py    Ran  3 tests — OK  (10.3 s)
```

Run twice, both green (the second run is the flake check; session timings identical to ±0.1 s).

The session test is the load-bearing one: installer-built host → real sshd on 127.0.0.1:2222 →
`Session.start()` (2 SSH connections + nxproxy) → remote Chromium page **verified by pixels read off a
16-bit Xvfb "XO" screen** (so they could only have arrived through NX) → DevTools tuning
(reduced-motion, animation-kill stylesheet survives navigation) → **mono/sunlight mode verified
grayscale by pixel** → cleanup (nxagent gone after disconnect) → both attacks (key cannot open a shell;
tunnel cannot leave host loopback).

## Findings and lessons (all verified, with evidence)

1. **`chromium-sandbox` is a real dependency on Debian-family hosts, not just containers.** trixie
   restricts unprivileged user namespaces, so Chromium run as the UNPRIVILEGED render account needs the
   setuid helper (`/usr/lib/chromium/chrome-sandbox`, `-rwsr-xr-x` from the `chromium-sandbox` package)
   or it dies with `No usable sandbox!` and the session never comes up. Caught by the first session-test
   run; fixed in the image AND taught to the installer (`check`/`install` now fail with
   `apt-get install -y chromium-sandbox` guidance on Debian family; deliberately silent on other distros
   where the helper's path varies rather than claiming what wasn't verified).
2. **Docker's default seccomp profile breaks Chromium's sandboxed zygote.** With the helper installed,
   the zygote still died: `Failed to move to new namespace: PID namespaces supported, Network namespace
   supported, but failed: errno = Operation not permitted` → `Zygote process exited prematurely` → no
   DevTools (caught via `chromium.log` in the session dir during a manual repro — the renderer deletes
   the dir on cleanup, so the evidence had to be caught mid-wait). Fix: `--security-opt
   seccomp=unconfined` on the throwaway test container only. **Real render hosts are unaffected** — this
   is a container-runtime limitation — so the tested code path stays the realistic one (sandboxed
   Chromium, no `--no-sandbox` anywhere in our code for non-root). Also `--shm-size=512m` (Chromium dies
   on Docker's default 64 MB /dev/shm). Both baked into `run-container-tests.sh` with comments.
3. **`os.getgrouplist`, not `grp.getgrouplist`** (and it returns gids, needing `grp.getgrgid` mapping).
   My first draft had it wrong; caught by the container run (every post-first-install invocation
   crashed). Fixed installer + test.
4. **unittest only collects `test*` methods** — my first `t01_…` naming collected zero tests
   ("NO TESTS RAN"). Renamed `test_t01_…` (numbers keep the scenario order).

## Judgement calls (rule-3 territory, flagged for the architect)

- **xoom firewall:** SPEC §2 says "open the NX port only for xoom mode". v1 stops at the app-level
  gate: `--allow-xoom` sets `allow_xoom=1` in `render.conf` and PRINTS the firewall guidance
  (TCP 4050-4099) — it does not touch firewalls itself. Reason: the xoom discovery/start channel is not
  frozen yet (`protocol/README.md`), and opening ports is a host decision, not an installer default.
  Auto-firewall integration belongs with the xoom channel spec.
- **Package hints:** only the Debian names are verified (nxagent, chromium, xauth, chromium-sandbox —
  all confirmed present on trixie this run). Fedora/Arch/Alpine hints say "verify package names for
  this release" instead of guessing.
- **No auto-install of packages:** the installer detects and guides; it never runs apt/dnf itself
  (unattended package installs are a host decision; the wizard drives the human through it).

## Not in D7 (explicitly remaining, per `renderer/README.md` "planned")

`packaging/{deb,rpm,arch,apk,snap,oci}`, `nxagent-static/` (musl static nxagent per arch), the setup
wizard's front-end side (the installer is its host-side contract), and the PLATFORMS.md CI matrix.

## Board

`workshop/TASKS.md` D7 → done (this report cited in the row). Status block in `workshop/reports/HERMES-STATUS.md`.